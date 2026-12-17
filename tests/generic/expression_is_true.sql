{#- Fails on rows where the expression is false. Small local version of dbt_utils.expression_is_true (no packages). -#}
{% test expression_is_true(model, expression, column_name=none) %}
select * from {{ model }} where not ({{ expression }})
{% endtest %}
