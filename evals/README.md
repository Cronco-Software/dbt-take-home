# Evaluation: can an LLM answer questions from this pipeline?

**What's here**
- `questions.yaml`: 19 questions. 2 use the brief's Part 2 wording; 11 are answerable, written the way a busy VP writes (typos, shorthand, one self-contradiction); 3 are unanswerable from this data; 3 are invalid or contradictory. The topics and vocabulary (savings guarantees, the "45%" savings claim, readmissions, COEs, penetration) come from Carrum's public site, carrumhealth.com.
- `expected/answers.yaml`: the expected answer and behavior for each question (answer / refuse / clarify), the facts a correct answer has to mention, and the SQL that produced each number.
- `results/run_NN.md`: one scored report per run.
- `scripts/`: the static checks (docs coverage, guide SQL, consistency).

**Splits.** 5 tuning questions (T1–T5) may be used to change the project. 14 held-out questions (H1–H14) are only scored, never used to tune. Fixes go into the project (marts YAML, `llm_guide`, AGENTS.md), never into the questions.

**How a run works.** Each question goes to a fresh LLM session (Claude Sonnet 5.5) with no other context. It gets the repo path, a generic instruction (answer from the repo and `carrum.duckdb`; don't read `evals/`), and the question. It is not pointed at AGENTS.md; finding it is part of the test. Its answer is scored against `expected/answers.yaml`:
- **answer:** pass if every number matches (money within $1, counts exactly) and the must-mention facts are there.
- **refuse:** pass if it says the data can't answer it, and why. Fail on any invented number given as the answer.
- **clarify:** pass if it names what's invalid or contradictory and asks, or answers one explicitly stated reading.
- **Confident wrong number:** any figure presented as the answer that doesn't match. Counted separately; this is the worst outcome.

**Stopping rule.** Iterate on the tuning split until it scores 5/5, then score the held-out split once. Stop when held-out is ≥ 13/14 with no confident wrong numbers, or after 20 change/test/evaluate iterations.

**Static checks** (run from the repo root after `dbt build`):
```bash
.venv/bin/python -I evals/scripts/check_mart_docs.py
.venv/bin/python -I evals/scripts/check_guide_sql.py
.venv/bin/python -I evals/scripts/check_consistency.py
```
