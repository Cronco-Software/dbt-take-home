-- DQ-14: account names that collide once case and surrounding whitespace are ignored.
-- Reporting rolls up to the parent account's name, so this is cosmetic for revenue; warn so Salesforce can fix it.
{{ config(severity='warn') }}

select
    lower(trim(account_name)) as normalized_account_name,
    count(*) as n_accounts,
    string_agg(account_id, ', ' order by account_id) as account_ids
from {{ ref('stg_salesforce__accounts') }}
group by 1
having count(*) > 1
