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
   - **Accepted / rejected:** pending Eric's review
