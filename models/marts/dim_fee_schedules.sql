with 
fee_schedules as (
    select * from {{ ref('stg_contracting__fee_schedule') }}
    where 
        effective_start <= '{{var("as_of_date")}}'
        and program_id is not null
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
        and care_episodes.surgery_date between fee_schedules.effective_start and fee_schedules.effective_end
    group by 1
)

,pacing as (
    select
        *
        ,datediff('day', effective_start, effective_end) + 1 total_schedule_days
        ,datediff('day', effective_start, '{{var("as_of_date")}}') + 1 schedule_days_completed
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
            when current_expected_episodes is null then null
            else n_care_episodes_completed / current_expected_episodes
        end as pacing
    from fee_schedules
    left join schedule_episodes using (fee_id)
)


select * from pacing

