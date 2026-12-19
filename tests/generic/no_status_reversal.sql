{#-
  Fails on each record whose status is to_value when an earlier record for the same entity had from_value.
  For example, an episode marked CANCELLED after it was COMPLETED. Ordering uses order_by; ties keep source order.
-#}
{% test no_status_reversal(model, column_name, partition_by, order_by, from_value, to_value) %}
with ordered as (
    select
        {{ partition_by }} as partition_key,
        {{ order_by }} as ordered_at,
        {{ column_name }} as status,
        max(case when {{ column_name }} = '{{ from_value }}' then {{ order_by }} end) over (
            partition by {{ partition_by }}
            order by {{ order_by }}
            rows between unbounded preceding and 1 preceding
        ) as last_from_value_at
    from {{ model }}
)

select partition_key, last_from_value_at, ordered_at as reversed_at, status
from ordered
where status = '{{ to_value }}'
    and last_from_value_at is not null
{% endtest %}
