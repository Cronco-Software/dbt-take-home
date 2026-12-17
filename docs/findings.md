# Findings

## 2c. Data quality register

> **DRAFT: agent-generated notes from staging EDA (2026-12-16). Eric to verify and rewrite.**
>
> Dollar figures are preliminary. They come from an ad-hoc script over the staging models, not from the marts. Assumed handling for the baseline: dedupe exact rows, current status = latest record on or before `as_of_date`, discounts > 1 treated as percents, test records and unattributed fee lines excluded, reporting month = surgery month. On that basis, Q2 case-rate revenue is **$1,014,885 across 327 completed episodes**, before platform fees and adjustments. Recompute every figure against the marts before submitting.
>
> "Test" names the dbt test that now catches the issue. Staging tests are `warn`, because staging is 1:1 with the source and the issue is known and handled downstream. The handling column is *proposed* for the intermediate layer.

| # | Issue | Detection | Impact on 2a / 2b | Handling (proposed) | Test | Real fix belongs |
|---|---|---|---|---|---|---|
| DQ-01 | **22 exact duplicate rows** in the episode status log. All are COMPLETED rows. | `select distinct` vs. raw count; uniqueness on (episode_id, record_updated_at, status) | 2a: counting rows instead of episodes adds 22 completions, **+$65,331** Q2 case revenue. 2b: inflates completed counts on 10 fee lines. | Dedupe in intermediate | `dq01_episode_event_rows_unique` (warn) | Upstream (platform extract) |
| DQ-02 | **14 episodes reversed COMPLETED → CANCELLED** (Apr 2, May 6, Jun 6). | Status transition profile (lag over updated_at) | 2a: "ever completed" logic would overstate Q2 by **$43,436**. The latest-status rule handles it. | Business rule: current status = latest record | None yet (behavioral, not bad data) | Model (it's the rule) |
| DQ-03 | **invoice_month ≠ surgery month** on 20 completed episodes. Billing lags surgery at month end. | Compare `strftime(surgery_date)` with invoice_month | 2a: using invoice_month moves 5 March surgeries into April, **+$12,972** Q2 (overstatement). | Reporting month = surgery month (rule) | None yet | Model (by rule) |
| DQ-04 | **Mixed surgery_date formats:** 9 rows in MM/DD/YYYY, the rest ISO. | Format profile (digits → 9) | 2a: if left unparsed, 7 Q2 completions (**$22,735**) drop out. | Parse both formats in staging | `dq04_surgery_date_parses` (**error**) | Upstream (platform export) |
| DQ-05 | **5 completed episodes with no surgery_date** (FEE-302, -306 ×2, -309 ×2). All have invoice_month in Q2. | not_null profile | 2a: **$16,100** Q2 would drop without a fallback. 2b: 5 completions. | Fall back to invoice_month for the reporting month and flag the row (decision) | `not_null` on surgery_date (warn) | Upstream |
| DQ-06 | **discount_pct mixed scale:** most are fractions (0.05–0.2), but FEE-303 = **5.0** and FEE-308 = **12.0**. Blank = no discount. | Range check; distribution of values | 2a: taken literally, FEE-303/308 Q2 revenue is **−$1,222,800** instead of **$113,700**, a $1.34M swing. | Values > 1 are percents (÷100); null → 0 | `dq06_discount_pct_raw_is_a_fraction` (warn); add an intermediate error test on the normalized value | Upstream (contracting tool validation) |
| DQ-07 | **Fee lines with no program:** FEE-390 (case rate, $3,000) and FEE-490 (platform fee, $9,000/mo). | not_null on program_id | 2a: **$54,000** Q2 case revenue (18 completions) plus **$27,000** platform fees can't be attributed to an employer. | Exclude from employer lines; report as an unattributed reconciliation line (decision) | `not_null` on fee_schedule.program_id (warn) | Upstream (contracting) |
| DQ-08 | **Episodes on fee_id FEE-999,** which isn't in the fee schedule (15 rows). | relationships test | See DQ-09. | Exclude | `relationships` episodes.fee_id → fee_schedule (warn) | Upstream |
| DQ-09 | **15 test records:** member_id `TEST-*`, provider `PRV-TEST`, all COMPLETED on FEE-999 (Apr 6, May 6, Jun 3). | Member/provider pattern profile | 2a: $0 (no rate), but 15 completions if volume is counted. | Flag in staging (`is_test_record`); exclude in intermediate | `dq09_no_test_records` (warn) | Upstream (filter test data) |
| DQ-10 | **Episodes on a PLATFORM_FEE line:** 7 completed episodes on FEE-403 (Marston, PRG-205), all orthopedic procedures. | Join episodes → fee_type | 2a: priced at the fee-line rate, Q2 is overstated by **$162,000** (6 Q2 episodes × $30,000 × 0.9). Re-pointed to Marston's case rate FEE-306 instead: $17,400. | Exclude from revenue and pacing, and flag. Or re-point to FEE-306 (decision) | `dq10_episodes_reference_case_rate_lines` (warn) | Upstream (care platform fee assignment) |
| DQ-11 | **92 records dated after the 2026-06-30 extract** (to 2026-08-16): 68 SCHEDULED, 15 COMPLETED, 9 CANCELLED. | updated_at > as-of | 2a: the literal "latest record" rule vs. "latest record as of 6/30" differs by **+$19,272** Q2 (+$41,452 from 13 later completions, −$22,180 from 7 later cancellations). 2b: changes completed counts. | Current status = latest record on or before `as_of_date` (decision; parameterized) | `dq11_records_not_after_extract_date` (warn) | Upstream (extract metadata) and model |
| DQ-12 | **4 completed episodes before their fee line's start:** FEE-316 (PRG-208, effective 2026-06-01) has surgeries May 15–21 (spine procedures). | Join surgery_date to the effective window | 2a: $16,800 at FEE-316's rate vs. $12,400 at FEE-309's (**$4,400**). 2b: 4 extra completions in FEE-316's first month badly distort its pacing. | Decision: re-point to FEE-309, or exclude and flag | `dq12_completed_surgery_within_fee_window` (warn) | Upstream |
| DQ-13 | **Orphan parent account:** EMP-108 (Harrow) points to EMP-150, which doesn't exist. | relationships on parent_account_id | 2a: rolling up through the parent with an inner join drops Harrow entirely: **$75,900** case + **$37,500** platform + **$4,800.76** adjustments = $118,200.76 Q2. | Treat as its own top-level account | `relationships` parent_account_id (warn) | Upstream (Salesforce) |
| DQ-14 | **Duplicate account:** EMP-102 "alder ridge logistics " (lowercase, trailing space) duplicates EMP-101. Its parent is EMP-101. | Case-insensitive name uniqueness | 2a: grouping by account instead of parent splits Alder Ridge into two lines (PRG-202: $23,940 case, −$5,785.89 adjustments in Q2). | Roll up via parent_account_id | `dq14_account_name_unique_case_insensitive` (warn) | Upstream (merge in Salesforce) |
| DQ-15 | **Duplicate credit memo:** CM-10491 (PRG-209, Apr, −$5,039.37) appears twice. | unique on memo_id | 2a: Q2 understated by **$5,039.37** if not deduped. | Dedupe in intermediate | `unique` memo_id (warn) | Upstream (NetSuite export) |
| DQ-16 | **Mixed billing_month formats:** CM-10442 `04/2026` (−$9,478.64), CM-10458 `2026-5` (−$5,052.82). | Format profile | 2a: if left unparsed, **$14,531.46** of Q2 credits drop out (overstatement). | Parse all formats in staging | `not_null` billing_month (**error**) | Upstream |
| DQ-17 | **Adjustment on a nonexistent program:** CM-10812 PRG-299, −$3,150 (May). | relationships | 2a: **$3,150** can't be attributed to an employer. | Exclude from employer lines; report as unattributed (decision) | `relationships` program_id (warn) | Upstream (Finance) |
| DQ-18 | **Positive "performance guarantee credits":** CM-10506 (PRG-210, May, +$8,684.16) and CM-10512 (PRG-211, May, +$5,814.71). Every other credit is negative. | Sign check by reason | 2a: if these are sign errors, Q2 is overstated by **$28,997.74** (2 × $14,498.87). | Keep as posted; flag for Finance (decision) | `dq18_guarantee_credits_are_not_positive` (warn) | Upstream (Finance) |
| DQ-19 | **Outlier adjustment:** CM-10777 (PRG-203, June, −$42,500 savings guarantee true-up), about 4.5× the next largest. Its memo id is also out of sequence. | Amount distribution | 2a: **$42,500** of Bayview's June revenue rests on one memo. | Keep as posted; flag for Finance confirmation | `dq19_adjustment_amount_outliers` (warn, >$20k) | Upstream (Finance) |
| DQ-20 | **Fee lines before program go-live:** PRG-210 (Harrow) goes live 2026-05-01, but FEE-311 and FEE-405 are effective from 2026-04-01. | Join fee window to go_live_date | 2a: the literal platform-fee rule bills **$12,500** for April, before go-live. No case episodes before May. | Decision: follow the rule (fee line governs) or start at go-live | `dq20_fee_lines_start_after_program_go_live` (warn) | Upstream (contract vs. CRM dates) |
| DQ-21 | **NetSuite extract is later than the care platform extract:** June memos were posted in July (CM-10420, -10435, -10507, -10777, totaling −$57,093.97). | posted_date > as-of | 2a: excluding memos posted after 6/30 would raise Q2 by **$57,093.97**. | Include by billing_month; state the assumption | None (assumption) | Process (aligned extract dates) |

## Part 3. LLM-ready pipeline

### What I changed and why

### How I checked that it works

### What I would need before Finance relied on an LLM for a number

## 4a. Analytics engineering strategy

### First three things, in order

### One canonical metric

### Keeping the revenue number from changing silently

### What I would not build in Q1

## 4b. AI usage log

<!-- Summarize docs/ai_usage_log.md -->

## 4c. One catch

## What I would do with more time
