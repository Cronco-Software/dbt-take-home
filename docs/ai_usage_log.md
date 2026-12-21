# AI usage log

Running log for findings.md §4b (AI usage) and §4c (one catch). One entry per AI-assisted step: tool, what was asked, what was accepted or rejected, how it was validated.

1. **Project scaffold** (2026-12-16, Claude Code / Claude Opus 5.5)
   - **Asked:** scaffold a dbt-duckdb project in an empty repo, with a `requirements.in` compiled to a hashed `requirements.txt`.
   - **Produced:**
     - a venv on pyenv Python 3.13.7
     - `requirements.in` (dbt-core 1.12.*, dbt-duckdb 1.12.*) compiled with `pip-compile --generate-hashes`
     - `dbt_project.yml` with an `as_of_date` var and staging/intermediate/marts schemas
     - a repo-local `profiles.yml` and a `generate_schema_name` override
     - sources reading the CSVs in place as all-VARCHAR through dbt-duckdb `external_location`
     - README setup commands and empty stub files
   - **Validated:**
     - `pip install --require-hashes` succeeded
     - `dbt debug` passed
     - source row counts match `wc -l` minus the header (8 / 11 / 20 / 1189 / 26)
     - `dbt build` and `dbt docs generate` ran without errors on the empty project
   - **Accepted / rejected:** Accepted

2. **Staging models and data-quality EDA** (2026-12-16, Claude Code / Claude Opus 5.5)
   - **Asked:** write staging models, profile the data for issues, add dbt tests for each issue, and draft the 2c register. Also check dbt's best-practice guidance on where cleaning belongs.
   - **Produced:**
     - per-source staging folders with sources, staging models, and model YAML
     - two local generic tests (`expression_is_true`, `unique_combination_of_columns`; no packages)
     - 5 singular DQ tests
     - a 21-row draft register in `findings.md` with preliminary dollar impacts from an ad-hoc DuckDB script
   - **Validated:**
     - `dbt build -s staging` gives PASS=29, WARN=16, ERROR=0
     - parse checks: 0 unparsed surgery dates, both odd billing months parsed
     - row counts cross-checked against raw `select distinct`
   - **Not yet validated:** the dollar figures. Recompute them from the marts.
   - **Accepted / rejected:** Needed rework: too many unjustified and *clever* tests were added, creating noise in the job run that is not actionable. The scaffolding and data type enforcement were still a time saver.

3. **Reformat the 2c register** (2026-12-17, Claude Code / Claude Opus 5.5)
   - **Asked:** replace the register table in `findings.md` with one section per finding: brief description, *Detected with*, *Material impact*, *Resolution for demo*, *Proposed real fix*.
   - **Produced:** 21 `### DQ-NN: …` sections. The table's Detection, Issue detail and Test columns were merged into *Detected with*; Impact, Handling and "Real fix belongs" map to the other three fields. Figures carried over unchanged; DRAFT banner kept.
   - **Validated:** 21 DQ headings present; downstream sections intact.
   - **Accepted / rejected:** Accepted.  The agentic AI EDA data quality sweep found many issues that I missed during my initial EDA, and confirmed my own findings.

4. **Source ERD** (2026-12-18, Claude Code / Claude Opus 5.5)
   - **Asked:** create a Mermaid ERD of the provided data as a markdown file in `docs/`.
   - **Produced:** `docs/erd.md`: a Mermaid `erDiagram` of the five sources with keys and cardinalities, notes on how to read the joins, and a table mapping each broken key or relationship to its DQ-NN entry.
   - **Validated:** columns and relationships checked against the brief's data and business-rules sections, the CSV headers and the data; DQ references checked against `findings.md` and the staging YAML. Mermaid rendering not yet checked.
   - **Accepted / rejected:** lgtm

5. **Staging model descriptions** (2026-12-18, Claude Code / Claude Opus 5.5)
   - **Asked:** rewrite the staging model and column descriptions for analysts and semantic models, using only facts from `brief.md` and no developer commentary.
   - **Produced:** new `description:` text in the four staging `_models.yml` files. Every column now has a description. Tests and `# DQ-NN` comments are unchanged.
   - **Validated:** `dbt parse` succeeds; each statement checked against the brief's data and business-rules sections.
   - **Accepted / rejected:** lgtm

6. **Unit test for discount normalization** (2026-12-18, Claude Code / Claude Opus 5.5)
   - **Asked:** add a unit test on `stg_contracting__fee_schedule` for the `discount_pct_normalized` logic.
   - **Produced:** `test_discount_pct_normalized_rescales_percents` in `_contracting__models.yml`. Cases: null, 0, 0.1, 1.0 (the boundary), 5.0, 12.0 and 12.5. The input fixture is `format: sql` with VARCHAR literals, because dbt can't look up column types on the CSV-in-place source (the first `format: csv` attempt errored).
   - **Validated:** passes against a scratch DuckDB. Changing one expected value on purpose makes it fail, and the change was then reverted.
   - **Revised:** after Eric changed the rule from `> 1` to `>= 1`, FEE-D (1.0) now expects 0.01 and the description says 1.0 means 1%. Passes.
   - **Accepted / rejected:** lgtm

7. **Financial quarters seed** (2026-12-18, Claude Code / Claude Opus 5.5)
   - **Asked:** create a seed of financial quarter dates, with boundaries chosen from the range of the source data and the brief's rules.
   - **Produced:** `seeds/financial_quarters.csv` (2025-Q4 through 2027-Q1), `seeds/_seeds.yml` with descriptions, column types, key tests and a three-month-span test, and `seed-paths` plus `+schema: seeds` in `dbt_project.yml`.
   - **Validated:** profiled the date range across every source date column: earliest 2025-11-17 (`record_updated_at`), latest 2027-03-31 (fee `effective_end`, program `term_end_date`). Calendar quarters follow from the brief's "Q2 2026: April, May and June". Seed and 10 data tests build in a scratch DuckDB.
   - **Accepted / rejected:** lgtm

8. **Intermediate review, YAML and tests** (2026-12-18, Claude Code / Claude Opus 5.5)
   - **Asked:** review Eric's three intermediate models against the known data issues; write `_intermediate__models.yml` with model and column descriptions and data tests.
   - **Produced:**
     - `models/intermediate/_intermediate__models.yml`: descriptions plus error-severity invariant tests (grain, keys, as-of date, relationships to `int_account_hierarchy`), and warn-severity tests for the open DQ decisions (DQ-07/10/12/17)
     - singular test `tests/int_account_hierarchy_parent_is_top_level.sql`
     - a written review of the logic
   - **Validated:** built in a scratch DuckDB: PASS=31, WARN=4, ERROR=1. The error is `unique` on `int_billing_adjustments.memo_id`: the model doesn't yet dedupe CM-10491 (DQ-15). Each review finding was checked by query against the built models.
   - **Accepted / rejected:** accepted
   - **Follow-up:** Eric fixed bug #2 with `record_updated_date` in staging and #1 with a `qualify` dedupe on `memo_id`. Added `record_updated_date` to both YAML files and moved the as-of test onto it. Full build in a scratch DuckDB: PASS=75, WARN=11, ERROR=0. The six 2026-06-30 completions are now current.

9. **Program month spine** (2026-12-18, Claude Code / Claude Opus 5.5)
    - **Asked:** scaffold the `program_term_months` CTE in `fct_program_revenue_monthly`: one row per program per month between `go_live_date` and `term_end_date`.
    - **Produced:** the CTE, using `unnest(generate_series(...))` over month starts, inclusive of both end months; a temporary `select * from program_term_months` so the model builds.
    - **Validated:** builds in a scratch DuckDB: 125 rows, unique on (program_id, month_start), `month_start` is DATE. Each program's month count matches its go-live-to-term-end span (12 for full-year programs, 11 for PRG-210, 6 for PRG-211).
    - **Accepted / rejected:** lgtm 

10. **Mart review** (2026-12-18, Claude Code / Claude Opus 5.5)
    - **Asked:** review Eric's three mart models.
    - **Produced:** a written review: bugs, gaps against Part 2, and consistency issues for the semantic layer.
    - **Validated:** full build in a scratch DuckDB (PASS=78, WARN=11, ERROR=0). Every finding checked by query: Q2 totals, an episode-to-mart reconciliation by month, adjustments that don't land in the mart, and future-month rows.
    - **Accepted / rejected:** lgtm

11. **Mart re-review** (2026-12-18, Claude Code / Claude Opus 5.5)
    - **Asked:** re-check the marts against the unattributed-revenue decision.
    - **Produced:** a short review; fixed the stale column names in `_intermediate__models.yml` (`fiscal_quarter` → `quarter_label`, `service_line` → `program_service_line`).
    - **Validated:** the marts built in a scratch DuckDB, with a patched copy of `fct_care_episodes` standing in, because the real model still selects the removed `fiscal_quarter`. Q2 total is $1,231,501.16. Case revenue reconciles to attributed episodes.
    - **Accepted / rejected:** lgtm

12. **Mart re-check after fixes** (2026-12-18, Claude Code / Claude Opus 5.5)
    - **Asked:** re-check the marts after Eric's fixes and the new pacing definition.
    - **Produced:** a short review.
    - **Validated:** full build in a scratch DuckDB: PASS=83, WARN=9, ERROR=0. Q2 case revenue agrees across the episode and revenue marts ($981,985); Q2 total $1,231,501.16; pacing day counts are now inclusive (365 / 181).
    - **Open:** `account_id_1` still in the revenue mart; FEE-390 tops the pacing ranking with 0 episodes; 2b's pacing ratio and revenue at risk are still missing.
    - **Accepted / rejected:** lgtm

13. **Mart re-check #3** (2026-12-18, Claude Code / Claude Opus 5.5)
    - **Asked:** re-check the marts after Eric's latest fixes.
    - **Validated:** build PASS=83, WARN=9, ERROR=0. `account_id_1` gone; FEE-390 out of pacing; pacing is now a ratio. Q2 total unchanged at $1,231,501.16.
    - **Open:** the revenue mart's final select dropped the component columns and `quarter_label`/`fiscal_year` that 2a needs; revenue at risk is still missing for 2b.
    - **Accepted / rejected:** lgtm

14. **Register audit and assumptions placeholders** (2026-12-19, Claude Code / Claude Opus 5.5)
    - **Asked:** put the 2c register in order and in Eric's format and tone; validate each material impact; flag resolutions the models don't enforce; suggest detection tests; add DRAFT placeholders to assumptions.md for assumptions the models make implicitly.
    - **Produced:** reordered register (DQ-01…21, with the IDs in the headings), a `dbt test` line per entry, review-note blockquotes (⚠ not enforced / suggested test), restored DQ-09, rewrote DQ-14's impact and resolution (both had been copied from DQ-06), and 13 DRAFT assumption placeholders.
    - **Validated:** `dbt build` PASS=83 WARN=9 ERROR=0. Every figure recomputed by query against staging, intermediate and the marts. Corrections: DQ-01 $65,331 → $59,431 (20 of the 22 duplicate rows land on reportable Q2 episodes); DQ-13 $118,200.76 → $109,584.16 (April platform fee and the July-posted memo are no longer in the marts); DQ-11 92 → 93 rows; DQ-06 "×0.001" → "×0.01".
    - **Model gaps found:** `int_billing_adjustments`'s posted-date filter contradicts DQ-21/DQ-19; three warn tests can never fire (`discount_pct_raw_is_a_fraction` tests the normalized column; `int_episode_events_current.program_id` not_null runs after the filter that removes nulls; `is_test_record` accepted_values); FEE-311's pacing window and its revenue window disagree.
    - **Accepted / rejected:** lgtm

15. **Dead tests removed, register tests created** (2026-12-19, Claude Code / Claude Opus 5.5)
    - **Asked:** remove the tests that can never fire; make sure every test the register suggests exists.
    - **Produced:**
      - Removed: `discount_pct_raw_is_a_fraction` (it ran on the normalized column); `not_null` on `int_episode_events_current.program_id` and `fee_type` (the model filters `program_id is not null` before either test runs, and fee_type is null only when program_id is); `accepted_values [false]` on `int_episode_events_current.is_test_record`.
      - Added warn tests: `dq06_discount_pct_raw_is_a_fraction`, `dq09_no_test_records`, `dq11_records_not_after_extract_date`, `dq18_guarantee_credits_are_not_positive`, `dq19_adjustment_amount_outliers`, `dq21_adjustments_posted_on_or_before_as_of_date` (YAML); `dq12_completed_surgery_within_fee_window`, `dq14_account_names_unique_case_insensitive`, `dq20_fee_lines_start_after_program_go_live` (singular).
      - Added an error test: `completed_episodes_reconcile_to_marts`.
      - Pointed each register entry's `dbt test` line at the real test.
    - **Validated:** `dbt build` PASS=80 WARN=18 ERROR=0. Each `dq*` test warns exactly the count the register predicted (2, 15, 93, 4, 1, 2, 1, 2, 4). The reconciliation passes. A mutation check of its compiled SQL confirmed both branches fail when they should: dropping the DQ-12 bucket gives 4 failures, and adding $1 to one program-month gives 1.
    - **Accepted / rejected:** needed rework: magic strings in tests that would fall down in production. They will be left for the demo, but we need to document that this is only acceptable during for a demo.

16. **Demo-only comments on magic-value tests** (2026-12-19, Claude Code / Claude Opus 5.5)
    - **Asked:** wherever an added test relies on a magic number or string, add a comment saying it is demo-only and how production would establish the expectation.
    - **Produced:** YAML comments on `dq06` (the scale cutoff of 1), `dq09` (TEST naming patterns), `dq18` (free-text reason) and `dq19` (the $20k threshold), plus a one-line comment on the patterns in `stg_care_platform__episode_events`.
    - **Validated:** `dbt build` PASS=80 WARN=18 ERROR=0, unchanged.
    - **Accepted / rejected:** lgtm

17. **Register cleanup** (2026-12-19, Claude Code / Claude Opus 5.5)
    - **Asked:** clean up findings.md so it follows the rule that each code decision is backed by the register or by assumptions.md, not both.
    - **Produced:** removed the DQ-10 and DQ-12 review notes; rewrote the DQ-10 resolution to describe what the code now does (`dim_fee_schedules` counts episodes only on CASE_RATE lines); changed the DQ-20 note to ask for the rule in the resolution rather than in assumptions.md.
    - **Validated:** checked the DQ-10 wording against the rebuilt `dim_fee_schedules` (platform-fee lines show a null episode count).
    - **Accepted / rejected:** lgtm

18. **YAML and date tests for int_fee_schedules_enriched** (2026-12-19, Claude Code / Claude Opus 5.5)
    - **Asked:** add the YAML entry for Eric's new `int_fee_schedules_enriched` and move the date tests we created onto it.
    - **Produced:**
      - Model and column descriptions; key, relationship and not_null tests.
      - Moved `fee_schedule_effective_window_is_valid` from staging.
      - Turned the singular `dq20` test into a generic warn test on the model.
      - Added three error invariants on the corrected window: start on or after go-live, end on or before term end, start ≤ end.
      - Repointed `dq12` and the reconciliation's DQ-12 bucket to the corrected window, so they match `int_episode_events_current`.
      - Updated the DQ-20 entry in findings.md.
    - **Validated:** `dbt build` PASS=96 WARN=17 ERROR=0. dq12 still warns 4 and dq20 warns 2. Q2 total unchanged at $1,231,501.16.
    - **Found:** pacing in `dim_fee_schedules` still uses the raw window for its day counts (FEE-311 still 0.58). `int_billing_adjustments` now inner-joins programs, which drops PRG-299 (DQ-17 says it is reported as UNKNOWN) and makes its `not_null` warn on account_id unable to fire. Its YAML still describes `program_name`/`program_*` columns that the model no longer outputs.
    - **Accepted / rejected:** lgtm

19. **Follow-up on the pacing fix and the adjustment inner join** (2026-12-19, Claude Code / Claude Opus 5.5)
    - **Asked:** Eric fixed pacing to use the corrected window and confirmed that the inner join in `int_billing_adjustments` is intentional.
    - **Produced:**
      - Rewrote the `int_billing_adjustments` YAML to match the model's output columns: added `fiscal_quarter`/`fiscal_year`; renamed to `service_line`, `tpa_name`, `funding_type`; dropped `program_name` and the UNKNOWN wording.
      - Replaced the dead `not_null` warn on account_id with error-severity not_null and relationships tests, which guard the inner join.
      - Updated DQ-17 (excluded from all marts) and DQ-20 (pacing now on the clipped window; removed the ⚠ note), and refreshed the banner's build counts.
    - **Validated:** `dbt build` PASS=100 WARN=17 ERROR=0. FEE-311 pacing is 0.79 (23 / 29.1), down from fifth worst to eighth. Q2 total unchanged at $1,231,501.16.
    - **Accepted / rejected:** lgtm

20. **Posted-date decision applied to the register** (2026-12-19, Claude Code / Claude Opus 5.5)
    - **Asked:** Eric decided to keep the posted-date filter in `int_billing_adjustments`, because the as-of date is the state of the universe and memos posted later haven't happened yet. Update the register to match.
    - **Produced:**
      - DQ-21: resolution changed to "excluded", impact reworded, Eric's production point about back-dated and corrected events added to the proposed fix.
      - DQ-19: impact and resolution now say CM-10777 is excluded as of 6/30.
      - Removed both ⚠ notes and the banner's ⚠ legend.
    - **Validated:** figures unchanged from entry 14 (−$57,093.97; Q2 $1,231,501.16 vs $1,174,407.19). No model changes.
    - **Accepted / rejected:** lgtm

21. **Final data-integrity audit** (2026-12-19, Claude Code / Claude Opus 5.5, fresh-context subagent)
    - **Asked:** an independent, read-only audit of the raw data, the register, the model logic, undocumented decisions and the tests, run in a subagent with no conversation context.
    - **Produced:** a findings report.
      - No model bugs that move 2a/2b; totals reconcile across layers (Q2 $1,231,501.16).
      - Gaps: 7 COMPLETED → CANCELLED reversals (−$21,256 Q2) and invoice_month lag (+$12,972 if grouped by invoice month) are not in the register.
      - Stale text: DQ-04 lists `surgery_date_parses` as warn, but it is now error. DQ-11, DQ-05 and DQ-07 lack 2b figures. DQ-10's accepted_values test warns 1 distinct value, not 6 episodes. DQ-18's "every other credit is negative" ignores CM-10443 (+$2,147.07 invoice correction).
      - Integrity tests to add with the marts YAML; latent risks with $0 impact today.
    - **Validated:** spot-checked by query: `surgery_date_parses` has no severity in the YAML, so it runs as error; 7 reversals, $21,256; DuckDB `1/0` returns `inf`. The subagent recomputed all other register figures and they match.
    - **Accepted / rejected:** lgtm

22. **Reversal test and register fixes from the audit** (2026-12-19, Claude Code / Claude Opus 5.5)
    - **Asked:** add a generic test for COMPLETED → CANCELLED reversals without changing model code; apply audit items 3–6 to the register.
    - **Produced:**
      - Generic test `tests/generic/no_status_reversal.sql`, applied as `episode_completed_then_cancelled` on staging `episode_status` (warn, limited to records on or before the as-of date).
      - Register fixes: DQ-04 severity → error; 2b figures added to DQ-05, DQ-07 and DQ-11; DQ-10's test count explained; DQ-18's wording limited to guarantee and goodwill credits, noting CM-10443.
    - **Validated:** the new test warns 7, matching the audit's list. I recomputed every new 2b figure myself rather than taking the subagent's (FEE-316 0.535 → 0.713, rank 3 → 5; FEE-309 0.887 → 0.914 under the DQ-05 fallback; FEE-390 38 / 39.7). `dbt build` PASS=100 WARN=18 ERROR=0.
    - **Accepted / rejected:** lgtm

23. **DQ-02 draft** (2026-12-19, Claude Code / Claude Opus 5.5)
    - **Asked:** draft DQ-02 for the COMPLETED → CANCELLED reversals found in the audit.
    - **Produced:** a DQ-02 register entry in Eric's format, marked *(DRAFT)*; a DQ-02 reference in the YAML comment on `episode_completed_then_cancelled`. (The banner had already been removed.)
    - **Validated:** by query: 14 reversal episodes in total, 7 on or before 6/30, all Q2 surgeries, $21,256 (3 × $2,992 + $3,000 + $3,100 + $3,300 + $2,880). All 7 cancel at the same time of day as the completion, 10–39 days later. Pacing with them counted: FEE-308 0.818 → 0.851, FEE-311 0.789 → 0.824. FEE-311 and FEE-302 swap 8th/9th; the worst seven are unchanged.
    - **Accepted / rejected:** lgtm

24. **Part 2 analysis scaffolds** (2026-12-19, Claude Code / Claude Opus 5.5)
    - **Asked:** boilerplate dbt analyses for 2a and 2b.
    - **Produced:** `analyses/q2a_revenue_by_employer_month.sql` and `analyses/q2b_utilization_risk.sql`. Each has a header with the brief's question, a TODO for the output grain, the target CSV path, a `ref()` to the source mart, and empty CTE stages. No answer logic: the SQL is Eric's to write.
    - **Validated:** both compile with `dbt compile`.
    - **Noted:** `dim_fee_schedules` has no revenue-at-risk column yet, which 2b needs (a TODO in the 2b header).
    - **Accepted / rejected:** lgtm

25. **DQ-03 draft: invoice_month lag** (2026-12-19, Claude Code / Claude Opus 5.5)
    - **Asked:** draft the register entry for the invoice_month issue deferred from the final audit.
    - **Produced:** DQ-03 in `docs/findings.md` (marked DRAFT) and a warn test, `dq03_invoice_month_within_one_month_of_surgery`, on `int_episode_events_current` (with a DEMO ONLY comment on the one-month tolerance).
    - **Validated:** profiled from the marts. 16 of 638 completed episodes lag by exactly one month, all surgeries on the 27th–31st. Grouping Q2 by invoice month gives $994,957 against $981,985 by surgery month (+$12,972). The test passes with 0 rows; at zero-month tolerance the same expression would flag the 16.
    - **Accepted / rejected:** lgtm

26. **Review of the 2a/2b analyses against the brief** (2026-12-20, Claude Code / Claude Opus 5.5)
    - **Asked:** review `q2a_revenue_by_employer_month.sql` and `q2b_utilization_risk.sql` against the 2a/2b requirements; check whether the brief really requires CSV outputs.
    - **Produced:** a review with no file changes. CSV is required: Deliverables, "Your Part 2 outputs, as CSV files in the repo" (in both the .md and the .docx). 2a: the adjustments column is missing, and a running cumulative stands in for a quarter total. 2b: does not run (`case_rate_lines` is undefined); `expected_episodes` shows full-term `projected_episodes`, not the pro-rated figure; sort is `pacing desc`; the silence rules hide FEE-312 (an ended pilot at 0.30); RaR extrapolates over the whole term.
    - **Validated:** ran both against a copy of `carrum.duckdb`, with refs swapped by hand for `marts.*` because a DuckDB CLI session held the lock. Q2 mart total is $1,231,501.16; adjustments reconcile to int_billing_adjustments (−$21,483.84, none dropped).
    - **Accepted / rejected:** lgtm, nice catch

27. **CSV export script for Part 2** (2026-12-20, Claude Code / Claude Opus 5.5)
    - **Asked:** a script that exports the analyses to CSV in `outputs/`.
    - **Produced:** `scripts/export_analyses.py`. It runs `dbt compile --select path:analyses`, so the SQL is never stale; runs each compiled query read-only against `carrum.duckdb`; writes `outputs/<name>.csv` through a temp file plus rename; reports every failure and exits 1. It takes optional analysis names as arguments. Also added the run command and a short explanation to the README.
    - **Validated:** ran on a scratch copy of the project, because a DuckDB CLI session held the lock on the real file. q2a: 17 rows written, exit 0. Full run: q2a written, q2b reported FAIL (`case_rate_lines` undefined, a known bug in the analysis), exit 1. The lock failure now prints a one-line hint instead of a traceback.
    - **Accepted / rejected:** lgtm

28. **Debug: dim_fee_schedules binder error** (2026-12-21, Claude Code / Claude Opus 5.5)
    - **Asked:** debug a `dbt run` error on `dim_fee_schedules`; Eric suspected DuckDB's message was wrong.
    - **Produced:** a diagnosis, with no change to the model. `expected_episodes_to_date` is aliased twice in the `pacing` CTE. DuckDB resolves a lateral alias reference to the later definition, so the reference in the `pacing` CASE counts as "before it is defined." Minimal repro: `select 1 as a, a+1 as b, 5 as a` raises the same error.
    - **Validated:** with the duplicate line removed, the compiled SQL runs. FEE-307: expected to date 19.84, `revenue_gap_to_date` $67,650, `term_revenue_at_risk` $136,422 (matches the figures from the entry-26 review).
    - **Accepted / rejected:** lgtm :facepalm:

29. **Final review of the Part 2 analyses** (2026-12-21, Claude Code / Claude Opus 5.5)
    - **Asked:** one final review of the 2a and 2b analyses.
    - **Produced:** a review, with no file changes. 2a is unchanged since entry 26: no adjustments column and no quarter total. 2b now runs and FEE-312 escalates, but `expected_episodes` is still full-term `projected_episodes`; it outputs two revenue-at-risk columns while the High RaR rule uses the extrapolated one; the sort is still `pacing desc`; it shows the child account rather than the employer (EMP-102 prints as lowercase "alder ridge logistics"); the floats are not rounded. Outside Part 2: `models/marts/` has no YAML (no descriptions, grain or tests), which the brief requires.
    - **Validated:** `dbt build` passes; `scripts/export_analyses.py` wrote q2a with 17 rows and q2b with 11, exit 0. Read the CSVs directly.
    - **Accepted / rejected:** lgtm

30. **Clean-clone test** (2026-12-21, Claude Code / Claude Opus 5.5)
    - **Asked:** verify that the repo can be cloned and run using only the README.
    - **Produced:** a fresh clone of `origin/main` (eee2c41) into a scratch directory. Ran the README commands verbatim in a clean shell (`env -i`, no profile, a bare Python 3.13.7 on PATH; the project's existing venv excluded).
    - **Validated:**
      - `pip install --require-hashes` succeeded
      - `dbt build` PASS=186, WARN=18, ERROR=0
      - `dbt docs generate` wrote the catalog
      - `export_analyses.py` wrote both CSVs, byte-identical to the committed `outputs/`, and the working tree was clean afterwards
      - Part 3 static checks pass on the fresh DB
      - macOS: every pin resolves to a macOS arm64 and x86_64 wheel except `dbt-core-experimental-parser`, which is a pure-Python sdist; no darwin-only dependencies
    - **Not tested:** an actual Mac.
    - **README gaps found:** the `<repo-url>` placeholder and the two TODO sections (overview; LLM usage).
    - **Accepted / rejected:** lgtm
