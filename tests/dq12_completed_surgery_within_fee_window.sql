-- DQ-12: a completed episode's surgery date should fall inside its fee line's effective window.
{{ config(severity='warn') }}
select e.episode_id, e.fee_id, e.surgery_date, f.effective_start, f.effective_end
from {{ ref('stg_care_platform__episode_events') }} as e
inner join {{ ref('stg_contracting__fee_schedule') }} as f using (fee_id)
where e.episode_status = 'COMPLETED'
  and e.surgery_date not between f.effective_start and f.effective_end
