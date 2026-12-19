with 
fee_schedules as (
    select * except(effective_start, effective_end)  from {{ ref('int_fee_schedules_enriched') }}
)

,care_episodes as (
    select * from {{ ref('int_episode_events_current') }}
    where episode_status = 'COMPLETED'
)

,schedule_episodes as (
    select
        fee_schedules.fee_id
        ,count(care_episodes.episode_id) as n_care_episodes_completed
    from fee_schedules
    left join care_episodes on
        fee_schedules.fee_id = care_episodes.fee_id
        and care_episodes.surgery_date between fee_schedules.effective_start_corrected and fee_schedules.effective_end_corrected
    where
        fee_schedules.fee_type = 'CASE_RATE'
    group by 1
)

,pacing as (
    select
        *
        ,datediff('day', effective_start_corrected, effective_end_corrected) + 1 total_schedule_days
        ,datediff('day', effective_start_corrected, '{{var("as_of_date")}}') + 1 schedule_days_completed
        ,case 
            when schedule_days_completed <= 0 or total_schedule_days <= 0  then 0
            when schedule_days_completed >= total_schedule_days then 1
            else schedule_days_completed / total_schedule_days
        end as current_schedule_progress_ratio
        ,case
            when projected_episodes is null then null
            else projected_episodes * current_schedule_progress_ratio
        end as current_expected_episodes
        ,case
            when current_expected_episodes is null or current_expected_episodes <= 0 then null
            else n_care_episodes_completed / current_expected_episodes
        end as pacing
        ,projected_episodes * pacing as estimated_term_episodes_at_pacing
        ,case 
            when pacing is not null
                then greatest(projected_episodes - estimated_term_episodes_at_pacing, 0)
                    * rate * (1 - coalesce(discount_pct_normalized, 0))
            else null
        end as term_revenue_at_risk
                
    from fee_schedules
    left join schedule_episodes using (fee_id)
)


select * from pacing

