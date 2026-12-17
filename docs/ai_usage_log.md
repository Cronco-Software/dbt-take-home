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
   - **Accepted / rejected:** _TODO_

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
   - **Accepted / rejected:** _TODO_
