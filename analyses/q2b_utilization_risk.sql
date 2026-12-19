-- 2b. Utilization risk as of 2026-06-30.
--
-- Question: return the case-rate fee lines pacing worst against projection as of 2026-06-30. For each,
-- show completed episodes, expected episodes, pacing ratio, and the revenue at risk if the shortfall is
-- never made up. (Which lines to escalate to Client Success, and why the ranking is what it is, goes in
-- the write-up, not here.)
--
-- Output grain: TODO (e.g. one row per CASE_RATE fee line, ordered worst pacing first)
-- Reads only from marts (brief Part 2). Business rules live in the models, not here.
-- Output CSV: outputs/q2b_utilization_risk.csv
--
-- TODO: revenue at risk is not a column in dim_fee_schedules yet. Per the brief, a question the marts can't
-- answer is a modeling gap: define it in the model, not in this query.

with
fee_lines as (
    select * from {{ ref('dim_fee_schedules') }}
    -- TODO: CASE_RATE lines with a pacing value
)

,ranked as (
    -- TODO: rank by pacing, worst first; decide the cutoff for "worst"
    select * from fee_lines
)

,final as (
    -- TODO: choose output columns (completed, expected, pacing, revenue at risk, employer/program context)
    select * from ranked
)

select * from final
