with
fee_schedules as (
    select * from {{ ref('stg_contracting__fee_schedule') }}
    where 
        effective_start <= '{{var("as_of_date")}}'
        and program_id is not null
)

,programs as (
    select * from {{ ref('stg_salesforce__programs') }}
    where go_live_date <= '{{var("as_of_date")}}'
)

,accounts as (
    select * from {{ ref('int_account_hierarchy') }}
)

,schedules_enriched as (
    select
        fee_id
        ,fee_type
        ,rate
        ,projected_episodes
        ,discount_pct_normalized
        ,effective_start
        ,effective_end
        ,program_id
        ,program_name
        ,service_line as program_service_line
        ,tpa_name as program_tpa_name
        ,go_live_date as program_go_live_date
        ,term_end_date as program_term_end_date
        ,account_id
        ,account_name
        ,industry
        ,funding_type as account_funding_type
        ,parent_account_id
        ,parent_account_name
        ,case
            when effective_start < go_live_date then go_live_date
            else effective_start
        end as effective_start_corrected
        ,case
            when effective_end > term_end_date then term_end_date
            else effective_end
        end as effective_end_corrected
    from fee_schedules
    left join programs using(program_id)
    left join accounts using (account_id)
)

select * from schedules_enriched