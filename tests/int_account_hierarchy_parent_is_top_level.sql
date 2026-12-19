-- Every account must roll up to a top-level account (one whose parent is itself),
-- so that grouping by parent_account_id gives exactly one line per employer.
select child.account_id, child.parent_account_id
from {{ ref('int_account_hierarchy') }} as child
left join {{ ref('int_account_hierarchy') }} as parent
    on child.parent_account_id = parent.account_id
where parent.account_id is null
   or parent.parent_account_id <> parent.account_id
