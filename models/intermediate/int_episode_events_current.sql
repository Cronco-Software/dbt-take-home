with
episode_events as (
    select * from {{ref('stg_care_platform__episode_events') }}
    where 
        record_updated_date <= '{{var("as_of_date")}}'
        and not is_test_record
        and surgery_date is not null
)

,fee_schedule as (
    select * from {{ ref('int_fee_schedules_enriched') }}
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
        ,fee_schedule.account_id
        ,fee_schedule.program_name
        ,fee_schedule.program_service_line
        ,fee_schedule.program_tpa_name
        ,fee_schedule.account_name
        ,fee_schedule.parent_account_id
        ,fee_schedule.parent_account_name
        ,fee_schedule.account_funding_type
    from current_events
    left join fee_schedule on
        current_events.fee_id = fee_schedule.fee_id
        and current_events.surgery_date between fee_schedule.effective_start_corrected and fee_schedule.effective_end_corrected
    left join financial_quarters on
        current_events.surgery_date between financial_quarters.quarter_start_date and financial_quarters.quarter_end_date

)

select * from events_enriched
where program_id is not null