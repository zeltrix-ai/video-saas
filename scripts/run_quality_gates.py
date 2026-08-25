from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "src"
if str(SRC) not in sys.path:
    sys.path.insert(0, str(SRC))

from clip_saas.quality_gates import (  # noqa: E402
    QualityGateError,
    audit_catalog,
    build_f40_evidence,
    evaluate_evidence,
    load_locked_index,
    load_locked_registry,
)


def parser() -> argparse.ArgumentParser:
    result = argparse.ArgumentParser(description="takeclipps deterministic quality release gates")
    commands = result.add_subparsers(dest="command", required=True)
    verify = commands.add_parser("verify-registry")
    verify.add_argument("--registry", required=True, type=Path)
    evaluate = commands.add_parser("evaluate")
    evaluate.add_argument("--registry", required=True, type=Path)
    evaluate.add_argument("--evidence", required=True, type=Path)
    evaluate.add_argument("--actor-id", required=True)
    evaluate.add_argument("--actor-role", required=True)
    evaluate.add_argument("--output", required=True, type=Path)
    audit = commands.add_parser("audit-catalog")
    audit.add_argument("--registry", required=True, type=Path)
    audit.add_argument("--index", required=True, type=Path)
    audit.add_argument("--catalog", required=True, type=Path)
    audit.add_argument("--output", required=True, type=Path)
    build = commands.add_parser("build-f40-evidence")
    build.add_argument("--feature-id", required=True)
    build.add_argument("--registry", required=True, type=Path)
    build.add_argument("--result", required=True, type=Path)
    build.add_argument("--comparison", required=True, type=Path)
    build.add_argument("--manifest", required=True, type=Path)
    build.add_argument("--rollback", required=True, type=Path)
    for tier in ("t0", "t1", "t2", "t3"):
        build.add_argument(f"--{tier}-artifact", required=True, type=Path)
    build.add_argument("--output", required=True, type=Path)
    return result


def _read_json(path: Path) -> dict:
    value = json.loads(path.read_text(encoding="utf-8"))
    if not isinstance(value, dict):
        raise QualityGateError("JSON input must be an object")
    return value


def _write_json(path: Path, payload: dict) -> None:
    resolved = path.resolve()
    try:
        resolved.relative_to(ROOT)
    except ValueError as exc:
        raise QualityGateError("output path must remain inside the repository") from exc
    resolved.parent.mkdir(parents=True, exist_ok=True)
    temporary = resolved.with_suffix(resolved.suffix + ".tmp")
    temporary.write_text(json.dumps(payload, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    temporary.replace(resolved)


def main() -> int:
    arguments = parser().parse_args()
    try:
        registry = load_locked_registry(arguments.registry, ROOT)
        if arguments.command == "verify-registry":
            print(json.dumps({"status": "pass", "registry_id": registry["registry_id"], "version": registry["version"], "sha256": registry["_registry_sha256"]}, sort_keys=True))
            return 0
        if arguments.command == "evaluate":
            evidence = _read_json(arguments.evidence)
            actor = {"actor_id": arguments.actor_id, "actor_type": "human", "role": arguments.actor_role}
            decision = evaluate_evidence(evidence, registry, ROOT, actor)
            _write_json(arguments.output, decision)
            print(json.dumps({"status": decision["status"], "decision_id": decision["decision_id"], "failed_gates": [gate["gate_id"] for gate in decision["gate_results"] if not gate["passed"]]}, sort_keys=True))
            return 0 if decision["status"] == "approved" else 1
        if arguments.command == "audit-catalog":
            index = load_locked_index(arguments.index, ROOT)
            audit = audit_catalog(arguments.catalog, index, registry, ROOT)
            _write_json(arguments.output, audit)
            print(json.dumps({"status": audit["status"], "violations": len(audit["violations"])}, sort_keys=True))
            return 0 if audit["status"] == "pass" else 1
        evidence = build_f40_evidence(
            feature_id=arguments.feature_id,
            result_path=arguments.result,
            comparison_path=arguments.comparison,
            manifest_path=arguments.manifest,
            registry=registry,
            rollback_path=arguments.rollback,
            tier_artifacts={"T0": arguments.t0_artifact, "T1": arguments.t1_artifact, "T2": arguments.t2_artifact, "T3": arguments.t3_artifact},
            repo_root=ROOT,
        )
        _write_json(arguments.output, evidence)
        print(json.dumps({"status": "built", "evidence_id": evidence["evidence_id"]}, sort_keys=True))
        return 0
    except (QualityGateError, OSError, UnicodeError, json.JSONDecodeError) as exc:
        print(json.dumps({"status": "failed_closed", "error": str(exc)}), file=sys.stderr)
        return 2


if __name__ == "__main__":
    raise SystemExit(main())
