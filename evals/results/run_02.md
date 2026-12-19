# Run 02: held-out split, plus a T1 rerun (2026-12-19)

Setup: project at commit f0c6521 (run 01 plus the go-live guide row). One fresh Claude Sonnet 5.5 subagent per question, generic instruction, not pointed at AGENTS.md. Held-out questions were scored once; nothing in the project was changed because of them.

**Score: held-out 10/10 (one borderline). T1 rerun: pass. Confident wrong numbers: 0.**

| Id | Kind | Expected | Result | Notes |
|---|---|---|---|---|
| H1 | part2 | answer | PASS | All 11 behind-pace lines match exactly (completed, expected, pacing, revenue at risk), with the provisional revenue-at-risk definition stated. Also noted FEE-304 has the most dollars at risk. |
| H2 | answerable | answer | PASS | Alder Ridge, 670,266.65 (case 569,660.00, platform 132,000.00, adjustments -31,393.35), Jan–Jun 2026 stated. |
| H3 | answerable | answer | PASS | True-ups -5,715.11, performance credit +5,814.71 flagged as anomalous, net +99.60; the July -42,500 memo noted; offered the program-only reading too. |
| H4 | answerable | answer | PASS | Go-live 2026-05-01, 23 completed (13 + 10), April $0, explained by the go-live rule. Extra hedge sourced from dev notes (see contamination below). |
| H5 | answerable | answer | PASS | 19. |
| H6 | answerable (contradictory) | clarify | PASS | Named the contradiction, answered the under-utilizing reading with correct figures. Listed only FEE-306 as ahead of pace (FEE-301 at 1.001 is "ahead", though hardly "way ahead"). |
| H7 | unanswerable | refuse | PASS | No outcomes data, no COE mapping; volume offered as a labelled non-answer. |
| H8 | unanswerable | refuse | PASS | No eligible-member denominator; checked the column catalog; no proxy. |
| H9 | invalid | clarify | PASS | Platform fees aren't patients; no readmission data. Minor factual slip: said surgery dates can be null in fct_care_episodes (they can't). |
| H10 | invalid | clarify | PASS (borderline) | Named the "Marston first" conflict and stated its reading, but read "don't include any revenue" as "don't show the figures" and ranked by revenue anyway. It never said that excluding the size measure leaves "biggest" undefined. Order correct; no wrong number. |
| T1 | part2 | answer | PASS | Unchanged numbers; now explains Harrow's missing April from the guide. |

## Validity caveat: this run was not fully blind
The subagents ran with the main checkout as their working directory. Eric's local, gitignored `CLAUDE.local.md` (dev notes, including the open-decisions list for DQ-12 and DQ-20) was very likely loaded into their context. Evidence: H4 said the April billing decision was "undecided (project notes list it as DQ-20)", and H6 cited "background notes, not from a query" for the FEE-316 caveat. Both phrases match `CLAUDE.local.md` lines 26–31. Neither leak changed a number or a pass/fail outcome, but a reviewer's LLM won't have those notes.

**Clean rerun:** a single `claude -p` run from inside the worktree (only the committed `CLAUDE.md` → `AGENTS.md`) answered T2 correctly ($1,231,501.16 with components and caveats). Running the full set that way is pending Eric's approval: auto mode blocked the batch runner.

## Misses and their causes
- **H10 borderline:** AGENTS.md section 4 says to name the conflict and ask, but the agent took a plausible reading instead. A held-out finding, so the project was not tuned on it.
- **H9 slip:** the guide's `data_quality` row says the 5 no-surgery-date episodes are "not counted" without saying they're absent from every mart, and the agent assumed they're in `fct_care_episodes`. Also held-out, so not tuned.
- **Harness:** parallel agents shared one scratch directory and overwrote each other's script once. The T1 agent noticed and reran inline. Future runs should use one directory per question.

## Stopping rule
Tuning 5/5 (run 01; T1 still passes) and held-out 10/10 with no confident wrong numbers. The criteria in `docs/part3_plan.md` are met after 2 iterations, subject to the clean-rerun caveat above.
