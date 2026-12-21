"""Export the Part 2 dbt analyses to CSV files in outputs/.

dbt compiles analyses but never runs them. This script:
  1. runs `dbt compile` on the analyses, so the SQL always matches the current source;
  2. runs each compiled query against carrum.duckdb (read-only);
  3. writes outputs/<analysis_name>.csv with a header row.

Run from the repo root after `dbt build`, with the venv active:

    python scripts/export_analyses.py            # every analysis in analyses/
    python scripts/export_analyses.py q2a_revenue_by_employer_month

The script exits non-zero if any analysis fails. A failed analysis leaves its
existing CSV untouched; check the error output before trusting outputs/.
"""

import subprocess
import sys
from pathlib import Path

import duckdb

ROOT = Path(__file__).resolve().parent.parent
PROJECT_NAME = "carrum_revenue"  # `name:` in dbt_project.yml
ANALYSES_DIR = ROOT / "analyses"
COMPILED_DIR = ROOT / "target" / "compiled" / PROJECT_NAME / "analyses"
OUTPUT_DIR = ROOT / "outputs"
DB_PATH = ROOT / "carrum.duckdb"


def compile_analyses() -> None:
    # Use the dbt that sits next to this interpreter, so the venv's pinned version runs.
    dbt = Path(sys.executable).parent / "dbt"
    cmd = [str(dbt) if dbt.exists() else "dbt", "compile", "--select", "path:analyses", "--quiet"]
    subprocess.run(cmd, cwd=ROOT, check=True)


def export(con: duckdb.DuckDBPyConnection, name: str) -> int:
    sql = (COMPILED_DIR / f"{name}.sql").read_text().strip().rstrip(";")
    target = OUTPUT_DIR / f"{name}.csv"
    tmp = target.with_suffix(".csv.tmp")
    # Write to a temp file and rename it, so a failure never leaves a half-written CSV.
    con.execute(f"COPY ({sql}) TO '{tmp}' (HEADER, DELIMITER ',')")
    tmp.replace(target)
    return con.execute(f"SELECT count(*) FROM read_csv('{target}')").fetchone()[0]


def main() -> int:
    names = sys.argv[1:] or sorted(p.stem for p in ANALYSES_DIR.glob("*.sql"))
    if not names:
        print("No analyses found in analyses/", file=sys.stderr)
        return 1
    if not DB_PATH.exists():
        print(f"{DB_PATH.name} not found: run `dbt build` first.", file=sys.stderr)
        return 1

    try:
        compile_analyses()
    except subprocess.CalledProcessError:
        print(
            "dbt compile failed (see above). If the error is a lock on carrum.duckdb, "
            "close any other DuckDB session (CLI, IDE) holding it.",
            file=sys.stderr,
        )
        return 1
    OUTPUT_DIR.mkdir(exist_ok=True)

    failures = []
    with duckdb.connect(str(DB_PATH), read_only=True) as con:
        for name in names:
            try:
                rows = export(con, name)
                print(f"ok    {name}: {rows} rows -> outputs/{name}.csv")
            except Exception as exc:  # report every analysis, then fail at the end
                failures.append(name)
                print(f"FAIL  {name}: {exc}", file=sys.stderr)

    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
