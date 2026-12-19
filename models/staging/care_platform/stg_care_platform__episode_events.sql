-- Grain: one row per raw status-change record (1:1 with source, duplicates retained so tests can see them).
with source as (
    select * from {{ source('care_platform', 'care_platform_episodes') }}
)

select
    trim(episode_id)                                  as episode_id,
    trim(member_id)                                   as member_id,
    trim(fee_id)                                      as fee_id,
    trim(procedure_category)                          as procedure_category,
    trim(provider_id)                                 as provider_id,
    -- Source mixes ISO (YYYY-MM-DD) and US (MM/DD/YYYY) dates.
    coalesce(
        try_strptime(surgery_date, '%Y-%m-%d'),
        try_strptime(surgery_date, '%m/%d/%Y')
    )::date                                           as surgery_date,
    surgery_date                                      as surgery_date_raw,
    upper(trim(episode_status))                       as episode_status,
    try_strptime(invoice_month, '%Y-%m')::date        as invoice_month,
    cast(record_updated_at as timestamp)              as record_updated_at,
    cast(record_updated_at as date)                   as record_updated_date,
    -- DEMO ONLY: patterns observed in this extract. Production needs a system-set test flag or a test-entity registry.
    trim(member_id) like 'TEST-%'
        or trim(provider_id) = 'PRV-TEST'             as is_test_record
from source
