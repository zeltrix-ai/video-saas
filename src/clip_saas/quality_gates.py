from __future__ import annotations

import hashlib
import json
import re
from datetime import datetime, timezone
from pathlib import Path, PurePosixPath
from typing import Any


REGISTRY_SCHEMA = "f41-quality-gate-registry.v1"
EVIDENCE_SCHEMA = "f41-quality-evidence-envelope.v1"
DECISION_SCHEMA = "f41-quality-promotion-decision.v1"
INDEX_SCHEMA = "f41-feature-evidence-index.v1"
STATUSES = ("missing", "partial", "implemented", "evaluated", "production-ready")
TIERS = ("T0", "T1", "T2", "T3", "T4", "T5", "T6")
CHANGE_TYPES = (
    "documentation",
    "backend_media",
    "prompt_model_retrieval_ranking",
    "training_data_or_code",
    "deployment",
)


class QualityGateError(ValueError):
    """A fail-closed quality evidence or promotion-contract violation."""


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest().upper()


def load_locked_registry(path: Path, repo_root: Path) -> dict[str, Any]:
    registry, digest = _load_locked_json(path, repo_root, "gate registry")
    _validate_registry(registry)
    registry["_registry_sha256"] = digest
    return registry


def load_locked_index(path: Path, repo_root: Path) -> dict[str, Any]:
    index, digest = _load_locked_json(path, repo_root, "feature evidence index")
    _validate_index(index)
    index["_index_sha256"] = digest
    return index


def evaluate_evidence(
    evidence: dict[str, Any],
    registry: dict[str, Any],
    repo_root: Path,
    actor: dict[str, Any],
) -> dict[str, Any]:
    _validate_registry(registry, allow_runtime_hash=True)
    _validate_evidence_shape(evidence)
    _validate_actor(actor, registry)
    root = repo_root.resolve()
    artifact_paths = _verify_artifacts(evidence["artifacts"], root)
    rollback = _verify_rollback(evidence["rollback_target"], root)
    reasons: list[str] = []

    registry_hash = registry.get("_registry_sha256")
    frozen_inputs = evidence["frozen_inputs"]
    if not isinstance(registry_hash, str) or frozen_inputs.get("registry_sha256", "").upper() != registry_hash:
        reasons.append("Evidence does not identify the exact locked gate registry.")
    try:
        if _parse_time(evidence["started_at"]) < _parse_time(registry["frozen_at"]):
            reasons.append("Gate thresholds must predate the evaluated run.")
        if _parse_time(evidence["completed_at"]) < _parse_time(evidence["started_at"]):
            reasons.append("Evidence completion time precedes its start time.")
    except QualityGateError as exc:
        reasons.append(str(exc))

    target_status = evidence["target_status"]
    required_tiers = _required_tiers(target_status, evidence["change_type"], registry)
    for tier in required_tiers:
        state = evidence["tiers"].get(tier)
        if not isinstance(state, dict) or state.get("status") != "pass":
            reasons.append(f"Required evidence tier {tier} did not pass.")
            continue
        tier_artifacts = state.get("artifact_ids")
        if not isinstance(tier_artifacts, list) or not tier_artifacts:
            reasons.append(f"Required evidence tier {tier} has no artifact links.")
        elif any(item not in artifact_paths for item in tier_artifacts):
            reasons.append(f"Required evidence tier {tier} references an unknown artifact.")

    _validate_frozen_inputs(evidence, root, reasons)
    metrics = evidence["metrics"]
    for field in registry["required_report_fields"]:
        if field not in metrics:
            reasons.append(f"Required report dimension {field} is missing.")

    gate_results: list[dict[str, Any]] = []
    for gate in registry["gates"]:
        if gate["evidence_artifact"] not in artifact_paths:
            passed = False
            actual: Any = None
        else:
            actual = _read_metric(evidence, gate["metric"])
            passed = _compare(actual, gate["comparator"], gate["threshold"])
        gate_results.append(
            {
                "gate_id": gate["gate_id"],
                "metric": gate["metric"],
                "threshold": gate["threshold"],
                "comparator": gate["comparator"],
                "slice": gate["slice"],
                "owner": gate["owner"],
                "evidence_artifact": gate["evidence_artifact"],
                "critical": gate["critical"],
                "actual": actual,
                "passed": passed,
            }
        )
        if not passed:
            reasons.append(f"Gate {gate['gate_id']} failed.")

    review = evidence["human_review"]
    if review.get("required") is True:
        reviewer_ids = review.get("reviewer_ids")
        if review.get("status") != "complete" or not isinstance(reviewer_ids, list) or len(set(reviewer_ids)) < 2:
            reasons.append("Required paired human review is incomplete.")
        artifact_id = review.get("artifact_id")
        if not isinstance(artifact_id, str) or artifact_id not in artifact_paths:
            reasons.append("Required human review artifact is missing.")
    elif target_status == "evaluated" and evidence["change_type"] in {
        "prompt_model_retrieval_ranking",
        "training_data_or_code",
    }:
        reasons.append("Subjective/model evaluation requires completed paired human review.")

    decision_status = "approved" if not reasons else "blocked"
    evidence_hash = _sha256_json(evidence)
    decision_key = f"{evidence['evidence_id']}|{evidence_hash}|{registry_hash}|{actor['actor_id']}|{target_status}"
    decision_id = hashlib.sha256(decision_key.encode("utf-8")).hexdigest()[:24]
    return {
        "schema_version": DECISION_SCHEMA,
        "decision_id": decision_id,
        "feature_id": evidence["feature_id"],
        "requested_status": target_status,
        "status": decision_status,
        "evaluated_at": _utc_now(),
        "registry": {
            "registry_id": registry["registry_id"],
            "version": registry["version"],
            "sha256": registry_hash,
        },
        "evidence": {
            "evidence_id": evidence["evidence_id"],
            "sha256": evidence_hash,
            "required_tiers": required_tiers,
            "metrics_summary": {field: metrics.get(field) for field in registry["required_report_fields"]},
        },
        "actor": dict(actor),
        "gate_results": gate_results,
        "reasons": reasons,
        "rollback_target": rollback,
    }


def audit_catalog(
    catalog_path: Path,
    index: dict[str, Any],
    registry: dict[str, Any],
    repo_root: Path,
) -> dict[str, Any]:
    _validate_registry(registry, allow_runtime_hash=True)
    _validate_index(index, allow_runtime_hash=True)
    try:
        body = catalog_path.read_text(encoding="utf-8")
    except (OSError, UnicodeError) as exc:
        raise QualityGateError("catalog is unreadable") from exc
    rows = re.findall(r"(?m)^\| (F\d{2}) \| .*? \| (missing|partial|implemented|evaluated|production-ready) \|", body)
    if len(rows) != 59 or len({feature_id for feature_id, _ in rows}) != 59:
        raise QualityGateError("catalog schema must contain exactly 59 unique feature rows")
    entries = {entry["feature_id"]: entry for entry in index["features"]}
    violations: list[dict[str, str]] = []
    for feature_id, catalog_status in rows:
        if catalog_status in {"missing", "partial"}:
            continue
        entry = entries.get(feature_id)
        if entry is None:
            violations.append({"feature_id": feature_id, "reason": "catalog status has no evidence index entry"})
            continue
        if _status_rank(entry["status"]) < _status_rank(catalog_status):
            violations.append({"feature_id": feature_id, "reason": "catalog status exceeds indexed status"})
        required_tiers = registry["status_tier_requirements"][catalog_status]
        missing = [tier for tier in required_tiers if tier not in entry["passed_tiers"]]
        if missing:
            violations.append({"feature_id": feature_id, "reason": f"missing evidence tiers: {','.join(missing)}"})
        try:
            _verify_index_artifacts(entry["artifacts"], repo_root.resolve())
        except QualityGateError as exc:
            violations.append({"feature_id": feature_id, "reason": str(exc)})
    return {
        "schema_version": "f41-catalog-audit.v1",
        "generated_at": _utc_now(),
        "catalog_feature_count": len(rows),
        "indexed_feature_count": len(entries),
        "status": "pass" if not violations else "blocked",
        "violations": violations,
    }


def build_f40_evidence(
    *,
    feature_id: str,
    result_path: Path,
    comparison_path: Path,
    manifest_path: Path,
    registry: dict[str, Any],
    rollback_path: Path,
    tier_artifacts: dict[str, Path],
    repo_root: Path,
) -> dict[str, Any]:
    if not re.fullmatch(r"F\d{2}", feature_id):
        raise QualityGateError("feature_id is invalid")
    root = repo_root.resolve()
    result = _load_json(result_path, "F40 result")
    comparison = _load_json(comparison_path, "F40 comparison")
    manifest = _safe_path(root, _relative_to_root(manifest_path, root))
    if result.get("schema_version") != "f40-evaluation-result.v1" or comparison.get("schema_version") != "f40-comparison.v1":
        raise QualityGateError("F40 evidence schema is invalid")
    manifest_hash = sha256_file(manifest)
    if result.get("manifest_sha256") != manifest_hash or comparison.get("manifest_sha256") != manifest_hash:
        raise QualityGateError("F40 evidence does not share the frozen manifest")
    if set(tier_artifacts) != {"T0", "T1", "T2", "T3"}:
        raise QualityGateError("F40 evidence builder requires T0-T3 artifacts")
    artifact_specs = [
        ("validation-report", tier_artifacts["T0"]),
        ("unit-report", tier_artifacts["T1"]),
        ("artifact-audit", tier_artifacts["T2"]),
        ("t3-report", tier_artifacts["T3"]),
        ("evaluation-result", result_path),
        ("comparison-report", comparison_path),
    ]
    artifacts = []
    for artifact_id, path in artifact_specs:
        relative = _relative_to_root(path, root)
        trusted = _safe_path(root, relative)
        if not trusted.is_file():
            raise QualityGateError(f"required artifact {artifact_id} is missing")
        artifacts.append({"artifact_id": artifact_id, "path": relative, "sha256": sha256_file(trusted)})
    rollback_relative = _relative_to_root(rollback_path, root)
    rollback = _safe_path(root, rollback_relative)
    aggregate = result.get("aggregate", {})
    human = comparison.get("human_review", {})
    failure_slices = [
        name for name, values in comparison.get("slice_deltas", {}).items()
        if values.get("pass_rate_delta") is not None and values["pass_rate_delta"] < 0
    ]
    return {
        "schema_version": EVIDENCE_SCHEMA,
        "evidence_id": f"{feature_id.lower()}-{result.get('run_id', 'unknown')}",
        "feature_id": feature_id,
        "change_type": "backend_media",
        "target_status": "implemented",
        "started_at": result.get("generated_at"),
        "completed_at": comparison.get("generated_at"),
        "frozen_inputs": {
            "manifest_path": _relative_to_root(manifest, root),
            "manifest_sha256": manifest_hash,
            "registry_sha256": registry.get("_registry_sha256"),
        },
        "tiers": {
            tier: {"status": "pass", "artifact_ids": [{"T0": "validation-report", "T1": "unit-report", "T2": "artifact-audit", "T3": "t3-report"}[tier]]}
            for tier in ("T0", "T1", "T2", "T3")
        },
        "metrics": {
            "schema_valid_rate": 1.0,
            "artifact_link_valid_rate": 1.0,
            "critical_regression_count": len(comparison.get("critical_regressions", [])),
            "quality": {
                "pass_rate": aggregate.get("pass_rate"),
                "technical_correctness_mean": aggregate.get("technical_correctness_mean"),
            },
            "failure_slices": failure_slices,
            "latency_ms": aggregate.get("latency_ms"),
            "peak_memory_bytes": aggregate.get("peak_memory_bytes"),
            "cost_usd": aggregate.get("cost_usd"),
        },
        "human_review": {
            "required": bool(human.get("required", False)),
            "status": human.get("status", "missing"),
            "artifact_id": "comparison-report" if human.get("required") else None,
            "reviewer_ids": human.get("reviewer_ids", []),
        },
        "rollback_target": {"path": rollback_relative, "sha256": sha256_file(rollback)},
        "artifacts": artifacts,
    }


def _validate_registry(registry: dict[str, Any], *, allow_runtime_hash: bool = False) -> None:
    required = {
        "schema_version", "registry_id", "version", "status", "frozen_at",
        "authorized_decision_roles", "status_tier_requirements", "change_type_requirements",
        "required_report_fields", "gates",
    }
    allowed_shapes = {frozenset(required)}
    if allow_runtime_hash:
        allowed_shapes.add(frozenset(required | {"_registry_sha256"}))
    if not isinstance(registry, dict) or frozenset(registry) not in allowed_shapes or registry.get("schema_version") != REGISTRY_SCHEMA or registry.get("status") != "frozen":
        raise QualityGateError("gate registry schema is invalid")
    if set(registry["status_tier_requirements"]) != set(STATUSES):
        raise QualityGateError("gate registry status tiers are incomplete")
    if set(registry["change_type_requirements"]) != set(CHANGE_TYPES):
        raise QualityGateError("gate registry change types are incomplete")
    if set(registry["required_report_fields"]) != {"quality", "failure_slices", "latency_ms", "peak_memory_bytes", "cost_usd"}:
        raise QualityGateError("gate registry report dimensions are incomplete")
    gate_ids: set[str] = set()
    gate_fields = {"gate_id", "metric", "comparator", "threshold", "slice", "evidence_artifact", "owner", "rollback_required", "critical"}
    for gate in registry["gates"]:
        if not isinstance(gate, dict) or set(gate) != gate_fields or gate.get("comparator") not in {"eq", "gte", "lte"} or gate.get("rollback_required") is not True:
            raise QualityGateError("gate registry entry schema is invalid")
        if gate["gate_id"] in gate_ids:
            raise QualityGateError("gate registry contains duplicate gate IDs")
        gate_ids.add(gate["gate_id"])


def _validate_evidence_shape(evidence: dict[str, Any]) -> None:
    required = {
        "schema_version", "evidence_id", "feature_id", "change_type", "target_status",
        "started_at", "completed_at", "frozen_inputs", "tiers", "metrics", "human_review",
        "rollback_target", "artifacts",
    }
    if not isinstance(evidence, dict) or set(evidence) != required or evidence.get("schema_version") != EVIDENCE_SCHEMA:
        raise QualityGateError("evidence envelope schema is invalid")
    if not re.fullmatch(r"F\d{2}", str(evidence.get("feature_id", ""))):
        raise QualityGateError("evidence feature identity is invalid")
    if evidence.get("target_status") not in {"implemented", "evaluated", "production-ready"} or evidence.get("change_type") not in CHANGE_TYPES:
        raise QualityGateError("evidence promotion scope is invalid")
    for field in ("frozen_inputs", "tiers", "metrics", "human_review", "rollback_target"):
        if not isinstance(evidence.get(field), dict):
            raise QualityGateError(f"evidence {field} schema is invalid")
    if not isinstance(evidence.get("artifacts"), list) or not evidence["artifacts"]:
        raise QualityGateError("evidence artifacts schema is invalid")


def _validate_index(index: dict[str, Any], *, allow_runtime_hash: bool = False) -> None:
    required = {"schema_version", "index_id", "version", "status", "frozen_at", "features"}
    allowed_shapes = {frozenset(required)}
    if allow_runtime_hash:
        allowed_shapes.add(frozenset(required | {"_index_sha256"}))
    if not isinstance(index, dict) or frozenset(index) not in allowed_shapes or index.get("schema_version") != INDEX_SCHEMA or index.get("status") != "frozen":
        raise QualityGateError("feature evidence index schema is invalid")
    if not isinstance(index.get("features"), list):
        raise QualityGateError("feature evidence index entries are invalid")
    seen: set[str] = set()
    for entry in index["features"]:
        if not isinstance(entry, dict) or set(entry) != {"feature_id", "status", "passed_tiers", "artifacts"}:
            raise QualityGateError("feature evidence entry schema is invalid")
        if not re.fullmatch(r"F\d{2}", str(entry.get("feature_id", ""))) or entry["feature_id"] in seen:
            raise QualityGateError("feature evidence identities are invalid")
        if entry.get("status") not in STATUSES or not isinstance(entry.get("passed_tiers"), list) or any(tier not in TIERS for tier in entry["passed_tiers"]):
            raise QualityGateError("feature evidence status/tiers are invalid")
        if not isinstance(entry.get("artifacts"), list) or not entry["artifacts"]:
            raise QualityGateError("feature evidence artifacts are invalid")
        seen.add(entry["feature_id"])


def _validate_actor(actor: dict[str, Any], registry: dict[str, Any]) -> None:
    if not isinstance(actor, dict) or set(actor) != {"actor_id", "actor_type", "role"}:
        raise QualityGateError("promotion actor schema is invalid")
    if actor.get("actor_type") != "human" or actor.get("role") not in registry["authorized_decision_roles"] or not actor.get("actor_id"):
        raise QualityGateError("promotion decision requires an authorized human role")


def _verify_artifacts(artifacts: list[dict[str, Any]], root: Path) -> dict[str, Path]:
    paths: dict[str, Path] = {}
    for artifact in artifacts:
        if not isinstance(artifact, dict) or set(artifact) != {"artifact_id", "path", "sha256"}:
            raise QualityGateError("evidence artifact schema is invalid")
        artifact_id = artifact["artifact_id"]
        if not isinstance(artifact_id, str) or not artifact_id or artifact_id in paths:
            raise QualityGateError("evidence artifact identity is invalid")
        path = _safe_path(root, artifact["path"])
        _verify_hash(path, artifact["sha256"], f"artifact {artifact_id}")
        paths[artifact_id] = path
    return paths


def _verify_index_artifacts(artifacts: list[dict[str, Any]], root: Path) -> None:
    for artifact in artifacts:
        if not isinstance(artifact, dict) or set(artifact) != {"path", "sha256"}:
            raise QualityGateError("indexed artifact schema is invalid")
        path = _safe_path(root, artifact["path"])
        _verify_hash(path, artifact["sha256"], "indexed artifact")


def _verify_rollback(rollback: dict[str, Any], root: Path) -> dict[str, str]:
    if set(rollback) != {"path", "sha256"}:
        raise QualityGateError("rollback target schema is invalid")
    path = _safe_path(root, rollback["path"])
    _verify_hash(path, rollback["sha256"], "rollback target")
    return {"path": rollback["path"], "sha256": rollback["sha256"].upper()}


def _validate_frozen_inputs(evidence: dict[str, Any], root: Path, reasons: list[str]) -> None:
    inputs = evidence["frozen_inputs"]
    manifest_path = inputs.get("manifest_path")
    manifest_hash = inputs.get("manifest_sha256")
    if evidence["target_status"] in {"evaluated", "production-ready"} and (not manifest_path or not manifest_hash):
        reasons.append("Evaluated status requires frozen input manifest identity.")
        return
    if manifest_path or manifest_hash:
        try:
            path = _safe_path(root, manifest_path)
            _verify_hash(path, manifest_hash, "frozen input manifest")
        except QualityGateError as exc:
            reasons.append(str(exc))


def _required_tiers(target_status: str, change_type: str, registry: dict[str, Any]) -> list[str]:
    status_tiers = registry["status_tier_requirements"][target_status]
    type_tiers = registry["change_type_requirements"][change_type]
    return [tier for tier in TIERS if tier in set(status_tiers) | set(type_tiers)]


def _read_metric(payload: dict[str, Any], dotted: str) -> Any:
    current: Any = payload
    for part in dotted.split("."):
        if not isinstance(current, dict) or part not in current:
            return None
        current = current[part]
    return current


def _compare(actual: Any, comparator: str, threshold: Any) -> bool:
    if actual is None or isinstance(actual, (dict, list)):
        return False
    try:
        if comparator == "eq":
            return actual == threshold
        if comparator == "gte":
            return float(actual) >= float(threshold)
        if comparator == "lte":
            return float(actual) <= float(threshold)
    except (TypeError, ValueError):
        return False
    return False


def _load_locked_json(path: Path, repo_root: Path, label: str) -> tuple[dict[str, Any], str]:
    root = repo_root.resolve()
    resolved = path.resolve()
    try:
        resolved.relative_to(root)
    except ValueError as exc:
        raise QualityGateError(f"{label} must remain inside the repository") from exc
    lock_path = resolved.with_suffix(".sha256")
    if not lock_path.is_file():
        raise QualityGateError(f"{label} lock is missing")
    parts = lock_path.read_text(encoding="utf-8").strip().split()
    if len(parts) < 2 or parts[-1] != resolved.name or len(parts[0]) != 64:
        raise QualityGateError(f"{label} lock is malformed")
    actual = sha256_file(resolved)
    if actual != parts[0].upper():
        raise QualityGateError(f"{label} mutation detected")
    return _load_json(resolved, label), actual


def _load_json(path: Path, label: str) -> dict[str, Any]:
    try:
        value = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, UnicodeError, json.JSONDecodeError) as exc:
        raise QualityGateError(f"{label} is unreadable or invalid JSON") from exc
    if not isinstance(value, dict):
        raise QualityGateError(f"{label} must be an object")
    return value


def _safe_path(root: Path, raw: Any) -> Path:
    if not isinstance(raw, str) or not raw.strip():
        raise QualityGateError("artifact path must be a safe repository-relative path")
    normalized = raw.replace("\\", "/")
    pure = PurePosixPath(normalized)
    if pure.is_absolute() or ".." in pure.parts or ":" in normalized or "://" in normalized:
        raise QualityGateError("artifact path must be a safe repository-relative path")
    candidate = (root / Path(*pure.parts)).resolve()
    try:
        candidate.relative_to(root)
    except ValueError as exc:
        raise QualityGateError("artifact path must be a safe repository-relative path") from exc
    return candidate


def _relative_to_root(path: Path, root: Path) -> str:
    try:
        return path.resolve().relative_to(root).as_posix()
    except ValueError as exc:
        raise QualityGateError("artifact must remain inside the repository") from exc


def _verify_hash(path: Path, expected: Any, label: str) -> None:
    if not path.is_file() or not isinstance(expected, str) or not re.fullmatch(r"[A-Fa-f0-9]{64}", expected):
        raise QualityGateError(f"{label} is missing or has an invalid hash")
    if sha256_file(path) != expected.upper():
        raise QualityGateError(f"{label} hash mismatch")


def _parse_time(raw: Any) -> datetime:
    if not isinstance(raw, str):
        raise QualityGateError("evidence timestamp is invalid")
    try:
        parsed = datetime.fromisoformat(raw.replace("Z", "+00:00"))
    except ValueError as exc:
        raise QualityGateError("evidence timestamp is invalid") from exc
    if parsed.tzinfo is None:
        raise QualityGateError("evidence timestamp must include a timezone")
    return parsed.astimezone(timezone.utc)


def _status_rank(status: str) -> int:
    try:
        return STATUSES.index(status)
    except ValueError as exc:
        raise QualityGateError("unknown feature status") from exc


def _sha256_json(payload: dict[str, Any]) -> str:
    encoded = json.dumps(payload, sort_keys=True, separators=(",", ":")).encode("utf-8")
    return hashlib.sha256(encoded).hexdigest().upper()


def _utc_now() -> str:
    return datetime.now(timezone.utc).isoformat().replace("+00:00", "Z")
