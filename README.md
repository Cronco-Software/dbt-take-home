# Carrum Health: revenue and utilization dbt project

<!-- TODO(Eric): overview, design decisions, assumptions. -->

## Setup and run

Requires Python 3.13 (`.python-version`; pyenv users: `pyenv install 3.13`). Commands run from the repo root.

```bash
git clone <repo-url> dbt-take-home && cd dbt-take-home
python3.13 -m venv .venv
source .venv/bin/activate
pip install --require-hashes -r requirements.txt
dbt build
dbt docs generate
python scripts/export_analyses.py   # Part 2 answers -> outputs/*.csv
```

If `pip install --require-hashes` fails on your platform, run `pip install -r requirements.txt` instead. The versions are the same; only the hash check is skipped.

`profiles.yml` is in the repo root, and dbt picks it up from the working directory. The build writes `carrum.duckdb` in the repo root.

The Part 2 answer queries are dbt analyses in `analyses/`. dbt compiles analyses but never runs them, so `scripts/export_analyses.py` compiles each one, runs it against `carrum.duckdb` (read-only), and writes `outputs/<analysis>.csv`. It exits non-zero if any query fails. Close other DuckDB sessions on `carrum.duckdb` first: dbt needs the file lock.

<!-- TODO: LLM usage. -->

## Documents

- [docs/findings.md](docs/findings.md): data quality register (2c), Part 3 write-up, strategy (4a), AI usage (4b), one catch (4c)
- [docs/assumptions.md](docs/assumptions.md): decisions where the business rules were silent
- [docs/ai_usage_log.md](docs/ai_usage_log.md): step-by-step AI usage log

## Updating dependencies

Edit `requirements.in`, then:

```bash
pip install pip-tools
pip-compile --generate-hashes --allow-unsafe --strip-extras requirements.in
```
