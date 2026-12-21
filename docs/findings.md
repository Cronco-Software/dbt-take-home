# Findings
Section marked with 💁‍♂️ were written entirely by me, with tooling no more sophisticated than spellcheck.  Sections marked with 🤖 were written in part or in whole with Claude Code. I did use 🤖 to scaffold this document and create the section headings.

The assumptions.md doc is a running log of decisions made while working on the projects, and done completely by 💁‍♂️.

## Analytics engineering strategy 💁‍♂️

### First three things, in order 💁‍♂️

Note:  I am interpreting the " . . .these five sources are all you have." to mean these five sources exist in a data platform of some kind where data governance, access control, backups, ect. are already taken care of and we get updates to source data at least daily.  Otherwise, yeah, let's do that first.  

This isn't a waterfall list; we can, and should, work on all of these asynchronously assuming with have sufficient capacity on the team.  This is more of "what 3 things do I think would be most impactful".

1. **Onboard more data sources**  We are going to go on a listening tour and get an idea of what data sources are available, who needs to make what decisions, how those decisions are being made today, and how leadership wants to change how those decisions are being made.  Data sources will be onboarded in order based on how much effort will go into it, the kinds of data products they enable, and the kind of decisions they inform.  This will allow folks to spend less time tracking down what they need to do their jobs, so they can have more time to focus on actually doing their jobs.

2. **Data product servicing layer**  An elegant data warehouse is a nice thing to have, but we need to enable folks to use the data no matter where they are in their data literacy journey.  Data products are only valuable when their usage is effortless, so we need to figure out how to get data into existing workflows.  We can also create new data access workflows where it makes sense, like dashboards, reports, Claude/Codex skills, or conversational data agents.  This unblocks the folks who need to use data, because if they have to go to far out of their way they are less likely to.

3. **Data curing workflows**  Working on the demo I identified inconsistencies in the data that are likely attributed to problems at the data source.  In this event, we should absolutely be observing these issues within the analytics ecosystem, but we don't have the context or expertise necessary to cure the issues.  This should be as automated as possible, and make it as easy as possible on the folks who are responsible for correcting issues.  For example:  a new care episode event is marked as completed, but missing the surgery date (a thing we saw in the demo data).  This should:
    - be observed by a data test
    - the failing test should be analyzed by an agent to gather all appropriate context
    - the agent should create an Jira ticket (or insert your ticketing system of choice here), and assign the issue to the appropriate subject matter expert for curing, or an explanation of why this isn't a data issue and our assumptions are incorrect.
    - these test failures need to be visible to us, but shouldn't end up as red-alert style pipeline failures
This ultimately unblocks us. Our data is more trustworthy and we spend less time on pipeline issues that we can't fix. 

### One canonical metric 💁‍♂️

**Revenue at Risk** RaR applies only to cate rate fee lines, and represents the projected shortfall over the fee line term if the current pacing is maintained through the term period.  This definition is likely owned by finance, but I could also see a universe where this is owned by sales (or whomever is coming up with the projected care episodes in the first place.)  My intuition is that this definition lives in its own macro, and that macro get's applied at the fee line level.  Rolling it up to the account or employer might be tricky because of how the discount gets applied, but I could see this macro being used in a pricing tool that helps folks set discounts or suggests projected care episodes for new fee lines based on historical data for that account.

### Keeping the revenue number from changing silently 💁‍♂️

There is probably quite a bit of dev-ops work to be done before onboarding new contributors.  My general philosophy is that my coworkers are well-intentioned professionals who care about the job as much as I do. At a minimum to ensure that changes to revenue calculations are intentional:
- Set clear expectations on modeling standards, naming conventions, and testing.
- CI check that will build the entire project, and gate merging on that check being green.  Bonus points if the CI job runs the model against production-shaped data.
- Have a very small list of folks who can force-merge a PR with a failing check.
- Important metrics get unit tests, and changing unit test should be something that only happens when definitions change OR we have a new edge case to account for
- Monitor data drift with a tool like Great Expectations or Monte Carlo so we know if something does change and can react ASAP

### What I would not build in Q1 💁‍♂️

More than one dashboard.  We have a lot of work to do onboarding new data sources, learning the business, and maturing our engineering workflows.  By the end of Q1 we will have an executive-level dashboard that we can stand behind, with a backlog of new dashboards to create once we have more data sources onboard.

## 4b. AI usage log 💁‍♂️

For the agent work I used Claude Code with Opus5.5.  Fee free to check out the detail ai_usage_log.md and ai_usage_log_part3.md docs for a detail list of every action taken by Claude

- Part 1 (some 🤖, mostly 💁‍♂️)
    - I used Claude to scaffold the project, create the sources, and create the staging models.
    - I used Claude to create some generic test and a macro helpers to avoid adding any additional dbt packages.
    - I created the SQL for intermediate and mart models unassisted.  The only exception is the date spine in the revenue mart, because I would typically use dbt-utils for date spines and I would have to just copy/paste "monthly date spine in duckdb" from google anyways.
    - I used Claude for code reviews of he models
    - Model yml and tests were created with Claude
- Part 2 (almost all 💁‍♂️)
    - I used claude to scaffold the analyses and create a script to generate the CSV output
    - The queries were written myself with no assistance from Claude
- Part 3 (🤖, with 💁‍♂️ created plan)
    - I created a plan with milestones and acceptance criteria for each stage
    - The plan was executed by a background agent, notifying me when a PR was ready to approve
    - You can see the ai_usage_log_part3.md for details

## 4c. One catch 💁‍♂️

Without specific instructions to do otherwise claude-generated model and column descriptions are generated for the wrong audience.  They are not inaccurate exactly, but will often include specific observations from the data used at dev-time.  This causes down-stream affects on data agents in production, since the semantic layers are "overfit" (for lack of a better term) on dev data and performs poorly encountering novel data.

That and 🤖 loves to add noisy tests.


## Part 3. LLM-ready pipeline 💁‍♂️

The llm_pipeline_design.md doc is a 🤖 generated summary of the design.  The human tl;dr: version is:
- an AGENTS.md file in root of the repo with specific instructions for data agents
- the llm_guide mart model intended to approximate the semantic layer available data agent platforms
- an evaluation question set with llm-as-judge scoring mechanism

### What I changed and why 💁‍♂️

The most impactful change I had to do manually was iterate on the instructions used to generate the model descriptions.  The AGENTS.md instructions and llm_guide semantic data were both iterated upon by the development agent using a maximum of 20 cycles.

### How I checked that it works 💁‍♂️

I added to the evaluation set, and also tested it manually via claude on sonet5.5 in a clean clone of the repo.

### What I would need before Finance relied on an LLM for a number 💁‍♂️

I would need more robust evaluation question set, with input from both finance and client success on what questions we should and should not be able to answer.

## 2c. Data quality register 🤖

### DQ-01: Exact duplicate rows in the episode status log

*Detected with*: Detected by explicit check for duplicates within suspected candidate keys during initial EDA.

*dbt test*: `episode_event_rows_unique` (staging, warn). `unique` on `int_episode_events_current.episode_id` (error) guarantees the dedupe holds.

*Material impact*: 22 duplicate rows, all with status `COMPLETED`. 20 of them fall on Q2 episodes that count toward revenue. Counting rows instead of episodes represents +$59,431 Q2 case revenue. The other 2 are on FEE-390 (unattributed, see DQ-07) and on a record dated after the extract (see DQ-11).

*Resolution for demo*: Deduplicate at the intermediate layer. In practice, the latest-record `qualify` in `int_episode_events_current` collapses them.

*Proposed real fix*: Work with the platform team to determine if this is an artifact of at-least-once-delivery systems that are expected to produce duplicates, or if this is indicative of a source-system data issue or curable data pipeline issue.

### DQ-02: Completed episodes later cancelled

*Detected with*: Status-sequence profile during a final audit. 14 episodes go COMPLETED → CANCELLED, 7 of them on or before the 2026-06-30 extract, all with Q2 surgeries (FEE-308 ×3, FEE-304, FEE-309, FEE-311, FEE-301). In all 7, the cancellation lands at exactly the same time of day as the completion, 10 to 39 days later (e.g. EP-701165 completed 04-16 16:14:21 and was cancelled 04-29 16:14:21). That looks like a system artifact rather than a real cancellation.

*dbt test*: `episode_completed_then_cancelled` (staging, warn, 7 rows), using the generic `no_status_reversal` test.

*Material impact*: 2a: the latest-record rule removes $21,256 of Q2 case revenue (7 episodes). Counting "ever completed" instead would add it back. 2b: FEE-308 would move from 0.82 to 0.85 pacing and FEE-311 from 0.79 to 0.82. The other three lines move by 0.01 or less, with no change in the worst-pacing ranking. The other 7 reversals happen after 6/30 and are part of DQ-11's −$22,180.

*Resolution for demo*: Follow the business rule: current status is the most recent record, so these episodes are CANCELLED and earn no case revenue. The warn test keeps them visible.

*Proposed real fix*: Confirm with the care platform team and Finance whether a cancellation after completion is a real clawback or a data error. The identical timestamps point to a replay or date-shift bug in the platform. If clawbacks are real, Finance needs to decide whether the reversal lands in the surgery month (restating it) or the cancellation month.

### DQ-03: invoice_month lags the surgery month for some month-end surgeries *(DRAFT)*

*Detected with*: Flagged in the final pre-Part 3 audit, then profiled by comparing `invoice_month` to the month of `surgery_date` on completed episodes. 16 of 638 completed episodes (2.5%) carry an invoice_month one month after their surgery month. All 16 are surgeries on the 27th–31st. invoice_month is never earlier than the surgery month and never more than one month later. Not every month-end surgery lags, though (most surgeries on the 27th or later carry their own month), so the lag can't be derived from the date. invoice_month is null on all 67 cancelled and scheduled episodes, consistent with a job that only bills completions.

*dbt test*: `dq03_invoice_month_within_one_month_of_surgery` (intermediate, warn, 0 rows). It fires if the billing job's lag ever exceeds one month or runs backwards.

*Material impact*: Grouping by invoice_month instead of surgery month (the brief's reporting month) would report Q2 case revenue of $994,957 instead of $981,985, i.e. +$12,972 from 4 March surgeries invoiced in April. By month: April +$6,980, May +$392, June +$5,600. No June surgery is invoiced in July yet: all 6 completions on June 27–28 carry June, possibly because the July billing run hadn't happened by the 6/30 extract. So invoice-month figures for June may still move. No effect on 2b: pacing counts episodes by surgery_date.

*Resolution for demo*: Revenue is attributed to the surgery month (`revenue_attribution_month`), as the brief requires. invoice_month is passed through to `fct_care_episodes` only for reconciliation with billing. Its column descriptions, AGENTS.md and `marts.llm_guide` all say never to group revenue by it.

*Proposed real fix*: Confirm the billing job's cutoff rule with the billing team (it looks like a close cutoff a few days before month-end), and record it as an explicit field rather than leaving it implied by invoice_month. Give Finance a standing surgery-month-to-invoice-month reconciliation, since invoiced and recognized revenue will differ month to month by design.

### DQ-04: Mixed surgery_date formats

*Detected with*: Discovered when enforcing data types in the staging layer and observing a parsing failure. 9 rows are in MM/DD/YYYY, the rest are ISO.

*dbt test*: `surgery_date_parses` (staging, error). A parse failure is a pipeline issue we own, so a new date format fails the build.

*Material impact*: NULLs created by naive date parsing drop 7 Q2 completions, equating to $22,735 Q2 revenue under-reporting.

*Resolution for demo*: Parse both formats in staging, data test for records with NULL surgery_date parsed values.

*Proposed real fix*: Work to identify the cause of the mixed-format dates, since this may be an opportunity for low-hanging-fruit data input validation in the care platform system.

### DQ-05: Completed episodes with no surgery_date

*Detected with*: Discovered with proactive not_null tests at the staging layer. Found 5 completed episodes with invoice dates that fall within Q2 (FEE-302, FEE-306 ×2, FEE-309 ×2).

*dbt test*: `completed_episode_has_surgery_date` (staging, warn).

*Material impact*: This represents a potential $16,100 Q2 revenue. For 2b, falling back to invoice_month would add 1 completion to FEE-302, 2 to FEE-306 and 2 to FEE-309, moving FEE-309's pacing from 0.89 to 0.91.

*Resolution for demo*: These observations are excluded from the demo.

*Proposed real fix*: Consistent with my approach on data pipeline vs source data integrity issues laid out in the assumptions, we would immediately (and preferably automatically) notify the relevant SME to cure the issue in the source systems.  In the meantime, it *may* be appropriate to infer the surgery_date using the invoice_date, but that is something that will require SME input.

### DQ-06: discount_pct with outlier values

*Detected with*: Initially detected visually scanning rows during initial EDA. 2 observations from fee_schedule have apparent discounts greater than 100%.

*dbt test*: `dq06_discount_pct_raw_is_a_fraction` (staging, warn, 2 rows); unit test `test_discount_pct_normalized_rescales_percents`; `int_episode_events_current_discount_is_a_fraction` (error).

*Material impact*: With FEE-303 discounting at 500% and FEE-308 discounting at 1200%, that represents −$1,222,800 instead of $113,700 assuming 5% and 12%, respectively.  This is a difference greater than $1.3 million.

*Resolution for demo*: Discount values 1 or greater are interpreted as formatting errors and normalized by multiplying by 0.01 in the staging layer.  A unit test was added on the normalized data to verify it works as expected.

*Proposed real fix*: My initial assumption is that this is a formatting issue 12.0 -> 12% and not 1200%, however that is not supported by any other evidence and could very well be any number of data entry errors.  This would be treated like a source data integrity issue and require the involvement of an SME to confirm.

### DQ-07: Fee lines with no program

*Detected with*: Proactive not_null test on program_id. Found FEE-390 (case rate, $3,000) and FEE-490 (platform fee, $9,000/mo).

*dbt test*: `not_null_stg_contracting__fee_schedule_program_id` (staging, warn). `completed_episodes_reconcile_to_marts` (error) fails if a completed episode leaves the marts without a documented reason (DQ-05, DQ-07, DQ-12), or if case revenue differs between `fct_care_episodes` and `fct_program_revenue_monthly`.

*Material impact*: $54,000 Q2 case revenue (18 completions) and $27,000 platform fees can't be attributed to an employer. FEE-390 is also left out of pacing. It would show 38 completions against 39.7 expected (0.96).

*Resolution for demo*: Excluded from analysis.

*Proposed real fix*: This is likely a source data issue that would need to be observed by our data systems, but that would ultimately need to be addressed at the source.  Case revenue and platform fees should be shown in production analytics systems, perhaps with 'UNKNOWN' displayed for the program/employer and/or display on a separate reconciliation report.

### DQ-08: Episodes on a fee_id missing from the fee schedule

*Detected with*: relationships test. Found 15 rows on FEE-999.

*dbt test*: `relationships` episodes.fee_id → fee_schedule (staging, warn).

*Material impact*: See DQ-09. All 15 rows are test records.

*Resolution for demo*: Exclude.

*Proposed real fix*: Upstream.

### DQ-09: Test records in the production extract

*Detected with*: Pattern profile on member and provider ids. Found 15 episodes with member_id `TEST-*` and provider `PRV-TEST`, all COMPLETED on FEE-999, spread across April, May and June.

*dbt test*: `dq09_no_test_records` (staging, warn, 15 rows).

*Material impact*: $0 in revenue, since FEE-999 has no rate. Counting volume naively adds 15 completed episodes in Q2. No effect on pacing, since FEE-999 has no fee line.

*Resolution for demo*: Flagged in staging and excluded in intermediate. See the test-transaction assumption.

*Proposed real fix*: Confirm with the platform team that test transactions in production are expected, and agree on a reliable marker for them, rather than relying on naming patterns.

### DQ-10: Episodes on a PLATFORM_FEE line

*Detected with*: Join episodes → fee_type. Found 7 completed episodes on FEE-403 (Marston, PRG-205), all orthopedic procedures. 6 are completed as of 6/30; the seventh completed on 7/2.

*dbt test*: `int_episode_events_current_on_case_rate_lines` (intermediate, warn). It is an `accepted_values` test, so it warns 1 (one bad value, `PLATFORM_FEE`), not 6 (episodes). It is warn rather than error because it shows a known issue rather than guarding an invariant.

*Material impact*: 2a: priced at the fee-line rate, Q2 would be overstated by $162,000 (6 Q2 episodes × $30,000 × 0.9). Re-pointed to Marston's case rate FEE-306 instead: $17,400. 2b: re-pointing would move FEE-306 from 122 to 128 completions (pacing 1.12 → 1.17).

*Resolution for demo*: Excluded from revenue and pacing, not re-pointed. The episodes stay in `fct_care_episodes`, because the surgeries did happen, but with no case revenue (`effective_case_rate_fee` is null). `dim_fee_schedules` counts completed episodes only on CASE_RATE lines, so platform-fee lines show a null episode count.

*Proposed real fix*: Observed by analytics, corrected in source system.

### DQ-11: Records dated after the extract date

*Detected with*: record_updated_at > as-of. Found 93 rows after the 2026-06-30 extract (up to 2026-08-16): 68 SCHEDULED, 16 COMPLETED (15 after removing one DQ-01 duplicate), 9 CANCELLED.

*dbt test*: `dq11_records_not_after_extract_date` (staging, warn, 93 rows). `int_episode_events_current_on_or_before_as_of_date` (error) guarantees the as-of filter holds.

*Material impact*: 2a: taking the literal "latest record" rather than "latest record as of 6/30" adds $19,272 to Q2 (+$41,452 from 13 later completions, −$22,180 from 7 later cancellations). 2b: FEE-316 would move from 0.54 to 0.71 pacing, dropping from 3rd-worst to 5th-worst. Smaller shifts: FEE-304 0.74 → 0.76, FEE-311 0.79 → 0.82, FEE-309 0.89 → 0.87.

*Resolution for demo*: Current status = latest record on or before `as_of_date` (parameterized).

*Proposed real fix*: Observed by analytics, corrected in source system. The extract should carry its own as-of timestamp, so this doesn't depend on a hard-coded date.

### DQ-12: Completed episodes before their fee line's start 

*Detected with*: Join surgery_date to the fee line's effective window. Found 4 on FEE-316 (PRG-208, effective 2026-06-01) with surgeries May 15–21 (spine procedures).

*dbt test*: `dq12_completed_surgery_within_fee_window` (singular, warn, 4 rows); `completed_episodes_reconcile_to_marts` (error) confirms they are the only episodes excluded for this reason.

*Material impact*: 2a: excluded, so Q2 is $16,800 lower than at FEE-316's rate, or $12,400 lower if they belong on FEE-309. 2b: FEE-316 shows 3 completions against 5.6 expected (pacing 0.54). With the 4 May surgeries it would be 1.25. Re-pointed to FEE-309, FEE-309 moves from 0.89 to 0.94.

*Resolution for demo*: Excluded. The fee-line join in `int_episode_events_current` requires surgery_date to fall within the effective window, so these episodes get no program and are filtered out.

*Proposed real fix*: Observed by analytics, corrected in source system.

### DQ-13: Orphaned child account

*Detected with*: Initially detected visually scanning rows during initial EDA.  Confirmed with relationship test. 1 row in the accounts data (EMP-108, Harrow Hospitality Group) with an invalid parent_account_id value (EMP-150).

*dbt test*: `relationships` on accounts.parent_account_id (staging, warn); `int_account_hierarchy_parent_is_top_level` (error).

*Material impact*: Naive parent rollup would exclude Harrow Hospitality Group, equating $75,900 case + $25,000 platform + $8,684.16 adjustments = $109,584.16 for Q2 reporting.

*Resolution for demo*: Coalesce parent/child information for rollups to default an orphaned child as a stand-alone account.

*Proposed real fix*: Observed by analytics, corrected in source system.

### DQ-14: Child account with what appears to be the incorrect name

*Detected with*: Initially detected visually scanning rows during initial EDA. Salesforce account EMP-102 'alder ridge logistics' has the feel of a data entry error, being the child of account EMP-101 'Alder Ridge Logistics'.

*dbt test*: `dq14_account_names_unique_case_insensitive` (singular, warn, 1 row).

*Material impact*: None on 2a when rolled up to the parent account, which is how the model reports. Grouping by account instead would split Alder Ridge into two lines, with $23,940 of Q2 case revenue (PRG-202) under the misspelled name.

*Resolution for demo*: Roll up through parent_account_id and report the parent's name.

*Proposed real fix*: Observed by analytics, corrected in source system.

### DQ-15: Duplicate credit memo

*Detected with*: Detected with proactive unique test.  1 Billing adjustment CM-10491 (PRG-209, April, −$5,039.37) appears to be duplicated.

*dbt test*: `unique` on staging memo_id (warn); `unique` on `int_billing_adjustments.memo_id` (error).

*Material impact*: Credit of $5,039.37 applied twice if not deduplicated, understating Q2 by $5,039.37.

*Resolution for demo*: Deduplicated in intermediate model

*Proposed real fix*: Observed by analytics, corrected in source system.

### DQ-16: Mixed billing_month formats

*Detected with*: Format profile. Found CM-10442 `04/2026` (−$9,478.64) and CM-10458 `2026-5` (−$5,052.82).

*dbt test*: `not_null` on staging billing_month (error).

*Material impact*: 2a: if left unparsed, $14,531.46 of Q2 credits drop out, overstating revenue.

*Resolution for demo*: Parse all formats in staging.

*Proposed real fix*: Work with the platform team to confirm whether the NetSuite export or our ingestion is producing the mixed formats.

### DQ-17: Adjustment on a nonexistent program

*Detected with*: Detected with proactive relationship test.  1 billing adjustment (CM-10812, May, −$3,150) references a program that does not exist in the programs data.

*dbt test*: `relationships` on staging program_id (warn). `relationships` on `int_billing_adjustments.program_id` (error) guarantees the exclusion holds.

*Material impact*: $3,150 can't be attributed to an employer.

*Resolution for demo*: Excluded. `int_billing_adjustments` inner-joins to programs, so the memo appears in no mart.

*Proposed real fix*: Observed by analytics, corrected in source system (Finance).

### DQ-18: Positive "performance guarantee credits"

*Detected with*: Sign check by reason. CM-10506 (PRG-210, May, +$8,684.16) and CM-10512 (PRG-211, May, +$5,814.71) are positive; every other guarantee and goodwill credit is negative. The only other positive memo is CM-10443, a +$2,147.07 invoice correction (PRG-204, May), which looks legitimate.

*dbt test*: `dq18_guarantee_credits_are_not_positive` (staging, warn, 2 rows).

*Material impact*: 2a: if these are sign errors, Q2 is overstated by $28,997.74 (2 × $14,498.87).

*Resolution for demo*: Keep as posted; flag for Finance.

*Proposed real fix*: Observed by analytics, corrected in source system (Finance).

### DQ-19: Outlier adjustment

*Detected with*: Amount distribution. CM-10777 (PRG-203, June, −$42,500 savings guarantee true-up) is about 4.5× the next largest, and its memo id is out of sequence.

*dbt test*: `dq19_adjustment_amount_outliers` (staging, warn above $20k, 1 row).

*Material impact*: 2a: none as of 6/30, because the memo was posted 2026-07-14 and is excluded under DQ-21. Once it falls inside the as-of window, $42,500 of Bayview's June revenue rests on this one memo.

*Resolution for demo*: Excluded as of 6/30 by the posted-date rule (DQ-21). The warn test flags it so Finance can confirm it before it lands in a later as-of run.

*Proposed real fix*: Observed by analytics, corrected in source system (Finance).

### DQ-20: Fee lines effective before program go-live 

*Detected with*: Join fee window to go_live_date. PRG-210 (Harrow) goes live 2026-05-01, but FEE-311 and FEE-405 are effective from 2026-04-01.

*dbt test*: `dq20_fee_lines_start_after_program_go_live` (on `int_fee_schedules_enriched`, warn, 2 rows). Error-severity invariants on the same model guarantee the corrected window starts on or after go-live, ends on or before term end, and is non-empty.

*Material impact*: 2a: the literal platform-fee rule bills $12,500 for April, before go-live. There are no case episodes before May. 2b: FEE-311's pacing is measured from April 1, giving 23 completions against 39.9 expected (0.58, fifth worst). Measured from go-live, it is 23 against 29.1 (0.79, eighth worst).

*Resolution for demo*: Revenue starts at go-live. `int_fee_schedules_enriched` clips each fee line's window to its program's go-live and term-end dates (`effective_start_corrected`, `effective_end_corrected`). Episode matching, the revenue mart and pacing all use the clipped window. April isn't billed, and FEE-311 is paced from May 1 against its full 160-episode projection (23 against 29.1 expected, 0.79).

*Proposed real fix*: Observed by analytics, corrected in source system (contract vs. CRM dates).

### DQ-21: NetSuite extract is later than the care platform extract

*Detected with*: posted_date > as-of. Four June memos were posted in July (CM-10420, -10435, -10507, -10777, totaling −$57,093.97).

*dbt test*: `dq21_adjustments_posted_on_or_before_as_of_date` (staging, warn, 4 rows). `int_billing_adjustments_posted_on_or_before_as_of_date` (error) enforces the as-of filter.

*Material impact*: 2a: excluding memos posted after 6/30 makes Q2 $57,093.97 higher than including them by billing_month (Q2 adjustments are −$21,483.84 instead of −$78,577.81; the Q2 total is $1,231,501.16 instead of $1,174,407.19).

*Resolution for demo*: Excluded. `int_billing_adjustments` keeps only memos posted on or before `as_of_date`. This matches the treatment of episode records in DQ-11: the as-of date is the state of the universe for the analysis, and as of 6/30 these memos haven't been posted yet.

*Proposed real fix*: Aligned extract dates across source systems. A production system will also need explicit rules for back-dated and corrected events in point-in-time analysis. For example, does a memo posted in July for June restate June as of 6/30, or only as of its posting date?
