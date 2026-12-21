{#-
  Guide for an LLM (or a new analyst) answering questions from this database. One row per topic: what the data
  covers, which table answers what, metric definitions, rules, data-quality caveats, and topics the data cannot
  answer. It describes the other marts; it adds no business logic. Dollar-quoted strings ($$...$$) avoid escaping quotes inside the SQL examples.
-#}
{%- set as_of = var('as_of_date') -%}

with guide (topic_order, section, topic, guidance, example_sql) as (
    values

    -- START HERE ------------------------------------------------------------------------------------------------
    (1, 'start_here', 'what this database is',
     $$Carrum Health revenue and utilization data, as of {{ as_of }}. Carrum earns revenue from self-insured employers two ways: a case rate for each completed care episode, and a monthly platform fee per employer program. Data runs through the as-of date only; nothing later exists. Answer from the marts schema only. Read the section 'rule' rows before answering anything. Always state the as-of date, show the SQL you ran, and say which tables you used.$$,
     $$select section, topic, guidance from marts.llm_guide order by topic_order$$),

    -- TABLES ----------------------------------------------------------------------------------------------------
    (10, 'table', 'marts.fct_program_revenue_monthly',
     $$Revenue questions. Grain: one row per program per reporting month, through the as-of month. total_revenue = realized_case_rate_revenue + realized_platform_fee_revenue + total_adjustments. Group by parent_account_name for one line per employer.$$,
     null),
    (11, 'table', 'marts.fct_care_episodes',
     $$Episode counts and episode detail. Grain: one row per episode, with its current status as of {{ as_of }}. Filter episode_status = 'COMPLETED' for completed episodes. Do not sum revenue from here for totals; use fct_program_revenue_monthly.$$,
     null),
    (12, 'table', 'marts.dim_fee_schedules',
     $$Contract fee lines and utilization pacing. Grain: one row per fee line. Pacing applies to CASE_RATE lines only.$$,
     null),
    (13, 'table', 'marts.fct_billing_adjustments',
     $$Finance adjustments (credits, guarantee true-ups, corrections). Grain: one row per memo. Already included in fct_program_revenue_monthly.total_adjustments; never add them to total_revenue again.$$,
     null),
    (14, 'table', 'marts.dim_programs',
     $$Employer benefit programs live by {{ as_of }}, with service line, TPA, go-live and term-end dates. Grain: one row per program.$$,
     null),
    (15, 'table', 'marts.dim_accounts',
     $$Employer accounts and the top-level employer each rolls up to. Grain: one row per account. Several accounts can roll up to one employer.$$,
     $$select parent_account_name as employer, string_agg(account_name, '; ') as accounts from marts.dim_accounts group by 1 order by 1$$),
    (16, 'table', 'marts.fct_case_rate_utilization_risk_scores',
     $$Which under-utilizing case-rate lines to escalate to Client Success. Grain: one row per CASE_RATE fee line. will_notify = true means escalate. Join to dim_fee_schedules on fee_id for pacing, revenue at risk, program and employer.$$,
     null),

    -- METRICS ---------------------------------------------------------------------------------------------------
    (20, 'metric', 'recognized revenue',
     $$Case-rate revenue + platform fee revenue + adjustments, net of discounts, by the month the surgery occurred. Column: fct_program_revenue_monthly.total_revenue. "Revenue", "recognized revenue", "net revenue" and "booked revenue" all mean this unless the user names a component.$$,
     $$select quarter_label, sum(total_revenue) as recognized_revenue from marts.fct_program_revenue_monthly group by 1 order by 1$$),
    (21, 'metric', 'case-rate revenue',
     $$Revenue from completed episodes: each episode earns its fee line's rate less discount. Column: realized_case_rate_revenue (monthly) or fct_care_episodes.effective_case_rate_fee (per episode).$$,
     null),
    (22, 'metric', 'platform fee revenue',
     $$Fixed monthly fee per program, less discount, for each month the fee line is effective and the program is live. Not a function of episodes. Column: realized_platform_fee_revenue.$$,
     null),
    (23, 'metric', 'adjustments',
     $$Finance credits and true-ups at program and billing-month level, added after discounts. Negative amounts reduce revenue. Column: total_adjustments (monthly) or fct_billing_adjustments.adjustment_usd (per memo).$$,
     null),
    (24, 'metric', 'completed episodes',
     $$Episodes whose current status is COMPLETED as of {{ as_of }}. Count from fct_care_episodes where episode_status = 'COMPLETED', or n_case_rate_care_episodes in the revenue mart (case-rate lines only).$$,
     null),
    (25, 'metric', 'pacing (utilization against contract)',
     $$CASE_RATE fee lines only. pacing = completed episodes / expected episodes to date, where expected = projected_episodes x share of the fee line's window elapsed by {{ as_of }} (in days). Below 1 = behind projection, under-utilizing the contract. Column: dim_fee_schedules.pacing. "Utilization", "under-utilizing", "behind pace" all mean this.$$,
     $$select parent_account_name as employer, program_name, fee_id, episodes_completed_to_date as completed, round(expected_episodes_to_date, 1) as expected, round(pacing, 3) as pacing
from marts.dim_fee_schedules where fee_type = 'CASE_RATE' order by pacing$$),
    (26, 'metric', 'revenue at risk',
     $$Column: dim_fee_schedules.term_revenue_at_risk (CASE_RATE lines). The projected shortfall over the fee line's full term if the current pace continues, times the net case rate: greatest(projected_episodes - projected_episodes x pacing, 0) x rate x (1 - discount). 0 when on or ahead of pace. estimated_term_episodes_at_pacing is the projected term volume behind it. It is a straight-line projection that assumes episodes are spread evenly over the term, so it is noisy for lines early in their window: check term_progress_pct and flag lines under about 0.25. Use this column; do not compute another definition. State the definition whenever you report it. revenue_gap_to_date is a different measure: the shortfall so far (expected to date minus completed, times net rate), with no projection; name which one you report.$$,
     $$select parent_account_name as employer, program_name, fee_id, episodes_completed_to_date as completed, round(expected_episodes_to_date, 1) as expected, round(pacing, 3) as pacing,
       round(term_progress_pct, 2) as share_of_term_elapsed, round(term_revenue_at_risk, 2) as term_revenue_at_risk
from marts.dim_fee_schedules where fee_type = 'CASE_RATE' order by pacing$$),

    (27, 'metric', 'escalation to Client Success',
     $$Column: fct_case_rate_utilization_risk_scores.will_notify. A case-rate line is escalated when it trips a notification rule (pacing below 0.5, or term_revenue_at_risk above $100,000) and no silencing rule (pacing above 1, or less than 25% of its term elapsed). notification_reasons and silence_alarm_reasons say which rules fired. Lines silenced as early-term are not escalated even with high revenue at risk; say so if asked about them. A line whose term has ended (term_days_remaining = 0) is a final shortfall, not a future risk.$$,
     $$select f.parent_account_name as employer, f.program_name, f.fee_id, round(f.pacing, 3) as pacing,
       round(f.term_revenue_at_risk, 2) as term_revenue_at_risk, r.term_days_remaining, r.notification_reasons, r.silence_alarm_reasons, r.will_notify
from marts.fct_case_rate_utilization_risk_scores r join marts.dim_fee_schedules f using (fee_id, as_of_date)
order by r.will_notify desc, f.pacing$$),

    -- RULES -----------------------------------------------------------------------------------------------------
    (30, 'rule', 'as-of date',
     $$Everything is as of {{ as_of }}. Nothing after that date exists in this data: no later revenue, no forecasts. If asked about later periods or "this year" in full, answer for the months that exist (from the first reporting month through the as-of month) and say so.$$,
     $$select min(reporting_month) as first_month, max(reporting_month) as last_month from marts.fct_program_revenue_monthly$$),
    (31, 'rule', 'employer = parent account',
     $$One employer is one parent_account_id. Several programs and child accounts (unions, subsidiaries) roll up to one employer. Always group by parent_account_id / parent_account_name when the question says employer, client, customer or account.$$,
     null),
    (32, 'rule', 'reporting month = surgery month',
     $$Revenue belongs to the month the surgery occurred (reporting_month / revenue_attribution_month), never invoice_month.$$,
     null),
    (33, 'rule', 'quarters',
     $$Quarters follow the calendar year: Q1 = Jan-Mar, Q2 = Apr-Jun, Q3 = Jul-Sep, Q4 = Oct-Dec. Use quarter_label, formatted 'YYYY-QN'.$$,
     null),
    (34, 'rule', 'current status',
     $$An episode's status is its most recent record on or before {{ as_of }}. An episode completed and later cancelled counts as cancelled and earns nothing.$$,
     null),
    (36, 'rule', 'no revenue before go-live or after term end',
     $$A program earns nothing (no case revenue, no platform fee) before its go-live date or after its term-end date (dim_programs). That is why a program can have no rows for some months, even when its fee lines are dated earlier than its go-live. Check go_live_date and term_end_date before reporting a missing month as zero activity.$$,
     $$select program_name, go_live_date, term_end_date from marts.dim_programs order by go_live_date desc, program_name$$),
    (35, 'rule', 'answer format',
     $$Lead with the number(s). Then: the definition used, the as-of date, the SQL, and any caveat from section 'data_quality' that moves the answer. Round dollars to the cent and say "USD". If a question is ambiguous or contradictory, say which reading you answered, or ask; never blend two readings into one number.$$,
     null),

    -- DATA QUALITY CAVEATS (mention when they bear on the question) ---------------------------------------------
    (40, 'data_quality', 'revenue excluded because it cannot be attributed to an employer',
     $$Excluded from the marts: revenue on fee lines with no employer program (DQ-07), and adjustments on programs that do not exist in Salesforce (DQ-17). If asked for "total" or "all" revenue, report the attributed total and say that unattributed revenue is excluded. The excluded amounts are not in the marts; they are tracked in the data-quality register (docs/findings.md).$$,
     null),
    (41, 'data_quality', 'episodes excluded from revenue',
     $$Not counted: completed episodes with no surgery date (DQ-05), surgeries outside their fee line's effective window (DQ-12), episodes billed to a platform-fee line (DQ-10; kept in fct_care_episodes with fee_type = 'PLATFORM_FEE' and no revenue), and test records (DQ-09). The marts already apply these exclusions: counts and totals from the marts need no further filtering, and you don't need to check for them in your results.$$,
     null),
    (42, 'data_quality', 'adjustments posted after the as-of date',
     $$Adjustments posted after {{ as_of }} are not in the data, even when their billing month is on or before it (DQ-21), so the latest month's adjustments can be incomplete; say so when reporting it. Guarantee credits are expected to be negative; a positive one is kept as posted pending Finance review (DQ-18) and should be pointed out when it appears in an answer.$$,
     null),

    -- UNANSWERABLE (say so plainly; do not estimate) ------------------------------------------------------------
    (50, 'unanswerable', 'savings, cost, ROI, claims',
     $$No claims, cost, savings, savings-guarantee targets or ROI data. Savings guarantee true-ups exist only as credit amounts in fct_billing_adjustments, not as achieved-savings figures.$$,
     null),
    (51, 'unanswerable', 'clinical outcomes and quality',
     $$No readmissions, complications, outcomes, quality scores or appropriateness data. Provider ids only; no provider names or Center of Excellence quality metrics.$$,
     null),
    (52, 'unanswerable', 'members, eligibility, satisfaction',
     $$No eligible-member counts (so no penetration or engagement rate), demographics, member satisfaction, NPS, app usage or member cost share. member_id is a synthetic token.$$,
     null),
    (53, 'unanswerable', 'renewals, retention, pipeline, sales',
     $$No renewal status, retention, contract value, sales pipeline, implementation timelines or prospect data. Only program go-live and term-end dates.$$,
     null),
    (54, 'unanswerable', 'future periods and forecasts',
     $$No data after {{ as_of }}. Do not forecast or extrapolate revenue or episodes. Pacing describes the past against the contract; it is not a forecast.$$,
     null)
)

select * from guide
