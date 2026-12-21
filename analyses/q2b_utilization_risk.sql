
with
case_rate_lines as (
    select * from {{ ref('dim_fee_schedules') }}
     where fee_type = 'CASE_RATE'
)

,risk_scores as (
  select * from {{ ref('fct_case_rate_utilization_risk_scores') }}
)

select
  fee_id
  ,as_of_date
  ,program_name
  ,effective_start_corrected
  ,effective_end_corrected
  ,parent_account_id
  ,parent_account_name
  ,episodes_completed_to_date
  ,projected_episodes
  ,pacing
  ,term_revenue_at_risk
  ,will_notify
  ,decisions
from case_rate_lines
left join risk_scores using (fee_id, as_of_date)
  where pacing < 1
order by 
  will_notify desc
  ,n_notify_rules_tripped desc
  ,pacing desc
