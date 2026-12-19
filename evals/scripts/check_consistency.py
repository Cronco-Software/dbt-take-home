"""Check that AGENTS.md, the marts YAML and marts.llm_guide agree on the terms an answer depends on.

Run from the repo root after `dbt build`:  .venv/bin/python -I evals/scripts/check_consistency.py
"""
import re
import sys
import duckdb

agents = open("AGENTS.md").read()
marts_yml = open("models/marts/_marts__models.yml").read()
con = duckdb.connect("carrum.duckdb", read_only=True)
guide = "\n".join(" ".join(str(v) for v in row if v) for row in con.sql("select * from marts.llm_guide").fetchall())
as_of = con.sql("select max(reporting_month) from marts.fct_program_revenue_monthly").fetchall()[0][0]

checks = {
    "as-of date 2026-06-30": "2026-06-30",
    "revenue formula": "realized_case_rate_revenue + realized_platform_fee_revenue + total_adjustments",
    "employer column": "parent_account_name",
    "pacing column": "pacing",
}
mart_tables = [r[0] for r in con.sql("select table_name from duckdb_tables() where schema_name = 'marts'").fetchall()]
failures = []
for label, term in checks.items():
    for name, text in [("AGENTS.md", agents), ("marts YAML", marts_yml), ("llm_guide", guide)]:
        if term not in text:
            failures.append(f"{label!r} missing from {name}")

# Every mart table named in AGENTS.md must exist, and every mart except the guide must be routed in AGENTS.md.
named = set(re.findall(r"marts\.(\w+)", agents))
failures += [f"AGENTS.md names marts.{t}, which does not exist" for t in named - set(mart_tables)]
failures += [f"AGENTS.md does not route marts.{t}" for t in set(mart_tables) - named - {"llm_guide"}]
if str(as_of)[:7] != "2026-06":
    failures.append(f"latest reporting month is {as_of}, expected 2026-06 for as-of 2026-06-30")

print("\n".join(failures) if failures else "AGENTS.md, marts YAML and llm_guide are consistent.")
sys.exit(1 if failures else 0)
