-- Reconciliation (DQ-05, DQ-07, DQ-12). Fails when:
--   1. a completed, non-test episode (current status as of as_of_date) is missing from fct_care_episodes
--      without a documented exclusion reason, or
--   2. case-rate revenue in fct_care_episodes and fct_program_revenue_monthly disagree for a program-month.
-- Every excluded case-rate dollar is then explained by a register entry.

with current_episodes as (
    select *
    from {{ ref('stg_care_platform__episode_events') }}
    where record_updated_date <= date '{{ var("as_of_date") }}'
        and not is_test_record
    qualify row_number() over (partition by episode_id order by record_updated_at desc) = 1
),

classified as (
    select
        current_episodes.episode_id,
        case
            when marts.episode_id is not null then 'in_fct_care_episodes'
            when current_episodes.surgery_date is null then 'dq05_no_surgery_date'
            when fee_schedule.program_id is null and fee_schedule.fee_id is not null then 'dq07_fee_line_has_no_program'
            when current_episodes.surgery_date
                not between fee_window.effective_start_corrected and fee_window.effective_end_corrected
                then 'dq12_outside_fee_window'
        end as disposition
    from current_episodes
    left join {{ ref('stg_contracting__fee_schedule') }} as fee_schedule
        on current_episodes.fee_id = fee_schedule.fee_id
    -- Same corrected window int_episode_events_current uses to match episodes to fee lines.
    left join {{ ref('int_fee_schedules_enriched') }} as fee_window
        on current_episodes.fee_id = fee_window.fee_id
    left join {{ ref('fct_care_episodes') }} as marts
        on current_episodes.episode_id = marts.episode_id
    where current_episodes.episode_status = 'COMPLETED'
),

episode_revenue as (
    select program_id, revenue_attribution_month as reporting_month, sum(effective_case_rate_fee) as case_revenue
    from {{ ref('fct_care_episodes') }}
    where episode_status = 'COMPLETED' and fee_type = 'CASE_RATE'
    group by 1, 2
),

mart_revenue as (
    select program_id, reporting_month, sum(realized_case_rate_revenue) as case_revenue
    from {{ ref('fct_program_revenue_monthly') }}
    group by 1, 2
)

select 'unaccounted completed episode' as failure, episode_id as failure_key, null as case_revenue_difference
from classified
where disposition is null

union all

select
    'case revenue mismatch' as failure,
    coalesce(episode_revenue.program_id, mart_revenue.program_id) || ' ' ||
        cast(coalesce(episode_revenue.reporting_month, mart_revenue.reporting_month) as varchar) as failure_key,
    coalesce(episode_revenue.case_revenue, 0) - coalesce(mart_revenue.case_revenue, 0) as case_revenue_difference
from episode_revenue
full outer join mart_revenue
    on episode_revenue.program_id = mart_revenue.program_id
    and episode_revenue.reporting_month = mart_revenue.reporting_month
where coalesce(episode_revenue.case_revenue, 0) <> coalesce(mart_revenue.case_revenue, 0)
