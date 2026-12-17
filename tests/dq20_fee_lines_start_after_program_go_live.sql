-- DQ-20: a fee line effective before its program goes live bills platform fees for months with no live program.
{{ config(severity='warn') }}
select f.fee_id, f.fee_type, f.effective_start, p.program_id, p.go_live_date
from {{ ref('stg_contracting__fee_schedule') }} as f
inner join {{ ref('stg_salesforce__programs') }} as p using (program_id)
where f.effective_start < p.go_live_date
