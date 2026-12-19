with programs as (
    select * from {{ ref('stg_salesforce__programs') }}
    where go_live_date <= '{{var("as_of_date")}}'
)

select * from programs