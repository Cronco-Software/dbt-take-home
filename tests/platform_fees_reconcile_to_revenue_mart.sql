-- Platform fee revenue in fct_program_revenue_monthly equals, for each program, the discounted monthly rate of
-- its PLATFORM_FEE lines times the number of months each line is effective (corrected window, through the
-- as-of month). Relies on fee windows starting and ending on month boundaries (see assumptions.md).
with expected as (
    select
        program_id,
        sum(
            rate * (1 - coalesce(discount_pct_normalized, 0))
            * (datediff('month', effective_start_corrected,
                        least(effective_end_corrected, date_trunc('month', date '{{ var("as_of_date") }}'))) + 1)
        ) as platform_fees
    from {{ ref('dim_fee_schedules') }}
    where fee_type = 'PLATFORM_FEE'
    group by 1
),

in_mart as (
    select program_id, sum(realized_platform_fee_revenue) as platform_fees
    from {{ ref('fct_program_revenue_monthly') }}
    group by 1
)

select
    coalesce(expected.program_id, in_mart.program_id) as program_id,
    expected.platform_fees as expected_platform_fees,
    in_mart.platform_fees as mart_platform_fees
from expected
full outer join in_mart
    on expected.program_id = in_mart.program_id
where coalesce(expected.platform_fees, 0) <> coalesce(in_mart.platform_fees, 0)
