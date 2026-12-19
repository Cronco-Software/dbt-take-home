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


select
    adjustments.memo_id
    ,adjustments.billing_month
    ,financial_quarters.fiscal_quarter
    ,financial_quarters.fiscal_year
    ,adjustments.adjustment_usd
    ,adjustments.reason
    ,adjustments.posted_date
    ,adjustments.program_id
    ,programs.account_id
    ,coalesce(programs.program_name, 'UNKNOWN') as program_name
    ,coalesce(programs.service_line, 'UNKNOWN') as program_service_line
    ,coalesce(programs.tpa_name, 'UNKNOWN') as program_tpa_name
    ,coalesce(accounts.account_name, 'UNKNOWN') as account_name
    ,accounts.parent_account_id
    ,coalesce(accounts.parent_account_name, 'UNKNOWN') as parent_account_name
    ,coalesce(accounts.funding_type, 'UNKNOWN') as account_funding_type

from adjustments
left join financial_quarters on
    adjustments.billing_month between financial_quarters.quarter_start_date and financial_quarters.quarter_end_date
left join programs on
    adjustments.program_id = programs.program_id
left join accounts on
    programs.account_id = accounts.account_id
qualify row_number() over (partition by memo_id order by posted_date desc) = 1