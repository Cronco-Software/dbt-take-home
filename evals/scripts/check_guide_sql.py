"""Run every example_sql in marts.llm_guide and fail if any errors or returns no rows.

Run from the repo root after `dbt build`:  .venv/bin/python -I evals/scripts/check_guide_sql.py
"""
import sys
import duckdb

con = duckdb.connect("carrum.duckdb", read_only=True)
rows = con.sql("select topic, example_sql from marts.llm_guide where example_sql is not null order by topic_order").fetchall()
failures = []
for topic, sql in rows:
    try:
        n = len(con.sql(sql).fetchall())
        status = "ok" if n else "NO ROWS"
        if not n:
            failures.append(topic)
    except Exception as exc:  # report every failing query, not just the first
        status = f"ERROR {exc}"
        failures.append(topic)
    print(f"{status:>8}  {topic}")
sys.exit(1 if failures else 0)
