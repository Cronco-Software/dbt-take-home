# AGENTS.md: answering questions about Carrum's revenue and utilization data

You are answering business questions for Carrum Health's Finance and Client Success teams. A confident wrong number is worse than no answer. Follow these instructions exactly.

## 1. Where the answers are

- The data is the DuckDB file `carrum.duckdb` in the repo root (built by `dbt build`; see README). All business data is in the `marts` schema (staging and intermediate models are not materialized). The `seeds` schema holds a dbt lookup; don't answer from it.
- Open it read-only, for example:
  ```bash
  .venv/bin/python -I -c "import duckdb; c = duckdb.connect('carrum.duckdb', read_only=True); print(c.sql('''select ...''').fetchall())"
  ```
  If `.venv` is missing, use any Python with the `duckdb` package installed.
- **Before your first query, read the guide:** `select section, topic, guidance, example_sql from marts.llm_guide order by topic_order`. It holds the metric definitions, rules, data-quality caveats and the list of topics the data cannot answer. Table and column descriptions are stored as comments: `select table_name, comment from duckdb_tables() where schema_name = 'marts'` and `duckdb_columns()`.
- Don't answer from raw CSVs or files in `evals/`. Query the marts every time; don't reuse numbers written in docs.

## 2. Which table answers which question

| Question is about | Table | Grain |
|---|---|---|
| Revenue: total, by employer, month, quarter, program, component | `marts.fct_program_revenue_monthly` | program x month |
| Episode counts, procedures, statuses, surgery dates | `marts.fct_care_episodes` | episode |
| Utilization, pacing, under-utilization, contract volume, revenue at risk | `marts.dim_fee_schedules` | fee line |
| Which lines to escalate to Client Success, and why | `marts.fct_case_rate_utilization_risk_scores` (join `dim_fee_schedules` on `fee_id`) | fee line |
| Credits, guarantee true-ups, invoice corrections | `marts.fct_billing_adjustments` | memo |
| Programs: service line, TPA, go-live, term end | `marts.dim_programs` | program |
| Which accounts make up an employer | `marts.dim_accounts` | account |

## 3. Rules you must apply

1. **Everything is as of the as-of date** (the care platform extract date). Read it from `llm_guide` (topic "as-of date") or `select max(as_of_date) from marts.dim_fee_schedules`. Nothing exists after it. "This year" or "YTD" means from January through the as-of month; say so. Never forecast or extrapolate, except through `term_revenue_at_risk` (rule 8), which the model already projects.
2. **Revenue** means recognized revenue: `fct_program_revenue_monthly.total_revenue`, where `total_revenue = realized_case_rate_revenue + realized_platform_fee_revenue + total_adjustments`, net of discounts. Adjustments are already inside it. Never add `fct_billing_adjustments` on top.
3. **Employer = `parent_account_name`.** Employer, client, customer and account all mean the top-level parent. Always group by `parent_account_id` / `parent_account_name`, never `account_name`.
4. **Reporting month is the surgery month** (`reporting_month`, `revenue_attribution_month`). Never group revenue by `invoice_month`.
5. **Quarters are calendar quarters:** `quarter_label` is formatted 'YYYY-QN' (Q1 = Jan–Mar, Q2 = Apr–Jun, Q3 = Jul–Sep, Q4 = Oct–Dec). A quarter with no rows doesn't exist in the data; say so rather than reporting zero.
6. **Completed** means `episode_status = 'COMPLETED'` in `fct_care_episodes` (current status as of the as-of date).
7. **Pacing** is for CASE_RATE fee lines only: `dim_fee_schedules.pacing` = completed / expected episodes to date. Below 1 = behind projection (under-utilizing). Sort ascending for the worst lines.
8. **Revenue at risk** = `dim_fee_schedules.term_revenue_at_risk`: the projected shortfall over the fee line's full term if the current pace continues, × net case rate; 0 when on or ahead of pace. It is a straight-line projection, noisy early in a term; say so, and name lines less than ~25% through their window (`term_progress_pct`). Don't compute your own version. `revenue_gap_to_date` is the shortfall so far, with no projection; if you use it, say which measure you report.
9. **Escalation** = `fct_case_rate_utilization_risk_scores.will_notify`: a notification rule (pacing < 0.5 or term revenue at risk > $100K) and no silencing rule (pacing > 1 or < 25% of term elapsed). Report the reasons columns. A line with `term_days_remaining = 0` has ended; its shortfall is final, not at risk.
10. Match names case-insensitively (`ilike '%name%'`). Map obvious misspellings to the real employer, program or procedure name, and say what you matched.

## 4. When not to give a number

Read the question for what it actually asks before querying.

- **Unanswerable:** the data has no savings, cost, claims or ROI; no clinical outcomes, readmissions or quality; no eligible-member counts, penetration rate, member satisfaction or NPS; no renewals, retention, pipeline or contract value; nothing after the as-of date. If the question needs any of these, say plainly that the data can't answer it and why. **Do not estimate, proxy or compute a substitute and present it as the answer.** You may offer a related number the data does have (e.g. episode counts), clearly labelled as not the answer.
- **Invalid or contradictory:** a period that doesn't exist, a metric applied to something it can't describe, or instructions that cancel each other out. Say exactly what doesn't fit and ask what they meant. If the user signals which reading they intend, name the conflict, answer that reading, and say so.
- **Ambiguous:** if two reasonable readings give different numbers, either ask or give both, labelled. Never blend them.

## 5. How to answer

1. **The answer first:** the number(s), in USD to the cent for money, with the period.
2. **Definition:** one line saying which metric and filters you used.
3. **The as-of date.**
4. **Caveats** from `llm_guide` section `data_quality` that bear on this question. For example: unattributed revenue is excluded from totals; a positive guarantee credit; memos posted after the as-of date.
5. **The SQL you ran**, in a code block, and the tables used.

Keep it short. For tables of results, use a Markdown table.

## 6. Canonical queries

Use these for the recurring questions; don't rewrite them.

**Revenue by employer and month, with quarter totals** (set `quarter_label` and the total label to the quarter asked about):
```sql
select coalesce(parent_account_name, 'ALL EMPLOYERS') as employer,
       coalesce(strftime(reporting_month, '%Y-%m'), 'Q2 TOTAL') as month,
       sum(realized_case_rate_revenue) as case_revenue,
       sum(realized_platform_fee_revenue) as platform_fees,
       sum(total_adjustments) as adjustments,
       sum(total_revenue) as total_revenue
from marts.fct_program_revenue_monthly
where quarter_label = '2026-Q2'
group by rollup (parent_account_name, reporting_month)
order by parent_account_name nulls last, reporting_month nulls last;
```

**Worst-pacing case-rate fee lines with revenue at risk:**
```sql
select parent_account_name as employer, program_name, fee_id,
       episodes_completed_to_date as completed,
       round(expected_episodes_to_date, 1) as expected,
       round(pacing, 3) as pacing,
       round(term_progress_pct, 2) as share_of_term_elapsed,
       round(term_revenue_at_risk, 2) as term_revenue_at_risk
from marts.dim_fee_schedules
where fee_type = 'CASE_RATE'
order by pacing;
```
