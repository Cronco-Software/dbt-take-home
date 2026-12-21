# AI usage log: Part 3

Part 3 runs on branch `part3-llm-pipeline`, so its entries live here rather than in `docs/ai_usage_log.md`, to avoid merge conflicts. Merge into the main log when Part 3 is done. Same format: asked / produced / validated / accepted-rejected.

1. **Part 3 plan and worktree** (2026-12-19, Claude Code / Claude Opus 5.5)
   - **Asked:** plan Part 3 end to end (milestones with acceptance criteria), then run it in a separate git worktree without touching Eric's Part 2 work.
   - **Produced:** `docs/part3_plan.md`; worktree `../dbt-take-home-part3` on branch `part3-llm-pipeline` from 38560d8.
   - **Validated:** M0: `dbt build` in the worktree PASS=100 WARN=18 ERROR=0. `git status` in Eric's checkout is identical before and after.
   - **Accepted / rejected:** plan approved by Eric

2. **M1: marts YAML and integrity tests** (2026-12-19, Claude Code / Claude Opus 5.5)
   - **Asked:** describe all six marts, grounded in model behavior, assumptions and the DQ register; add the integrity tests the final audit called for.
   - **Produced:**
     - `models/marts/_marts__models.yml`: grain stated per mart, all 99 columns described, DQ references explained inline.
     - Error tests: unique grains, total = sum of components, revenue only on completed case-rate episodes, pacing only on case-rate lines, discount within 0–1, relationships.
     - Singular tests `adjustments_reconcile_to_revenue_mart` and `platform_fees_reconcile_to_revenue_mart`.
     - `persist_docs` on marts in `dbt_project.yml`.
     - `evals/scripts/check_mart_docs.py`.
   - **Validated:** `dbt build` PASS=171 WARN=18 ERROR=0; `dbt docs generate` succeeds; check_mart_docs finds every table and column commented in carrum.duckdb. Mutation check: adding $1 to adjustments gives 20 failures; one extra platform-fee month gives 5.
   - **Accepted / rejected:** revisions handled via pr comments

3. **M2–M4: metadata design, llm_guide, eval set, AGENTS.md** (2026-12-19, Claude Code / Claude Opus 5.5)
   - **Asked:** design the LLM-facing metadata, build an eval set informed by Carrum's blog, and write AGENTS.md for Sonnet 5.5.
   - **Produced:**
     - `docs/llm_pipeline_design.md`.
     - `marts.llm_guide` model (32 rows: tables, metrics, rules, data-quality caveats, unanswerable topics; 5 tested example queries).
     - `evals/questions.yaml` (15 questions) and `evals/expected/answers.yaml`; `evals/README.md`.
     - `AGENTS.md` (86 lines) and a `CLAUDE.md` pointer.
     - `check_guide_sql.py` and `check_consistency.py`.
   - **Validated:**
     - Blog research by a web-fetch subagent read 7 carrumhealth.com pages (the first attempt used a wrong domain and got 404s).
     - DB-only check: a Sonnet subagent given only a copy of carrum.duckdb found every mart's grain, the revenue and pacing definitions, and the unanswerable topics, citing the guide rows and comments.
     - All guide SQL runs; the consistency check passes; every expected number recomputed from the marts.
   - **Caught:** my first AGENTS.md draft quoted the held-out questions' own wording as examples (H5, H6, H9, H10). That would have inflated the held-out score; replaced with generic wording before any run. The DQ-derived facts in the guide and YAML (e.g. Harrow's April) predate the questions and stay.
   - **Accepted / rejected:** revisions handled via pr comments

4. **M5–M6: eval runs 01 and 02** (2026-12-19, Claude Code / Claude Opus 5.5 orchestrating; Claude Sonnet 5.5 answering)
   - **Asked:** run the eval set against the pipeline, score it, iterate until the acceptance criteria or 20 iterations.
   - **Produced:** `evals/results/run_01.md` (tuning 5/5) and `run_02.md` (held-out 10/10, one borderline; 0 confident wrong numbers). One project change, from tuning: a go-live rule row in `llm_guide`.
   - **Validated:** every answer scored by hand against `evals/expected/answers.yaml`; every number compared to the expected SQL output.
   - **Caught:** the subagent harness ran from Eric's main checkout, so the gitignored `CLAUDE.local.md` dev notes leaked into the answering agents (two answers cited "project notes" / "background notes"). It changed no outcome, but the runs weren't fully blind. A clean `claude -p` run from inside the worktree reproduced T2 correctly. Auto mode blocked running the full set that way; that needs Eric's approval.
   - **Accepted / rejected:** revisions handled via pr comments

5. **M6: clean eval run 03** (2026-12-19, Claude Code / Claude Opus 5.5 orchestrating; Claude Sonnet 5.5 answering via headless `claude -p`)
   - **Asked:** Eric approved running the full set in clean headless sessions from inside the worktree.
   - **Produced:** `evals/scripts/run_eval.py` and `evals/results/run_03.md` plus raw answers in `run_03/`. Tuning 5/5, held-out 10/10 (H10 borderline), 0 confident wrong numbers.
   - **Validated:** scored every answer by hand against `evals/expected/answers.yaml`. Re-queried the mart to confirm H5's new claim (18 case-rate + 1 on FEE-403). Grep'd all answers for dev-note leakage; none found.
   - **Accepted / rejected:** revisions handled via pr comments

6. **Rebase onto term_revenue_at_risk; eval run 04** (2026-12-19, Claude Code / Claude Opus 5.5; Claude Sonnet 5.5 answering)
   - **Asked:** after Eric added `term_revenue_at_risk` and made staging/intermediate ephemeral, rebase and re-evaluate. Before that, review Eric's revenue-at-risk definition and his change.
   - **Produced:**
     - Review findings: the first draft computed forecast revenue, not the shortfall (Eric fixed it). `greatest()` skips NULLs, so platform-fee lines get 0 (still open). The first materialization change produced views, not ephemeral models (Eric fixed it). All three were verified with a scratch build.
     - After the rebase: AGENTS.md, guide and YAML updated to Eric's column; two new tests; H1 answer key updated; `evals/results/run_04.md`.
   - **Validated:** rebuilt from scratch (PASS=170 WARN=19 ERROR=0; only marts and seeds in the file). Ran all three check scripts. Scored all 15 answers against the marts: tuning 5/5, held-out 10/10, 0 wrong numbers.
   - **Accepted / rejected:** revisions handled via pr comments

7. **PR #1 review: rebase, marts YAML, new eval questions** (2026-12-21, Claude Code / Claude Opus 5.5)
   - **Asked (PR review):** rebase onto main; update the marts YAML for the mart changes; add questions that exercise the new mart and the `dim_fee_schedules` changes.
   - **Produced:**
     - rebased the 8 branch commits onto `main` (no conflicts)
     - marts YAML: renamed `dim_fee_schedules` pacing columns, documented `as_of_date` and `revenue_gap_to_date`, made the `term_revenue_at_risk` case-rate test `error` (now fixed in the model), and documented and tested `fct_case_rate_utilization_risk_scores`
     - `llm_guide` (new table topic 16 and escalation metric 27) and `AGENTS.md` (table row, rule 9) updated, with stale column names replaced
     - held-out questions H11–H14 with expected answers; eval README counts and stopping rule updated
   - **Validated:** `dbt build` PASS=185, WARN=19, ERROR=0; all three static checks pass; the SQL for every expected answer runs and its values match the marts.
   - **Not done:** an eval run on H11–H14.
   - **Flagged for Eric:** `revenue_gap_to_date` is 0, not null, on the 5 platform-fee lines (same `greatest()` NULL issue); covered by a warn test.
   - **Follow-up:** Eric fixed `revenue_gap_to_date` on main (b300dd7). Rebased again and promoted its case-rate-only test to `error`. Build PASS=186, WARN=18, ERROR=0. Platform-fee lines are now null for both risk columns. Static checks pass.
   - **Accepted / rejected:** revisions handled via pr comments

8. **Remove demo-specific observations from the LLM-facing docs** (2026-12-21, Claude Code / Claude Opus 5.5)
   - **Asked:** take references to specific observations in the demo data out of the marts YAML (overfit, not production-appropriate), and update `llm_guide` and `AGENTS.md` to match.
   - **Produced:**
     - marts YAML: removed fee, program, account and memo ids, employer names, dollar amounts, counts, observed value lists and hardcoded dates. Descriptions now state the rule or the class of issue with its DQ-NN reference; the as-of date is described as the project var.
     - `llm_guide`: same treatment. The as-of date is still rendered from `var('as_of_date')`, the data-quality topics describe the issue classes and point to the register, and topic 30 gains a coverage query (first and last reporting month) in place of "Jan–Jun 2026".
     - `AGENTS.md`: says where to read the as-of date; the quarter rule is generic; the canonical revenue query is marked as parameterized by quarter.
     - `check_consistency.py`: reads the as-of date from `dbt_project.yml`, requires `llm_guide` to render it, and fails if AGENTS.md or the marts YAML hardcodes entity ids or dates.
   - **Validated:** `dbt build` PASS=186, WARN=18, ERROR=0; all three static checks pass; no persisted mart comment or guide topic contains a demo id, employer name or dollar figure; the new check fails when a fee id is added to AGENTS.md.
   - **Not done:** an eval re-run. Earlier passes on T1 and H4 (Harrow's missing April) may have leaned on the removed examples.
   - **Accepted / rejected:** revisions handled via pr comments

9. **Eval run 05** (2026-12-21, Claude Code / Claude Opus 5.5 orchestrating; Claude Sonnet 5.5 answering)
   - **Asked:** force-push the rebased branch, then re-run the full eval.
   - **Produced:** force-pushed `part3-llm-pipeline` (0049342); ran all 19 questions; scored them in `evals/results/run_05.md`.
   - **Validated:** each answer scored by hand against `evals/expected/answers.yaml`. Tuning 5/5, held-out 13/14, 0 confident wrong numbers. H10 failed (contradiction not named); H12 has a prose error about the term length; T1 hedged on Harrow's go-live after the example was removed.
   - **Accepted / rejected:** revisions handled via pr comments
