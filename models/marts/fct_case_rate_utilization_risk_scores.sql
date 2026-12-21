with
case_rate_lines as (
    select * from {{ ref('dim_fee_schedules') }}
     where fee_type = 'CASE_RATE'
)

,notification_scoring as (
  select
    fee_id
    ,cast('{{var("as_of_date")}}' as date) as as_of_date
    ,term_duration_days - term_days_completed_to_date as term_days_remaining
    ,[]
      || if(pacing < .5, ['Pacing under 50%'], [])
      || if(term_revenue_at_risk > 100000, ['High RaR'], [])
     as notification_reasons
    , []
      || if (pacing > 1, ['Pacing within expectations'], [])
      || if (term_progress_pct < 0.25, ['Pacing score is unreliable early in term'], [])
     as silence_alarm_reasons
    ,len(notification_reasons) as n_notify_rules_tripped
    ,len(silence_alarm_reasons) as n_silence_rules_tripped
    ,n_notify_rules_tripped > 0 and n_silence_rules_tripped = 0 as will_notify
    ,silence_alarm_reasons || notification_reasons as decisions
  from case_rate_lines 
)

select * from notification_scoring