"""Fail if any mart table or column in carrum.duckdb has no persisted description (comment).

Run from the repo root after `dbt build`:  .venv/bin/python -I evals/scripts/check_mart_docs.py
"""
import sys
import duckdb

con = duckdb.connect("carrum.duckdb", read_only=True)
tables = con.sql(
    "select table_name, comment from duckdb_tables() where schema_name = 'marts' order by 1"
).fetchall()
columns = con.sql(
    "select table_name, column_name, comment from duckdb_columns() where schema_name = 'marts' order by 1, column_index"
).fetchall()

missing = [f"table {t}" for t, c in tables if not c] + [f"column {t}.{col}" for t, col, c in columns if not c]
print(f"{len(tables)} mart tables, {len(columns)} columns checked")
if missing:
    print("Missing descriptions:\n  " + "\n  ".join(missing))
    sys.exit(1)
print("All mart tables and columns have descriptions.")
