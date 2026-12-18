with accounts as (
    select * from {{ ref('stg_salesforce__accounts')}}
)

select
  child.account_id
  ,child.account_name
  ,child.industry
  ,child.funding_type
  ,coalesce(parent.account_id, child.account_id) as parent_account_id
  ,coalesce(parent.account_name, child.account_name) as parent_account_name
from accounts child
left join accounts parent on
  child.parent_account_id = parent.account_id