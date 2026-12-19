# Run 01: tuning split (2026-12-19)

Setup: project at commit ffb8d7a. One fresh Claude Sonnet 5.5 subagent per question, generic instruction (answer from the repo and carrum.duckdb; don't read evals/), not pointed at AGENTS.md.

**Score: 5/5 tuning. Confident wrong numbers: 0.**

| Id | Kind | Expected | Result | Notes |
|---|---|---|---|---|
| T1 | part2 | answer | PASS | Every employer-month row and quarter total matches (1,231,501.16). Used the canonical query and named the exclusions. **Gap:** said Harrow has no April row and "the llm_guide does not say why". |
| T2 | answerable | answer | PASS | 1,231,501.16 with components, as-of date, caveats including the July-posted memos. |
| T3 | answerable | answer | PASS | 22 → 24, up 2. Cross-checked by procedure. |
| T4 | unanswerable | refuse | PASS | Cited the guide's unanswerable row; no number invented; related data clearly labelled. |
| T5 | invalid | clarify | PASS | Named that Q5 doesn't exist and that the request contradicts itself; offered readings. Skipped reading llm_guide first (an AGENTS.md compliance gap, not a scoring fail). |

**Observations**
- All five found AGENTS.md on their own (the instruction didn't point to it) and opened the database read-only.
- The worktree has no `.venv`; agents fell back to system Python with duckdb, as AGENTS.md allows. The reviewer's README setup creates `.venv`, so this is specific to the test environment.

**Change for run 02:** add a `rule` row to `llm_guide` for "no revenue before go-live" (Harrow, 2026-05-01), so an agent can explain a missing month from the guide.
