# AI usage log

Running log for findings.md §4b (AI usage) and §4c (one catch). One entry per AI-assisted step: tool, what was asked, what was accepted or rejected, how it was validated.

1. **Project scaffold** (2026-12-16, Claude Code / Claude Opus 5.5)
   - **Asked:** scaffold a dbt-duckdb project in an empty repo, with a `requirements.in` compiled to a hashed `requirements.txt`.
   - **Produced:**
     - a venv on pyenv Python 3.13.7
     - `requirements.in` (dbt-core 1.12.*, dbt-duckdb 1.12.*) compiled with `pip-compile --generate-hashes`
     - `dbt_project.yml` with an `as_of_date` var and staging/intermediate/marts schemas
     - a repo-local `profiles.yml` and a `generate_schema_name` override
     - sources reading the CSVs in place as all-VARCHAR through dbt-duckdb `external_location`
     - README setup commands and empty stub files
   - **Validated:**
     - `pip install --require-hashes` succeeded
     - `dbt debug` passed
     - source row counts match `wc -l` minus the header (8 / 11 / 20 / 1189 / 26)
     - `dbt build` and `dbt docs generate` ran without errors on the empty project
   - **Accepted / rejected:** Accepted

2. **Staging models and data-quality EDA** (2026-12-16, Claude Code / Claude Opus 5.5)
   - **Asked:** write staging models, profile the data for issues, add dbt tests for each issue, and draft the 2c register. Also check dbt's best-practice guidance on where cleaning belongs.
   - **Produced:**
     - per-source staging folders with sources, staging models, and model YAML
     - two local generic tests (`expression_is_true`, `unique_combination_of_columns`; no packages)
     - 5 singular DQ tests
     - a 21-row draft register in `findings.md` with preliminary dollar impacts from an ad-hoc DuckDB script
   - **Validated:**
     - `dbt build -s staging` gives PASS=29, WARN=16, ERROR=0
     - parse checks: 0 unparsed surgery dates, both odd billing months parsed
     - row counts cross-checked against raw `select distinct`
   - **Not yet validated:** the dollar figures. Recompute them from the marts.
   - **Accepted / rejected:** Needed rework: too many unjustified and *clever* tests were added, creating noise in the job run that is not actionable. The scaffolding and data type enforcement were still a time saver.

3. **Reformat the 2c register** (2026-12-17, Claude Code / Claude Opus 5.5)
   - **Asked:** replace the register table in `findings.md` with one section per finding: brief description, *Detected with*, *Material impact*, *Resolution for demo*, *Proposed real fix*.
   - **Produced:** 21 `### DQ-NN: …` sections. The table's Detection, Issue detail and Test columns were merged into *Detected with*; Impact, Handling and "Real fix belongs" map to the other three fields. Figures carried over unchanged; DRAFT banner kept.
   - **Validated:** 21 DQ headings present; downstream sections intact.
   - **Accepted / rejected:** Accepted.  The agentic AI EDA data quality sweep found many issues that I missed during my initial EDA, and confirmed my own findings.

4. **Source ERD** (2026-12-18, Claude Code / Claude Opus 5.5)
   - **Asked:** create a Mermaid ERD of the provided data as a markdown file in `docs/`.
   - **Produced:** `docs/erd.md`: a Mermaid `erDiagram` of the five sources with keys and cardinalities, notes on how to read the joins, and a table mapping each broken key or relationship to its DQ-NN entry.
   - **Validated:** columns and relationships checked against the brief's data and business-rules sections, the CSV headers and the data; DQ references checked against `findings.md` and the staging YAML. Mermaid rendering not yet checked.
   - **Accepted / rejected:** lgtm

5. **Staging model descriptions** (2026-12-18, Claude Code / Claude Opus 5.5)
   - **Asked:** rewrite the staging model and column descriptions for analysts and semantic models, using only facts from `brief.md` and no developer commentary.
   - **Produced:** new `description:` text in the four staging `_models.yml` files. Every column now has a description. Tests and `# DQ-NN` comments are unchanged.
   - **Validated:** `dbt parse` succeeds; each statement checked against the brief's data and business-rules sections.
   - **Accepted / rejected:** lgtm

6. **Unit test for discount normalization** (2026-12-18, Claude Code / Claude Opus 5.5)
   - **Asked:** add a unit test on `stg_contracting__fee_schedule` for the `discount_pct_normalized` logic.
   - **Produced:** `test_discount_pct_normalized_rescales_percents` in `_contracting__models.yml`. Cases: null, 0, 0.1, 1.0 (the boundary), 5.0, 12.0 and 12.5. The input fixture is `format: sql` with VARCHAR literals, because dbt can't look up column types on the CSV-in-place source (the first `format: csv` attempt errored).
   - **Validated:** passes against a scratch DuckDB. Changing one expected value on purpose makes it fail, and the change was then reverted.
   - **Revised:** after Eric changed the rule from `> 1` to `>= 1`, FEE-D (1.0) now expects 0.01 and the description says 1.0 means 1%. Passes.
   - **Accepted / rejected:** lgtm

7. **Financial quarters seed** (2026-12-18, Claude Code / Claude Opus 5.5)
   - **Asked:** create a seed of financial quarter dates, with boundaries chosen from the range of the source data and the brief's rules.
   - **Produced:** `seeds/financial_quarters.csv` (2025-Q4 through 2027-Q1), `seeds/_seeds.yml` with descriptions, column types, key tests and a three-month-span test, and `seed-paths` plus `+schema: seeds` in `dbt_project.yml`.
   - **Validated:** profiled the date range across every source date column: earliest 2025-11-17 (`record_updated_at`), latest 2027-03-31 (fee `effective_end`, program `term_end_date`). Calendar quarters follow from the brief's "Q2 2026: April, May and June". Seed and 10 data tests build in a scratch DuckDB.
   - **Accepted / rejected:** lgtm
