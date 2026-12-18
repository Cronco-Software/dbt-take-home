# Source data ERD

Logical relationships between the five CSV extracts in `data/`, as described in the brief (`docs/brief/brief.md`, "The data"). Types are the intended types after staging. The raw files are read as all-VARCHAR. The care platform extract is dated 2026-06-30.

```mermaid
erDiagram
    salesforce_accounts ||--o{ salesforce_accounts : "parent_account_id (self = top-level)"
    salesforce_accounts ||--o{ salesforce_programs : "account_id"
    salesforce_programs |o--o{ contract_fee_schedule : "program_id"
    contract_fee_schedule |o--o{ care_platform_episodes : "fee_id"
    salesforce_programs |o--o{ netsuite_billing_adjustments : "program_id + billing_month"

    salesforce_accounts {
        varchar account_id PK
        varchar account_name
        varchar parent_account_id FK "self-ref; top-level points to itself"
        varchar industry
        varchar funding_type
    }

    salesforce_programs {
        varchar program_id PK
        varchar account_id FK
        varchar program_name
        varchar service_line
        varchar tpa_name
        date go_live_date
        date term_end_date
    }

    contract_fee_schedule {
        varchar fee_id PK
        varchar program_id FK "nullable in practice"
        varchar fee_type "CASE_RATE | PLATFORM_FEE"
        decimal rate "per episode, or per month"
        decimal projected_episodes "CASE_RATE only; over full window"
        decimal discount_pct "mixed fraction / percent"
        date effective_start
        date effective_end
    }

    care_platform_episodes {
        varchar episode_id "not unique: one row per status change"
        varchar member_id "synthetic token; no dimension"
        varchar fee_id FK
        varchar procedure_category
        varchar provider_id "no dimension"
        date surgery_date "reporting month"
        varchar episode_status "REFERRED | SCHEDULED | COMPLETED | CANCELLED"
        varchar invoice_month "YYYY-MM; set by upstream billing job, not reporting month"
        timestamp record_updated_at "latest = current status"
    }

    netsuite_billing_adjustments {
        varchar memo_id PK "intended unique"
        varchar program_id FK
        varchar billing_month "YYYY-MM after parsing"
        decimal adjustment_usd "signed; credits, guarantee true-ups, fees"
        varchar reason
        date posted_date
    }
```

## Reading the diagram

- **Employer roll-up.** An employer is an account with `parent_account_id = account_id`. Subsidiaries, unions and affiliates point to their parent. The hierarchy is one level deep in this extract.
- **Episodes reach a program only through `fee_id`.** There is no `program_id` or `account_id` on episodes. Revenue attribution is episode → fee line → program → account → parent.
- **Episodes are an event log, not an entity table.** The grain is one row per status change. Episode-level questions must first reduce to one row per `episode_id`, taking the latest `record_updated_at` as current status.
- **A program has many fee lines.** It can have several `CASE_RATE` lines (PRG-201, PRG-208) and at most one `PLATFORM_FEE` line. Fee lines carry their own effective window, which may differ from the program's go-live and term dates.
- **Adjustments join at program and month**, not to episodes or fee lines. They are added after discounted revenue.
- **Platform fees have no episode relationship.** A `PLATFORM_FEE` line earns its rate for each month it is effective, regardless of episodes. That is why episodes on FEE-403 (DQ-10) are a break, not a join.
- **Two month columns on episodes.** The reporting month is the month of `surgery_date`. `invoice_month` comes from an upstream billing job, and the brief does not use it for reporting.
- `member_id` and `provider_id` are degenerate keys. No source describes them.

## Where the data breaks the diagram

The optional (`|o`) ends and the "intended" notes reflect known breaks. Details are in `findings.md`.

| Relationship / key | Break | Register |
|---|---|---|
| `care_platform_episodes` grain | Exact duplicate rows | DQ-01 |
| `contract_fee_schedule.program_id` | FEE-390 and FEE-490 have no program | DQ-07 |
| `care_platform_episodes.fee_id` | FEE-999 is not in the fee schedule | DQ-08 |
| `care_platform_episodes.fee_id` | Episodes on a `PLATFORM_FEE` line (FEE-403) | DQ-10 |
| `salesforce_accounts.parent_account_id` | EMP-108 points to nonexistent EMP-150 | DQ-13 |
| `salesforce_accounts` | EMP-102 duplicates EMP-101 under a different id | DQ-14 |
| `netsuite_billing_adjustments.memo_id` | CM-10491 appears twice | DQ-15 |
| `netsuite_billing_adjustments.program_id` | PRG-299 does not exist | DQ-17 |
