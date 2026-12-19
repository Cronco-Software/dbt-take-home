
with
fee_lines as (
    select * from {{ ref('dim_fee_schedules') }}
     where fee_type = 'CASE_RATE'
)

select
  fee_id
  ,account_id
  ,account_name
  ,parent_account_id
  ,parent_account_name
  ,n_care_episodes_completed as completed_episodes
  ,projected_episodes as expected_episodes
  ,pacing as pacing_ratio
  ,term_revenue_at_risk as revenue_at_risk
  ,total_schedule_days - schedule_days_completed as term_days_remaining
  ,log(term_revenue_at_risk / term_days_remaining) as utilization_risk_score
  ,utilization_risk_score >= 3 as notify_customer_success
from case_rate_lines
where term_days_remaining > 0 and revenue_at_risk > 0
order by utilization_risk_score desc
