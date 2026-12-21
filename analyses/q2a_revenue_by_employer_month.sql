
with
program_revenue as (
    select * from {{ ref('fct_program_revenue_monthly') }}
    where quarter_label = '2026-Q2'
)

,employer_revenue_monthly as (
  select
    parent_account_id
    ,reporting_month
    ,any_value(quarter_label) as quarter_label
    ,any_value(parent_account_name) as employer_name
    ,sum(realized_case_rate_revenue) as case_revenue
    ,sum(realized_platform_fee_revenue) as platform_fees
    ,sum(total_adjustments) as adjustments
    ,sum(total_revenue) as monthly_total_revenue
  from program_revenue
  group by 1, 2
)

select
  parent_account_id
  ,employer_name
  ,reporting_month
  ,case_revenue
  ,platform_fees
  ,adjustments
  ,monthly_total_revenue
  ,sum(monthly_total_revenue) over (
    partition by parent_account_id
    order by reporting_month
  ) as quarter_revenue_cumulative
from employer_revenue_monthly
order by employer_name, reporting_month
