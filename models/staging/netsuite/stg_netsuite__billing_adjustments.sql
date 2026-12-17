-- Grain: one row per raw record (duplicates retained so tests can see them).
with source as (
    select * from {{ source('netsuite', 'netsuite_billing_adjustments') }}
)

select
    trim(memo_id)                            as memo_id,
    trim(program_id)                         as program_id,
    -- Source mixes YYYY-MM, YYYY-M and MM/YYYY.
    coalesce(
        try_strptime(billing_month, '%Y-%m'),
        try_strptime(billing_month, '%m/%Y')
    )::date                                  as billing_month,
    billing_month                            as billing_month_raw,
    cast(adjustment_usd as decimal(12, 2))   as adjustment_usd,
    lower(trim(reason))                      as reason,
    cast(posted_date as date)                as posted_date
from source
