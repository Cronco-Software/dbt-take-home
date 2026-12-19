with
adjustments as (
    select * from {{ ref('int_billing_adjustments') }}
)

select * from adjustments