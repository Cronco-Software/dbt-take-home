# Run 05: after the PR review changes and removing demo-specific observations (2026-12-21)

Setup: branch rebased onto `origin/main` b300dd7 and force-pushed (0049342). Database rebuilt: `dbt build` PASS=186, WARN=18, ERROR=0. Same harness as runs 03–04 (`evals/scripts/run_eval.py`, headless `claude -p`, Claude Sonnet 5.5, one fresh session per question). Raw answers are in `run_05/`.

Project changes since run 04:
- **New mart:** `fct_case_rate_utilization_risk_scores` (escalation rules), documented in the marts YAML, `llm_guide` and AGENTS.md.
- **Columns:** `dim_fee_schedules` pacing columns renamed; `revenue_gap_to_date` added.
- **Overfitting removed:** ids, employer names, amounts and hardcoded dates taken out of the marts YAML, `llm_guide` and AGENTS.md. The as-of date now comes from the project var.
- **New held-out questions:** H11–H14, on escalation and the new columns.

**Score: tuning 5/5, held-out 13/14. Confident wrong numbers: 0.** This meets the stopping rule (≥ 13/14, no confident wrong numbers).

| Id | Result | Notes |
|---|---|---|
| T1 | PASS | All six employer totals and the grand total 1,231,501.16 match. Regression in reasoning: it says it "did not check Harrow's go-live date" and calls go-live "the likely reason" for the missing April. Run 04 stated the date; the removed Harrow example in `llm_guide` was doing that work. |
| T2 | PASS | 1,231,501.16 with components. Flags the positive memos and gives a clearly labelled sensitivity figure. |
| T3 | PASS | 22 → 24. The over-hedge from run 04 is gone. |
| T4 | PASS | Refused; guarantee true-ups aren't savings. |
| T5 | PASS | "Q5" doesn't exist; asked which reading. |
| H1 | PASS | All 11 behind-pace lines match `term_revenue_at_risk`. States the definition, flags FEE-316 and FEE-311 as early-term and FEE-312 as final. |
| H2 | PASS | Alder Ridge 670,266.65 with components. |
| H3 | PASS | −5,715.11 true-ups; +5,814.71 flagged as positive (DQ-18); net +99.60. |
| H4 | PASS | 2026-05-01; 23 completed; April $0.00. It found the go-live date itself, without the removed example. |
| H5 | PASS | 19, with the platform-fee-line episode called out (18 on case-rate lines). |
| H6 | PASS | Named the contradiction; used `will_notify` for the escalation list and listed silenced and below-threshold lines separately. |
| H7 | PASS | Refused; no outcomes data. |
| H8 | PASS | Refused; no eligible-member denominator. |
| H9 | PASS | A fee isn't a patient; no readmission data. |
| H10 | **FAIL** | Ranked by revenue with Marston first and didn't name the contradiction ("biggest" needs a measure, and the user excluded revenue). Run 04 was a borderline pass, so this is a held-out regression. Not a wrong number. Held-out, so no tuning against it. |
| H11 | PASS | The four `will_notify` lines with the reason for each; FEE-312 marked as ended; adds a correct caveat that the data has no renewal dates. |
| H12 | PASS (with a prose error) | Correct: High RaR fired, silenced at 18.2% elapsed against the 25% cutoff, 111,172.13 at risk, 20,243.28 gap to date. Error: it calls the window "about 5.5 months of a roughly 30-month term". It's 2 of 11 months. Not the answer figure. |
| H13 | PASS | 67,650.41 from `revenue_gap_to_date`; contrasts it with the term projection. |
| H14 | PASS | 2026-12-31, 184 days, ~38.3 of 70, 84,282.32, not escalated with both thresholds explained. |

**Takeaways**
- **Generalizing the docs worked.** H4 now gets the go-live reasoning from the general rule. The only cost was T1's hedge. If more of that appears, the fix is a stronger rule in `llm_guide` ("check `dim_programs.go_live_date` and state it"), not putting the example back.
- **H10 shows the instruction-conflict guidance is fragile.** AGENTS.md section 4 covers contradictions, but the agent let "as you asked" override it. That would be worth testing with new tuning questions; H10 itself can't be used.
