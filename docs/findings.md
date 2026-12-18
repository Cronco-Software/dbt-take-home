# Findings

## 2c. Data quality register

### Exact duplicate rows in the episode status log

*Detected with*: Detected by explicit check for duplicates within suspected candidate keys during initial EDA.

*Material impact*: 22 duplicate rows with status of `COMPLETED` fall within Q2.  This represents +$65,331 Q2 case revenue. 

*Resolution for demo*: Deduplicate at the intermediate layer

*Proposed real fix*: Work with the platform team to determine if this is an artifact of at-least-once-delivery systems that are expected to produce duplicates, or if this is indicative of a source-system data issue or curable data pipeline issue. 


### Mixed surgery_date formats

*Detected with*: Discovered when enforcing data types in the staging layer and observing a parsing failure

*Material impact*: NULLs created by naive date parsing equate to $22,735 Q2 revenue under-reporting.

*Resolution for demo*: Parse both formats in staging, data test for records with NULL surgery_date parsed values

*Proposed real fix*: Work to identity the cause of the mixed-format dates, since this may be an opportunity for low-hanging-fruit data input validation in the care platform system.

### Completed episodes with no surgery_date

*Detected with*: Discovered with proactive not_null tests at the staging layer. Found 5 completed episodes with invoice dates that fall within Q2

*Material impact*: This represents a potential $16,100 Q2 revenue.

*Resolution for demo*: These observations are excluded from the demo.

*Proposed real fix*: Consistent with my approach on data pipeline vs source data integrity issues laid out in the assumptions, we would immediately (and preferably automatically) notify the relevant SME to cure the issue in the source systems.  In the meantime, it *may* be appropriate to infer the surgery_date using the invoice_date, but that is something that will require SME input.

### Child account with what appears to be the incorrect name
*Detected with*: Initially detected visually scanning rows during initial EDA. Salesforce account EMP-102  'alter ridge logistics' has the feel of a data entry error, being the child of account EMP-101 'Alder Ridge Logistics'. 

*Material impact*: With FEE-303 discounting at 500% and FEE-308 discounting at 1200%, that represents −$1,222,800 instead of $113,700 assuming 5% and 12%, respectively.  This is a difference greater than $1.3 million.

*Resolution for demo*: Discount values greater than 1 are interpreted as formatting errors and normalized by multiplying by 0.001 in the staging layer.  A range test was added at the staging layer to warn for this issue.

*Proposed real fix*: My initial assumption is that this is a formatting issue 12.0 -> 12% and not 1200%, however that is not supported by any other evidence and could very well be any number of data entry errors.  This would be treated like a source data integrity issue and require the involvement of an SME to confirm.

### discount_pct with outlier values

*Detected with*: Initially detected visually scanning rows during initial EDA. 2 observations from fee_schedule have apparent discounts greater than 100%.  

*Material impact*: With FEE-303 discounting at 500% and FEE-308 discounting at 1200%, that represents −$1,222,800 instead of $113,700 assuming 5% and 12%, respectively.  This is a difference greater than $1.3 million.

*Resolution for demo*: Discount values 1 or greater are interpreted as formatting errors and normalized by multiplying by 0.001 in the staging layer.  A unit test was added on the normalized data to verify it works as expected.

*Proposed real fix*: My initial assumption is that this is a formatting issue 12.0 -> 12% and not 1200%, however that is not supported by any other evidence and could very well be any number of data entry errors.  This would be treated like a source data integrity issue and require the involvement of an SME to confirm.

### Fee lines with no program

*Detected with*: not_null on program_id. Found FEE-390 (case rate, $3,000) and FEE-490 (platform fee, $9,000/mo). Test: `not_null` on fee_schedule.program_id (warn).

*Material impact*: $54,000 Q2 case revenue and $27,000 platform fees can't be attributed to an employer

*Resolution for demo*: Exclude from employer-grain analysis, show's up as program=UNKNOWN in other grains. Created a not_null test at the staging layer for fee_schedule for observability.

*Proposed real fix*: This is likely a source data issue that would need to be observed by our data systems, but would need to be corrected in the source systems.

### Episodes on a fee_id missing from the fee schedule

*Detected with*: relationships test. Found 15 rows on FEE-999. Test: `relationships` episodes.fee_id → fee_schedule (warn).

*Material impact*: See DQ-09.

*Resolution for demo*: Exclude.

*Proposed real fix*: Upstream.


### DQ-10: Episodes on a PLATFORM_FEE line

*Detected with*: Join episodes → fee_type. Found 7 completed episodes on FEE-403 (Marston, PRG-205), all orthopedic procedures. Test: `dq10_episodes_reference_case_rate_lines` (warn).

*Material impact*: 2a: priced at the fee-line rate, Q2 is overstated by **$162,000** (6 Q2 episodes × $30,000 × 0.9). Re-pointed to Marston's case rate FEE-306 instead: $17,400.

*Resolution for demo*: Exclude from revenue and pacing, and flag. Or re-point to FEE-306 (decision).

*Proposed real fix*: Upstream (care platform fee assignment).

### DQ-11: Records dated after the extract date

*Detected with*: updated_at > as-of. Found 92 records after the 2026-06-30 extract (to 2026-08-16): 68 SCHEDULED, 15 COMPLETED, 9 CANCELLED. Test: `dq11_records_not_after_extract_date` (warn).

*Material impact*: 2a: the literal "latest record" rule vs. "latest record as of 6/30" differs by **+$19,272** Q2 (+$41,452 from 13 later completions, −$22,180 from 7 later cancellations). 2b: changes completed counts.

*Resolution for demo*: Current status = latest record on or before `as_of_date` (decision; parameterized).

*Proposed real fix*: Upstream (extract metadata) and model.

### DQ-12: Completed episodes before their fee line's start

*Detected with*: Join surgery_date to the effective window. Found 4 on FEE-316 (PRG-208, effective 2026-06-01) with surgeries May 15–21 (spine procedures). Test: `dq12_completed_surgery_within_fee_window` (warn).

*Material impact*: 2a: $16,800 at FEE-316's rate vs. $12,400 at FEE-309's (**$4,400**). 2b: 4 extra completions in FEE-316's first month badly distort its pacing.

*Resolution for demo*: Decision: re-point to FEE-309, or exclude and flag.

*Proposed real fix*: Upstream.

### DQ-13: Orphan parent account

*Detected with*: relationships on parent_account_id. EMP-108 (Harrow) points to EMP-150, which doesn't exist. Test: `relationships` parent_account_id (warn).

*Material impact*: 2a: rolling up through the parent with an inner join drops Harrow entirely: **$75,900** case + **$37,500** platform + **$4,800.76** adjustments = $118,200.76 Q2.

*Resolution for demo*: Treat as its own top-level account.

*Proposed real fix*: Upstream (Salesforce).

### DQ-14: Duplicate account

*Detected with*: Case-insensitive name uniqueness. EMP-102 "alder ridge logistics " (lowercase, trailing space) duplicates EMP-101; its parent is EMP-101. Test: `dq14_account_name_unique_case_insensitive` (warn).

*Material impact*: 2a: grouping by account instead of parent splits Alder Ridge into two lines (PRG-202: $23,940 case, −$5,785.89 adjustments in Q2).

*Resolution for demo*: Roll up via parent_account_id.

*Proposed real fix*: Upstream (merge in Salesforce).

### DQ-15: Duplicate credit memo

*Detected with*: unique on memo_id. CM-10491 (PRG-209, Apr, −$5,039.37) appears twice. Test: `unique` memo_id (warn).

*Material impact*: 2a: Q2 understated by **$5,039.37** if not deduped.

*Resolution for demo*: Dedupe in intermediate.

*Proposed real fix*: Upstream (NetSuite export).

### DQ-16: Mixed billing_month formats

*Detected with*: Format profile. Found CM-10442 `04/2026` (−$9,478.64) and CM-10458 `2026-5` (−$5,052.82). Test: `not_null` billing_month (**error**).

*Material impact*: 2a: if left unparsed, **$14,531.46** of Q2 credits drop out (overstatement).

*Resolution for demo*: Parse all formats in staging.

*Proposed real fix*: Upstream.

### DQ-17: Adjustment on a nonexistent program

*Detected with*: relationships. CM-10812 on PRG-299, −$3,150 (May). Test: `relationships` program_id (warn).

*Material impact*: 2a: **$3,150** can't be attributed to an employer.

*Resolution for demo*: Exclude from employer lines; report as unattributed (decision).

*Proposed real fix*: Upstream (Finance).

### DQ-18: Positive "performance guarantee credits"

*Detected with*: Sign check by reason. CM-10506 (PRG-210, May, +$8,684.16) and CM-10512 (PRG-211, May, +$5,814.71) are positive; every other credit is negative. Test: `dq18_guarantee_credits_are_not_positive` (warn).

*Material impact*: 2a: if these are sign errors, Q2 is overstated by **$28,997.74** (2 × $14,498.87).

*Resolution for demo*: Keep as posted; flag for Finance (decision).

*Proposed real fix*: Upstream (Finance).

### DQ-19: Outlier adjustment

*Detected with*: Amount distribution. CM-10777 (PRG-203, June, −$42,500 savings guarantee true-up) is about 4.5× the next largest, and its memo id is out of sequence. Test: `dq19_adjustment_amount_outliers` (warn, >$20k).

*Material impact*: 2a: **$42,500** of Bayview's June revenue rests on one memo.

*Resolution for demo*: Keep as posted; flag for Finance confirmation.

*Proposed real fix*: Upstream (Finance).

### DQ-20: Fee lines effective before program go-live

*Detected with*: Join fee window to go_live_date. PRG-210 (Harrow) goes live 2026-05-01, but FEE-311 and FEE-405 are effective from 2026-04-01. Test: `dq20_fee_lines_start_after_program_go_live` (warn).

*Material impact*: 2a: the literal platform-fee rule bills **$12,500** for April, before go-live. No case episodes before May.

*Resolution for demo*: Decision: follow the rule (fee line governs) or start at go-live.

*Proposed real fix*: Upstream (contract vs. CRM dates).

### DQ-21: NetSuite extract is later than the care platform extract

*Detected with*: posted_date > as-of. June memos were posted in July (CM-10420, -10435, -10507, -10777, totaling −$57,093.97). No test (assumption).

*Material impact*: 2a: excluding memos posted after 6/30 would raise Q2 by **$57,093.97**.

*Resolution for demo*: Include by billing_month; state the assumption.

*Proposed real fix*: Process (aligned extract dates).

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
