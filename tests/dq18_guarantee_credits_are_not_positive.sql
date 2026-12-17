-- DQ-18: guarantee credits, true-ups and goodwill credits reduce revenue; a positive amount suggests a sign error.
{{ config(severity='warn') }}
select *
from {{ ref('stg_netsuite__billing_adjustments') }}
where reason in ('performance guarantee credit', 'savings guarantee true-up', 'goodwill credit')
  and adjustment_usd > 0
