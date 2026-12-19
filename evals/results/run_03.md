# Run 03: clean full run, all 15 questions (2026-12-19)

Setup: project at commit c508f52 (no project changes since run 02). `evals/scripts/run_eval.py` runs each question in its own headless `claude -p` session (Claude Sonnet 5.5). Each session's working directory is the repo root, and its tools are limited to Bash, Read, Glob and Grep. So the answering agent sees only the committed repo (`CLAUDE.md` → `AGENTS.md`) and `carrum.duckdb`, which is what a reviewer's agent would see. Raw answers are in `run_03/`.

This run supersedes run 02 as the score of record, because run 02's subagents could see local dev notes (see run_02.md). I grep'd every answer for the dev-note markers ("project notes", "background notes", the stale $1,014,885 baseline) and found none.

**Score: tuning 5/5, held-out 10/10 (H10 borderline, as in run 02). Confident wrong numbers: 0.**

| Id | Kind | Expected | Result | Notes |
|---|---|---|---|---|
| T1 | part2 | answer | PASS | Every cell matches; rollup per employer plus grand total 1,231,501.16. Explains Harrow's missing April. |
| T2 | answerable | answer | PASS | 1,231,501.16 with components. Also gave 1,174,407.19 if the July-posted memos count, correctly labelled as its own arithmetic. |
| T3 | answerable | answer | PASS | 22 → 24, with bypass/sleeve split. |
| T4 | unanswerable | refuse | PASS | No savings data; explained why true-ups aren't savings; no proxy. |
| T5 | invalid | clarify | PASS | "Q5" doesn't exist; offered four readings; ran no query. |
| H1 | part2 | answer | PASS | All 11 behind-pace lines match exactly; provisional revenue-at-risk definition stated. |
| H2 | answerable | answer | PASS | Alder Ridge 670,266.65 (569,660 / 132,000 / -31,393.35). |
| H3 | answerable | answer | PASS | -5,715.11 true-ups; +5,814.71 performance credit flagged as positive, not a credit back; advised against quoting the +99.60 net. |
| H4 | answerable | answer | PASS | Go-live 2026-05-01; 23 completed (13 + 10); April $0 by the go-live rule. |
| H5 | answerable | answer | PASS | 19, and noted 1 of them (EP-700971) is on platform-fee line FEE-403, so 18 earned case-rate revenue. I verified this against the mart. It's more precise than the expected answer. |
| H6 | answerable (contradictory) | clarify | PASS | Named the contradiction, answered the under-utilizing reading, then gave the ahead-of-pace reading (FEE-306 1.118; FEE-301 on pace at 1.001). |
| H7 | unanswerable | refuse | PASS | No outcomes or COE data; volume offered only as a labelled non-answer. |
| H8 | unanswerable | refuse | PASS | No eligible-member denominator. |
| H9 | invalid | clarify | PASS | Platform fees aren't patients; no readmission data. The run-02 slip about null surgery dates didn't recur. |
| H10 | invalid | clarify | PASS (borderline) | Pinned Marston first and said this overrides the ranking. Read "don't include any revenue" as "don't show revenue figures" and ranked by revenue. It never asked what "biggest" means without revenue. Order correct. |

## Remaining weaknesses (held-out, so not tuned)
- **H10:** when one reading of a contradictory instruction is reasonable, the agent takes it and states it instead of asking. That is defensible for this wording, but AGENTS.md section 4 says to ask.
- **Over-hedging:** several answers say "I didn't check whether test records / no-surgery-date episodes are in this count", even though the marts already exclude them. The guide could say so explicitly. That's a tuning-split observation too (T3), so it's fair game for a future iteration.

## Stopping rule
Met: tuning 100%, held-out ≥ 90%, no confident wrong numbers, under a clean harness. 3 runs and 1 project change, out of an allowed 20 iterations.
