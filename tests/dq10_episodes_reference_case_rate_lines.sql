-- DQ-10: episodes must point at a CASE_RATE fee line. Episodes on a PLATFORM_FEE line would be priced at the monthly fee.
{{ config(severity='warn') }}
select e.*
from {{ ref('stg_care_platform__episode_events') }} as e
inner join {{ ref('stg_contracting__fee_schedule') }} as f using (fee_id)
where f.fee_type <> 'CASE_RATE'
