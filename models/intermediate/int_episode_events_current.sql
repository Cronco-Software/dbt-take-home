with
episode_events as (
    select * from {{ref('stg_care_platform__episode_events') }}
    where 
        record_updated_date <= '{{var("as_of_date")}}'
        and not is_test_record
        and surgery_date is not null
)

,fee_schedule as (
    select * from {{ ref('stg_contracting__fee_schedule') }}
)

,programs as (
    select * from {{ ref('stg_salesforce__programs')}}
)

,accounts as (
    select * from {{ ref('int_account_hierarchy') }}
)

,financial_quarters as (
    select * from {{ ref('financial_quarters')}}
)

,current_events as (
    select
        *
    from episode_events
    qualify
        row_number() over (partition by episode_id order by record_updated_at desc) = 1
)


,events_enriched as (
    select
        current_events.*
        ,financial_quarters.quarter_label
        ,financial_quarters.fiscal_year
        ,fee_schedule.program_id
        ,fee_schedule.fee_type
        ,fee_schedule.rate as fee_schedule_rate
        ,fee_schedule.discount_pct_normalized as fee_schedule_discount_pct
        ,programs.account_id
        ,coalesce(programs.program_name, 'UNKNOWN') as program_name
        ,coalesce(programs.service_line, 'UNKNOWN') as program_service_line
        ,coalesce(programs.tpa_name, 'UNKNOWN') as program_tpa_name
        ,coalesce(accounts.account_name, 'UNKNOWN') as account_name
        ,accounts.parent_account_id
        ,coalesce(accounts.parent_account_name, 'UNKNOWN') as parent_account_name
        ,coalesce(accounts.funding_type, 'UNKNOWN') as account_funding_type
    from current_events
    left join fee_schedule on
        current_events.fee_id = fee_schedule.fee_id
        and current_events.surgery_date between fee_schedule.effective_start and fee_schedule.effective_end
    left join programs using(program_id)
    left join accounts using (account_id)
    left join financial_quarters on
        current_events.surgery_date between financial_quarters.quarter_start_date and financial_quarters.quarter_end_date

)

select * from events_enriched
where program_id is not null