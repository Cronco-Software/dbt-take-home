-- DQ-19: single adjustments over $20,000 are an order of magnitude above every other memo; require review.
{{ config(severity='warn') }}
select *
from {{ ref('stg_netsuite__billing_adjustments') }}
where abs(adjustment_usd) > 20000
