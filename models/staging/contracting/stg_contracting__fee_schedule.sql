with source as (
    select * from {{ source('contracting', 'contract_fee_schedule') }}
)

select
    trim(fee_id)                              as fee_id,
    nullif(trim(program_id), '')              as program_id,
    upper(trim(fee_type))                     as fee_type,
    cast(rate as decimal(12, 2))              as rate,
    cast(projected_episodes as decimal(10, 2)) as projected_episodes,
    -- Raw as entered. Mixed scale (fractions like 0.1 and percents like 5.0); normalized downstream.
    cast(discount_pct as decimal(8, 4))       as discount_pct_raw,
    cast(effective_start as date)             as effective_start,
    cast(effective_end as date)               as effective_end
from source
