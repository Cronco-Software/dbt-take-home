-- Every adjustment in fct_billing_adjustments lands in fct_program_revenue_monthly.total_adjustments for its
-- program and billing month, and nothing else does. Fails on each program-month where the two disagree.
with by_memo as (
    select program_id, billing_month as reporting_month, sum(adjustment_usd) as adjustments
    from {{ ref('fct_billing_adjustments') }}
    group by 1, 2
),

in_mart as (
    select program_id, reporting_month, sum(total_adjustments) as adjustments
    from {{ ref('fct_program_revenue_monthly') }}
    group by 1, 2
)

select
    coalesce(by_memo.program_id, in_mart.program_id) as program_id,
    coalesce(by_memo.reporting_month, in_mart.reporting_month) as reporting_month,
    by_memo.adjustments as memo_adjustments,
    in_mart.adjustments as mart_adjustments
from by_memo
full outer join in_mart
    on by_memo.program_id = in_mart.program_id
    and by_memo.reporting_month = in_mart.reporting_month
where coalesce(by_memo.adjustments, 0) <> coalesce(in_mart.adjustments, 0)
