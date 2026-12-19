-- DQ-12: completed, non-test episode records whose surgery date falls outside their fee line's corrected window
-- (the contract window clipped to the program's go-live and term-end dates, from int_fee_schedules_enriched).
-- int_episode_events_current drops these episodes on the same rule, so warn to keep the exclusion visible.
{{ config(severity='warn') }}

select
    episodes.episode_id,
    episodes.fee_id,
    episodes.surgery_date,
    fee_schedules.effective_start_corrected,
    fee_schedules.effective_end_corrected
from {{ ref('stg_care_platform__episode_events') }} as episodes
inner join {{ ref('int_fee_schedules_enriched') }} as fee_schedules
    on episodes.fee_id = fee_schedules.fee_id
where episodes.episode_status = 'COMPLETED'
    and not episodes.is_test_record
    and episodes.record_updated_date <= date '{{ var("as_of_date") }}'
    and episodes.surgery_date not between fee_schedules.effective_start_corrected and fee_schedules.effective_end_corrected
