"""Check that AGENTS.md, the marts YAML and marts.llm_guide agree on the terms an answer depends on.

Run from the repo root after `dbt build`:  .venv/bin/python -I evals/scripts/check_consistency.py
"""
import re
import sys
import duckdb
import yaml

agents = open("AGENTS.md").read()
marts_yml = open("models/marts/_marts__models.yml").read()
con = duckdb.connect("carrum.duckdb", read_only=True)
guide = "\n".join(" ".join(str(v) for v in row if v) for row in con.sql("select * from marts.llm_guide").fetchall())
as_of = str(yaml.safe_load(open("dbt_project.yml"))["vars"]["as_of_date"])
latest_month = con.sql("select max(reporting_month) from marts.fct_program_revenue_monthly").fetchall()[0][0]

checks = {
    "as-of date": "as-of date",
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
if as_of not in guide:
    failures.append(f"llm_guide does not state the as-of date {as_of} (it should render var('as_of_date'))")
if str(latest_month)[:7] != as_of[:7]:
    failures.append(f"latest reporting month is {latest_month}, expected the month of as-of {as_of}")

# Static docs must not be fitted to one extract: no entity ids, employer names or hardcoded dates.
# (Rendered llm_guide may state the as-of date; it comes from the project var.)
overfit = re.compile(r"\b(FEE|PRG|EMP|CM|EP)-\d+|\b20\d\d-\d\d(-\d\d)?\b")
for name, text in [("AGENTS.md", agents), ("marts YAML", marts_yml)]:
    hits = sorted({m.group(0) for m in overfit.finditer(text)} - {"2026-Q2"})
    if hits:
        failures.append(f"{name} hardcodes demo-specific values: {', '.join(hits)}")

print("\n".join(failures) if failures else "AGENTS.md, marts YAML and llm_guide are consistent.")
sys.exit(1 if failures else 0)
