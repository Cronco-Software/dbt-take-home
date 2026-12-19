with
current_events as (
    select * from {{ ref('int_episode_events_current') }}
)

select
    episode_id
    ,member_id
    ,fee_id
    ,procedure_category
    ,provider_id
    ,surgery_date
    ,episode_status
    ,invoice_month
    ,record_updated_date
    ,fiscal_year
    ,quarter_label
    ,program_id
    ,fee_type
    ,if(fee_type = 'CASE_RATE', fee_schedule_rate, NULL) as base_case_rate_fee
    ,if(fee_type = 'CASE_RATE', fee_schedule_discount_pct, NULL) as case_rate_fee_schedule_discount_pct
    ,case
        when episode_status = 'COMPLETED' and fee_type = 'CASE_RATE'
            then fee_schedule_rate * (1 - coalesce(fee_schedule_discount_pct, 0)) 
        else NULL
    end as effective_case_rate_fee
    ,cast(date_trunc('month', surgery_date) as date) as revenue_attribution_month
    ,account_id
    ,program_name
    ,program_service_line
    ,program_tpa_name
    ,account_name
    ,parent_account_id
    ,parent_account_name
    ,account_funding_type
from current_events


