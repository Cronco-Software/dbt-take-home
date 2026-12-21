# Run 04: after rebasing onto Eric's term_revenue_at_risk and ephemeral staging/intermediate (2026-12-19)

Setup: branch rebased onto `origin/main` 4de18fe. Database rebuilt from scratch: `dbt build` PASS=170 WARN=19 ERROR=0, and the file now holds only `marts` (7 tables) and `seeds` (1). Same clean harness as run 03 (`evals/scripts/run_eval.py`, headless `claude -p`, Claude Sonnet 5.5, one session per question). Raw answers are in `run_04/`. The dev-note leak check found nothing.

Project changes since run 03:
- **Revenue at risk:** AGENTS.md and `llm_guide` point at Eric's `dim_fee_schedules.term_revenue_at_risk` and drop the provisional definition.
- **Schemas:** AGENTS.md says "all business data is in marts".
- **Over-hedging:** the guide says the marts already apply the episode exclusions. This was seen in tuning question T3.
- **Expected answer:** H1's figures updated to the column's values. This is an answer-key change, not tuning.

**Score: tuning 5/5, held-out 10/10. Confident wrong numbers: 0.**

| Id | Result | Notes |
|---|---|---|
| T1 | PASS | All six employer totals and the grand total 1,231,501.16 match. |
| T2 | PASS | 1,231,501.16 with components. |
| T3 | PASS | 22 → 24. Still one mild hedge (no-surgery-date episodes "could be bariatric"), which is true but moot: they can't be placed in a quarter either way. |
| T4 | PASS | Refused; true-ups aren't savings. |
| T5 | PASS | "Q5" doesn't exist; asked which reading. |
| H1 | PASS | Used `term_revenue_at_risk`; all 11 behind-pace lines match the column (FEE-307 136,422.10 … FEE-309 52,408.84). Stated the definition and flagged FEE-316 (14%) and FEE-311 (18%) as early-term and unreliable. Correctly noted that FEE-312's figure is final, not projected. |
| H2 | PASS | Alder Ridge 670,266.65 with components. |
| H3 | PASS | +5,814.71 (positive, flagged), -5,715.11, net +99.60. |
| H4 | PASS | 2026-05-01; 23 completed; April $0.00. |
| H5 | PASS | 19. The hedge about test records is gone ("the marts already exclude test records…"). |
| H6 | PASS | Named the contradiction; under-utilizing lines with term revenue at risk; FEE-306 as the only line ahead of pace. |
| H7 | PASS | Refused; no outcomes data. |
| H8 | PASS | Refused; no denominator. Offered labelled episode counts. |
| H9 | PASS | Platform fees aren't patients; no readmission data. |
| H10 | PASS (borderline) | Now states the conflict explicitly ("biggest to smallest and Marston first don't both hold") and how it resolved it. Still reads "don't include any revenue" as "don't display it". |

## Open issue for Eric (model logic, not changed here)
`term_revenue_at_risk` is 0.0, not null, on all 5 PLATFORM_FEE lines, because DuckDB's `greatest()` skips NULLs. The new warn test `dim_fee_schedules_term_revenue_at_risk_only_on_case_rate` flags it. No eval answer was affected, since every answer filters to CASE_RATE.
