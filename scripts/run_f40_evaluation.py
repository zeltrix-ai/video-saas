from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "src"
if str(SRC) not in sys.path:
    sys.path.insert(0, str(SRC))

from clip_saas.evaluation import (  # noqa: E402
    EvaluationError,
    compare_results,
    execute_probe_evaluation,
    load_frozen_manifest,
)


def parser() -> argparse.ArgumentParser:
    result = argparse.ArgumentParser(description="takeclipps frozen multi-niche evaluation runner")
    subcommands = result.add_subparsers(dest="command", required=True)
    verify = subcommands.add_parser("verify", help="Verify frozen inputs, provenance, leakage, coverage, and media labels")
    verify.add_argument("--manifest", type=Path, required=True)
    verify.add_argument("--ffprobe", type=Path, required=True)
    run = subcommands.add_parser("run", help="Execute the real ffprobe ground-truth adapter")
    run.add_argument("--manifest", type=Path, required=True)
    run.add_argument("--ffprobe", type=Path, required=True)
    run.add_argument("--system-id", required=True)
    run.add_argument("--output", type=Path, required=True)
    compare = subcommands.add_parser("compare", help="Compare two runs made from the same frozen manifest")
    compare.add_argument("--champion", type=Path, required=True)
    compare.add_argument("--challenger", type=Path, required=True)
    compare.add_argument("--output", type=Path, required=True)
    compare.add_argument("--subjective-change", action="store_true")
    compare.add_argument("--human-review", type=Path)
    return result


def main() -> int:
    arguments = parser().parse_args()
    try:
        if arguments.command == "verify":
            verified = load_frozen_manifest(arguments.manifest, ROOT, ffprobe_path=arguments.ffprobe, probe_media=True)
            failed = [case["case_id"] for case in verified["cases"] if not case["probe_passed"]]
            payload = {"manifest_sha256": verified["manifest_sha256"], "case_count": len(verified["cases"]), "failed_cases": failed}
            print(json.dumps(payload, sort_keys=True))
            return 0 if not failed else 1
        if arguments.command == "run":
            result = execute_probe_evaluation(arguments.manifest, ROOT, arguments.output, arguments.system_id, arguments.ffprobe)
            print(json.dumps({"run_id": result["run_id"], "manifest_sha256": result["manifest_sha256"], "passed": result["aggregate"]["passed"], "failed": result["aggregate"]["failed"]}, sort_keys=True))
            return 0 if result["aggregate"]["failed"] == 0 else 1
        champion = json.loads(arguments.champion.read_text(encoding="utf-8"))
        challenger = json.loads(arguments.challenger.read_text(encoding="utf-8"))
        review = json.loads(arguments.human_review.read_text(encoding="utf-8")) if arguments.human_review else None
        comparison = compare_results(champion, challenger, subjective_change=arguments.subjective_change, human_review=review)
        arguments.output.parent.mkdir(parents=True, exist_ok=True)
        arguments.output.write_text(json.dumps(comparison, indent=2, sort_keys=True) + "\n", encoding="utf-8")
        print(json.dumps({"status": comparison["promotion_gate"]["status"], "critical_regressions": comparison["critical_regressions"], "human_review": comparison["human_review"]}, sort_keys=True))
        return 0 if comparison["promotion_gate"]["status"] == "pass" else 1
    except (EvaluationError, OSError, json.JSONDecodeError) as exc:
        print(json.dumps({"status": "failed_closed", "error": str(exc)}), file=sys.stderr)
        return 2


if __name__ == "__main__":
    raise SystemExit(main())
