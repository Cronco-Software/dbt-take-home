# LLM pipeline: metadata design

**Goal:** an LLM with only the repo and `carrum.duckdb` gives the same answer to the same question every time, shows how it got there, and declines questions the data can't answer. A confident wrong number is the failure we design against.

## Three layers, one source of truth

| Layer | Where | Who reads it | What it holds |
|---|---|---|---|
| Routing and rules | `AGENTS.md` (+ `CLAUDE.md` pointer) | An agent pointed at the repo | Which table answers which question, non-negotiable rules (as-of date, current status, employer roll-up), answer format, when to refuse or ask |
| Column and table semantics | `models/marts/_marts__models.yml`, persisted into DuckDB comments (`persist_docs`) | Anything that can query the database, including tools that never see the repo | Grain, meaning, units and caveats of every mart table and column |
| Metric definitions and canonical queries | `marts.llm_guide`, a dbt model | Same as above | One row per metric, rule, table, unanswerable topic and data-quality caveat, with example SQL for the common questions |

Business rules stay in the models (brief, Part 1). These layers describe the models; they don't add logic. The single exception is provisional: **revenue at risk** (2b) has no mart column yet, so `llm_guide` defines it until Part 2 models it.

## Why this shape
- **Plain tables and comments, not a semantic-layer server.** The reviewer's LLM gets a generic instruction and file access. Anything it can find by `SELECT` or `cat` works; anything that needs a running service doesn't. dbt's MetricFlow semantic layer would add infrastructure the brief tells us to avoid.
- **Repeat the critical rules in every layer.** An agent that reads only the database still gets the as-of date and the employer roll-up from the table comments. One that reads only AGENTS.md gets them there. A script (`evals/scripts/check_consistency.py`) keeps the shared terms in sync.
- **Name what's missing.** The commonest confident-wrong answer is a plausible number for a question the data can't support: savings, outcomes, retention. `llm_guide` lists those topics explicitly, so the model's refusal comes from the data rather than its own judgment.
- **Canonical SQL for the questions Finance asks every quarter.** Writing SQL fresh each time is where answers drift. A tested query for each Part 2 question pins the answer.

## Checks
- `evals/scripts/check_mart_docs.py`: every mart table and column has a persisted comment.
- `evals/scripts/check_guide_sql.py`: every `example_sql` in `llm_guide` runs.
- `evals/scripts/check_consistency.py`: AGENTS.md, the marts YAML and `llm_guide` agree on key terms (as-of date, table names, revenue formula).
- The eval set in `evals/` (see `evals/README.md`) measures the result end to end.
