with source as (
    select * from {{ source('salesforce', 'salesforce_accounts') }}
)

select
    trim(account_id)                         as account_id,
    trim(account_name)                       as account_name,
    trim(parent_account_id)                  as parent_account_id,
    trim(industry)                           as industry,
    trim(funding_type)                       as funding_type,
    trim(parent_account_id) = trim(account_id) as is_top_level_account
from source
