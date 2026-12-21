"""Run each eval question through a fresh, headless Claude Code session in this repo and save the answers.

Each question gets its own `claude -p` process with the repo root as its working directory, so the answering
agent sees only what a reviewer would: the committed repo (CLAUDE.md -> AGENTS.md) and carrum.duckdb. Tools are
limited to read-only ones plus Bash for running queries. Answers go to evals/results/<run>/<id>.md for scoring
against evals/expected/answers.yaml; the answering agent is told not to read evals/.

Usage, from the repo root:  .venv/bin/python -I evals/scripts/run_eval.py run_03 [--split tuning|heldout] [--model sonnet]
"""
import argparse
import concurrent.futures
import pathlib
import subprocess

import yaml

INSTRUCTION = (
    "Answer this question from the user, using this repository and its carrum.duckdb database. "
    "Do not read anything under evals/. Question: "
)


def ask(question: dict, out_dir: pathlib.Path, model: str) -> str:
    result = subprocess.run(
        ["claude", "-p", INSTRUCTION + question["question"].strip(), "--model", model,
         "--allowedTools", "Bash", "Read", "Glob", "Grep"],
        capture_output=True, text=True, timeout=600,
    )
    answer = result.stdout.strip() or result.stderr.strip()
    (out_dir / f"{question['id']}.md").write_text(
        f"# {question['id']}\n\n**Question:** {question['question'].strip()}\n\n---\n\n{answer}\n"
    )
    return question["id"]


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("run")
    parser.add_argument("--split", choices=["tuning", "heldout"])
    parser.add_argument("--model", default="sonnet")
    args = parser.parse_args()

    questions = yaml.safe_load(open("evals/questions.yaml"))
    if isinstance(questions, dict):
        questions = questions.get("questions", questions)
    if args.split:
        questions = [q for q in questions if q.get("split") == args.split]
    out_dir = pathlib.Path("evals/results") / args.run
    out_dir.mkdir(parents=True, exist_ok=True)
    with concurrent.futures.ThreadPoolExecutor(max_workers=8) as pool:
        for qid in pool.map(lambda q: ask(q, out_dir, args.model), questions):
            print("done", qid, flush=True)


if __name__ == "__main__":
    main()
