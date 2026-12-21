# Part 3 plan: a pipeline an LLM can use

Approved by Eric on 2026-12-19. Work happens on branch `part3-llm-pipeline` in a separate worktree.

## Setup (M0)
- Worktree `../dbt-take-home-part3` on branch `part3-llm-pipeline`, from `main` (38560d8). It has its own `carrum.duckdb` and reuses the main `.venv` by absolute path.
- My log entries go in a new file, `docs/ai_usage_log_part3.md`, so they don't conflict with your log on `main`. We merge the two at the end.
- **Accept:** `dbt build` in the worktree gives ERROR=0, and `git status` in your checkout is unchanged.

## M1. Marts YAML
- Add `models/marts/_marts__models.yml` covering all 6 marts: the grain stated, every column described, and each description tied to model behavior, assumptions.md and the DQ register.
- Add integrity tests (error): unique grains; reconciliations for adjustments and platform fees; a 0–1 range check on the discount.
- **Accept:** `dbt build` gives ERROR=0, `dbt docs generate` succeeds, and a script confirms no mart column is left without a description.

## M2. Metadata design
- A short design note covering three layers:
  - `AGENTS.md`: routing, rules, refusals.
  - Docs persisted into DuckDB with `persist_docs`, so the comments live in the database itself.
  - A `marts.llm_guide` table built by dbt: metric definitions, canonical queries, and known-unanswerable topics.
- **Accept:** a fresh session given only `carrum.duckdb` (no repo) can find the metric definitions and the grain of every mart.

## M3. Eval set
- Read Carrum's blog posts for the topics and vocabulary a VP would use.
- 7 answerable questions, plus the 2a and 2b questions. Phrased the way a busy VP writes: typos, shorthand, some self-contradictory.
- 3 unanswerable questions, e.g. clinical outcomes, member satisfaction, cost savings.
- 3 nonsense or invalid questions, each with an expected "clarify or refuse" behavior.
- Expected answers go in `evals/expected/`, which the test agent can't see. Splits: 5 tuning questions and 10 held-out.
- **Accept:** every expected answer has the SQL that produced it from the marts, and the held-out set is kept out of the tuning loop.

## M4. AGENTS.md for Sonnet 5.5
- Short, imperative instructions: which mart answers which question, the rules for as-of date and current status, how to show the SQL behind each answer, and when to refuse or ask for clarification.
- **Accept:** under 150 lines, and it agrees with the marts YAML and llm_guide (a script checks shared terms).

## M5. Test harness
- Run each question through a `blind-reviewer` subagent pinned to Sonnet, with a fresh context per question, against the worktree.
- Score each answer against `evals/expected/`: correct number (within $1), correct refusal, or correct clarification. Results go in `evals/results/run_NN.md`.
- **Accept:** a tuning run produces a scored report.

## M6. Iterate
- Repeat change, test, evaluate on the tuning split. Fixes go in the project (YAML, llm_guide, AGENTS.md), never in the questions.
- Stop when the tuning split scores 100% and the held-out split scores at least 90% with no confident wrong numbers, or after 20 iterations.
- **Accept:** results per iteration logged, final held-out score reported honestly, and a list of misses traced to their cause.

## M7. Hand-off
- Push `part3-llm-pipeline` and open a PR.
- **Blocker:** `gh` isn't installed and the GitHub MCP server failed to connect. If neither works by then, I push and give you the compare URL instead.
- **Accept:** branch pushed; PR open, or compare link provided.
