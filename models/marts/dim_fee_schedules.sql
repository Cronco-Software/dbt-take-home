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
        ,count(care_episodes.episode_id) as episodes_completed_to_date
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
        ,cast('{{var("as_of_date")}}' as date) as as_of_date
        ,datediff('day', effective_start_corrected, effective_end_corrected) + 1 term_duration_days
        ,datediff('day', effective_start_corrected, '{{var("as_of_date")}}') + 1 term_days_completed_to_date
        ,case 
            when term_days_completed_to_date <= 0 or term_duration_days <= 0  then 0
            when term_days_completed_to_date >= term_duration_days then 1
            else term_days_completed_to_date / term_duration_days
        end as term_progress_pct
        ,case
            when projected_episodes is null then null
            else projected_episodes * term_progress_pct
        end as expected_episodes_to_date
        ,case
            when expected_episodes_to_date is null or expected_episodes_to_date <= 0 then null
            else episodes_completed_to_date / expected_episodes_to_date
        end as pacing
        ,projected_episodes * pacing as estimated_term_episodes_at_pacing
        ,case 
            when pacing is not null
                then greatest(projected_episodes - estimated_term_episodes_at_pacing, 0)
                    * rate * (1 - coalesce(discount_pct_normalized, 0))
            else null
        end as term_revenue_at_risk
        ,case
            when pacing is not null
                then greatest(expected_episodes_to_date  - episodes_completed_to_date, 0) 
                    * rate * (1 - coalesce(discount_pct_normalized, 0))
            else null
        end as revenue_gap_to_date
        
        
                
    from fee_schedules
    left join schedule_episodes using (fee_id)
)


select * from pacing