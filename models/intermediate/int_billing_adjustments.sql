with adjustments as (
    select * from {{ ref('stg_netsuite__billing_adjustments') }}
    where posted_date <= '{{var("as_of_date")}}'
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

,adjustments_enriched as (
    select
        adjustments.memo_id
        ,adjustments.billing_month
        ,financial_quarters.fiscal_quarter
        ,financial_quarters.fiscal_year
        ,adjustments.adjustment_usd
        ,adjustments.reason
        ,adjustments.posted_date
        ,program_id
        ,account_id
        ,programs.service_line
        ,programs.tpa_name
        ,accounts.account_name
        ,accounts.parent_account_id
        ,accounts.parent_account_name
        ,accounts.funding_type

    from adjustments
    inner join financial_quarters on
        adjustments.billing_month between financial_quarters.quarter_start_date and financial_quarters.quarter_end_date
    inner join programs using (program_id)
    inner join accounts using (account_id)
    qualify row_number() over (partition by memo_id order by posted_date desc) = 1
)

select * from adjustments_enriched
