with
programs as (
   select * from {{ ref('stg_salesforce__programs') }}
   where go_live_date <=  '{{var("as_of_date")}}'
)

,accounts as (
    select * from {{ ref('int_account_hierarchy')}}
)

,fee_schedule as (
    select * from {{ ref('stg_contracting__fee_schedule') }}
    where effective_start <= '{{var("as_of_date")}}'
)

,care_episodes as (
    select * from {{ ref('fct_care_episodes')}}
    where episode_status = 'COMPLETED'
        
)

,adjustments as (
    select * from {{ ref('int_billing_adjustments') }}
)

,financial_quarters as (
    select * from {{ ref('financial_quarters')}}
)

-- One row per program per calendar month from the go-live month through the term-end month, inclusive.
,program_term_months as (
    select
        programs.program_id
        ,cast(months.month_start as date) as month_start
    from programs
    cross join unnest(
        generate_series(
            date_trunc('month', programs.go_live_date)
            ,date_trunc('month', programs.term_end_date)
            ,interval 1 month
        )
    ) as months(month_start)
    where month_start < '{{var("as_of_date")}}'
)

,case_rate_revenue as (
    select
        program_id
        ,month_start
        ,count(care_episodes.episode_id) as n_case_rate_care_episodes
        ,sum(effective_case_rate_fee) as realized_case_rate_revenue
        ,sum(base_case_rate_fee) - realized_case_rate_revenue as total_case_rate_discount
    from program_term_months
    inner join programs using (program_id)
    inner join fee_schedule on
        programs.program_id = fee_schedule.program_id
        and fee_schedule.fee_type = 'CASE_RATE'
        and program_term_months.month_start between fee_schedule.effective_start and fee_schedule.effective_end
    inner join care_episodes on
        care_episodes.fee_id = fee_schedule.fee_id
        and care_episodes.revenue_attribution_month = program_term_months.month_start
    group by 1, 2
)

,platform_fee_revenue as (
    select
        program_id
        ,month_start
        ,sum(rate * (1 - coalesce(discount_pct_normalized, 0))) as realized_platform_fee_revenue
        ,sum(rate) - realized_platform_fee_revenue as total_platform_fee_discount
    from program_term_months
    inner join programs using (program_id)
    inner join fee_schedule on
        programs.program_id = fee_schedule.program_id
        and fee_schedule.fee_type = 'PLATFORM_FEE'
        and program_term_months.month_start between fee_schedule.effective_start and fee_schedule.effective_end
    group by 1, 2
)

,monthly_adjustments as (
    select
        program_term_months.program_id
        ,program_term_months.month_start
        ,sum(adjustment_usd) as total_adjustments
    from program_term_months
    inner join adjustments on
        program_term_months.program_id = adjustments.program_id
        and program_term_months.month_start = adjustments.billing_month
    group by 1, 2
)

,monthly_totals as (
    select
        programs.program_id
        ,programs.account_id
        ,programs.program_name
        ,programs.service_line as program_service_line
        ,programs.tpa_name as program_tpa_name
        ,program_term_months.month_start as reporting_month
        ,financial_quarters.quarter_label
        ,financial_quarters.fiscal_year
        ,coalesce(n_case_rate_care_episodes, 0) as n_case_rate_care_episodes
        ,coalesce(realized_case_rate_revenue, 0) as realized_case_rate_revenue
        ,coalesce(total_case_rate_discount, 0) as total_case_rate_discount
        ,coalesce(realized_platform_fee_revenue, 0) as realized_platform_fee_revenue
        ,coalesce(total_platform_fee_discount, 0) as total_platform_fee_discount
        ,coalesce(total_adjustments, 0) as total_adjustments
        

    from program_term_months
    inner join programs using (program_id)
    left join case_rate_revenue using (program_id, month_start)
    left join platform_fee_revenue using (program_id, month_start)
    left join monthly_adjustments using (program_id, month_start)
    left join financial_quarters on
        program_term_months.month_start between financial_quarters.quarter_start_date and financial_quarters.quarter_end_date
)

,monthly_revenue as (
    select 
        monthly_totals.program_id
        ,monthly_totals.account_id
        ,monthly_totals.program_name
        ,monthly_totals.program_service_line
        ,monthly_totals.program_tpa_name
        ,monthly_totals.reporting_month
        ,quarter_label
        ,fiscal_year
        ,n_case_rate_care_episodes
        ,realized_case_rate_revenue
        ,total_case_rate_discount
        ,realized_platform_fee_revenue
        ,total_platform_fee_discount
        ,total_adjustments
        ,total_case_rate_discount + total_platform_fee_discount as total_discount
        ,realized_case_rate_revenue + realized_platform_fee_revenue + total_adjustments as total_revenue
        ,accounts.account_name
        ,accounts.industry
        ,accounts.funding_type
        ,accounts.parent_account_id
        ,accounts.parent_account_name
    from monthly_totals
    left join accounts using (account_id)
)

select * from monthly_revenue