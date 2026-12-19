with accounts as (
    select * from {{ ref('int_account_hierarchy')}}
)

select * from accounts