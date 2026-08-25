from __future__ import annotations

import hashlib
import json
import math
import os
import platform
import statistics
import subprocess
import sys
import time
import tracemalloc
import av
from datetime import datetime, timezone
from pathlib import Path, PurePosixPath
from typing import Any


MANIFEST_SCHEMA = "frozen-evaluation-manifest.v1"
RESULT_SCHEMA = "f40-evaluation-result.v1"
COMPARISON_SCHEMA = "f40-comparison.v1"
LABEL_SCHEMA = "f40-label.v1"
SLICE_AXES = (
    "niche", "language", "duration_bucket", "media_type", "speaker_count",
    "aspect_ratio", "audio_difficulty", "visual_difficulty", "no_good_clip", "split",
)


class EvaluationError(ValueError):
    """A fail-closed evaluation contract violation."""


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest().upper()


def _utc_now() -> str:
    return datetime.now(timezone.utc).isoformat().replace("+00:00", "Z")


def _safe_repo_path(repo_root: Path, raw_path: Any) -> Path:
    if not isinstance(raw_path, str) or not raw_path.strip():
        raise EvaluationError("path must be a safe repository-relative path")
    normalized = raw_path.replace("\\", "/")
    pure = PurePosixPath(normalized)
    if pure.is_absolute() or ".." in pure.parts or ":" in normalized or "://" in normalized:
        raise EvaluationError(f"{raw_path!r} is not a safe repository-relative path")
    root = repo_root.resolve()
    candidate = (root / Path(*pure.parts)).resolve()
    try:
        candidate.relative_to(root)
    except ValueError as exc:
        raise EvaluationError(f"{raw_path!r} is not a safe repository-relative path") from exc
    return candidate


def _require_mapping(value: Any, label: str) -> dict[str, Any]:
    if not isinstance(value, dict):
        raise EvaluationError(f"{label} must be an object")
    return value


def _load_json(path: Path, label: str) -> dict[str, Any]:
    try:
        value = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, UnicodeError, json.JSONDecodeError) as exc:
        raise EvaluationError(f"{label} is unreadable or invalid JSON") from exc
    return _require_mapping(value, label)


def _verify_hash(path: Path, expected: Any, label: str) -> None:
    if not isinstance(expected, str) or len(expected) != 64:
        raise EvaluationError(f"{label} has an invalid SHA-256")
    actual = sha256_file(path)
    if actual != expected.upper():
        raise EvaluationError(f"{label} hash mismatch: expected {expected}, got {actual}")


def _load_manifest_lock(manifest_path: Path) -> str:
    lock_path = manifest_path.with_suffix(".sha256")
    if not lock_path.is_file():
        raise EvaluationError("frozen manifest lock file is missing")
    parts = lock_path.read_text(encoding="utf-8").strip().split()
    if len(parts) < 2 or len(parts[0]) != 64 or parts[-1] != manifest_path.name:
        raise EvaluationError("frozen manifest lock file is malformed")
    return parts[0].upper()


def load_frozen_manifest(
    manifest_path: Path,
    repo_root: Path,
    *,
    ffprobe_path: Path | None = None,
    probe_media: bool = False,
) -> dict[str, Any]:
    manifest_path = manifest_path.resolve()
    repo_root = repo_root.resolve()
    try:
        manifest_path.relative_to(repo_root)
    except ValueError as exc:
        raise EvaluationError("manifest must remain inside the repository") from exc
    manifest_hash = sha256_file(manifest_path)
    locked_hash = _load_manifest_lock(manifest_path)
    if manifest_hash != locked_hash:
        raise EvaluationError(f"frozen manifest mutation detected: expected {locked_hash}, got {manifest_hash}")
    manifest = _load_json(manifest_path, "manifest")
    verified = validate_manifest_data(manifest, repo_root, verify_files=True)
    verified["manifest_sha256"] = manifest_hash
    if probe_media:
        if ffprobe_path is None:
            raise EvaluationError("ffprobe path is required when probe_media is enabled")
        cases = []
        for case in verified["cases"]:
            probe = probe_case(case, ffprobe_path)
            item = dict(case)
            item["probe"] = probe
            item["probe_passed"] = not probe["failures"]
            cases.append(item)
        verified["cases"] = cases
    return verified


def validate_manifest_data(
    manifest: dict[str, Any],
    repo_root: Path,
    *,
    verify_files: bool,
    training_registry: dict[str, Any] | None = None,
) -> dict[str, Any]:
    required_top = {
        "schema_version", "manifest_id", "version", "status", "frozen_at", "generator",
        "training_registry", "required_coverage", "cases",
    }
    if set(manifest) != required_top:
        raise EvaluationError("manifest top-level fields do not match frozen-evaluation-manifest.v1")
    if manifest.get("schema_version") != MANIFEST_SCHEMA or manifest.get("status") != "frozen":
        raise EvaluationError("manifest must use frozen-evaluation-manifest.v1 with frozen status")
    if not isinstance(manifest.get("manifest_id"), str) or not isinstance(manifest.get("version"), str):
        raise EvaluationError("manifest identity/version is invalid")
    cases = manifest.get("cases")
    if not isinstance(cases, list) or len(cases) < 6:
        raise EvaluationError("frozen corpus requires at least six cases")
    required_coverage = _require_mapping(manifest.get("required_coverage"), "required_coverage")
    generator = _require_mapping(manifest.get("generator"), "generator")
    registry_ref = _require_mapping(manifest.get("training_registry"), "training_registry")

    recipe_path = _safe_repo_path(repo_root, generator.get("recipe_path"))
    registry_path = _safe_repo_path(repo_root, registry_ref.get("path"))
    if verify_files:
        if not recipe_path.is_file() or not registry_path.is_file():
            raise EvaluationError("generator recipe or training registry is missing")
        _verify_hash(recipe_path, generator.get("recipe_sha256"), "generator recipe")
        _verify_hash(registry_path, registry_ref.get("sha256"), "training registry")
    if training_registry is None:
        training_registry = _load_json(registry_path, "training registry") if registry_path.is_file() else {}

    seen_case_ids: set[str] = set()
    split_by_identity: dict[tuple[str, str], str] = {}
    verified_cases: list[dict[str, Any]] = []
    expected_case_fields = {
        "case_id", "source_id", "creator_id", "split", "media_path", "media_sha256",
        "label_path", "label_sha256", "niche", "language", "duration_bucket", "media_type",
        "speaker_count", "aspect_ratio", "audio_difficulty", "visual_difficulty", "no_good_clip",
        "provenance",
    }
    for index, raw_case in enumerate(cases):
        case = _require_mapping(raw_case, f"case[{index}]")
        if set(case) != expected_case_fields:
            raise EvaluationError(f"case[{index}] fields do not match the versioned schema")
        case_id = case.get("case_id")
        if not isinstance(case_id, str) or not case_id or case_id in seen_case_ids:
            raise EvaluationError("case_id values must be unique non-empty strings")
        seen_case_ids.add(case_id)
        split = case.get("split")
        if split not in {"train", "validation", "test", "safety", "holdout"}:
            raise EvaluationError(f"{case_id} has invalid split")
        if not isinstance(case.get("speaker_count"), int) or case["speaker_count"] < 0:
            raise EvaluationError(f"{case_id} has invalid speaker_count")
        if not isinstance(case.get("no_good_clip"), bool):
            raise EvaluationError(f"{case_id} has invalid no_good_clip")
        for field in ("source_id", "creator_id", "media_sha256"):
            value = case.get(field)
            if not isinstance(value, str) or not value:
                raise EvaluationError(f"{case_id} has invalid {field}")
            identity = (field, value.upper() if field == "media_sha256" else value)
            previous_split = split_by_identity.setdefault(identity, split)
            if previous_split != split:
                raise EvaluationError(f"split leakage for {field}={value}: {previous_split} versus {split}")

        provenance = _require_mapping(case.get("provenance"), f"{case_id}.provenance")
        required_provenance = {"kind", "license", "customer_data", "recipe_id"}
        if (
            not required_provenance.issubset(provenance)
            or provenance.get("kind") not in {"synthetic", "licensed", "customer-authorized"}
            or not provenance.get("license")
            or not provenance.get("recipe_id")
        ):
            raise EvaluationError(f"{case_id} provenance is incomplete")
        if provenance.get("customer_data") is True:
            governance = {"authorization_id", "consent_at", "retention_until", "deletion_procedure"}
            if provenance.get("kind") != "customer-authorized" or not all(provenance.get(field) for field in governance):
                raise EvaluationError(f"{case_id} customer data requires authorization, consent, retention, and deletion metadata")
        elif provenance.get("customer_data") is not False:
            raise EvaluationError(f"{case_id} provenance must explicitly declare customer_data")

        media_path = _safe_repo_path(repo_root, case.get("media_path"))
        label_path = _safe_repo_path(repo_root, case.get("label_path"))
        label: dict[str, Any] = {}
        if verify_files:
            if not media_path.is_file() or not label_path.is_file():
                raise EvaluationError(f"{case_id} media or label file is missing")
            _verify_hash(media_path, case.get("media_sha256"), f"{case_id} media")
            _verify_hash(label_path, case.get("label_sha256"), f"{case_id} label")
            label = _load_json(label_path, f"{case_id} label")
            _validate_label(case, label)
        verified_case = dict(case)
        verified_case["media_file"] = str(media_path)
        verified_case["label_file"] = str(label_path)
        verified_case["label"] = label
        verified_cases.append(verified_case)

    _validate_coverage(required_coverage, verified_cases)
    _validate_training_leakage(training_registry, verified_cases)
    return {"manifest": manifest, "cases": verified_cases, "training_registry": training_registry}


def _validate_label(case: dict[str, Any], label: dict[str, Any]) -> None:
    if label.get("schema_version") != LABEL_SCHEMA or label.get("case_id") != case["case_id"]:
        raise EvaluationError(f"{case['case_id']} label identity/schema mismatch")
    expected = _require_mapping(label.get("expected"), f"{case['case_id']}.expected")
    required = {"duration_ms", "duration_tolerance_ms", "orientation", "has_video", "has_audio", "no_good_clip"}
    if set(expected) != required or expected.get("no_good_clip") != case.get("no_good_clip"):
        raise EvaluationError(f"{case['case_id']} expected labels are incomplete or inconsistent")
    duration = expected.get("duration_ms")
    tolerance = expected.get("duration_tolerance_ms")
    if not isinstance(duration, int) or duration <= 0 or not isinstance(tolerance, int) or tolerance < 0:
        raise EvaluationError(f"{case['case_id']} duration label is invalid")
    moments = label.get("approved_moments")
    if not isinstance(moments, list):
        raise EvaluationError(f"{case['case_id']} approved_moments must be an array")
    if case["no_good_clip"] and moments:
        raise EvaluationError(f"{case['case_id']} no-good case cannot contain approved moments")
    for moment in moments:
        if not isinstance(moment, dict) or not 0 <= moment.get("start_ms", -1) < moment.get("end_ms", 0) <= duration:
            raise EvaluationError(f"{case['case_id']} approved moment is out of bounds")


def _validate_coverage(required: dict[str, Any], cases: list[dict[str, Any]]) -> None:
    for axis, required_values in required.items():
        if axis not in SLICE_AXES or not isinstance(required_values, list) or not required_values:
            raise EvaluationError(f"coverage definition for {axis} is invalid")
        actual = {case[axis] for case in cases}
        missing = [value for value in required_values if value not in actual]
        if missing:
            raise EvaluationError(f"coverage missing for {axis}: {missing}")


def _validate_training_leakage(registry: dict[str, Any], cases: list[dict[str, Any]]) -> None:
    required = {"schema_version", "registry_id", "generated_at", "source_ids", "creator_ids", "media_sha256", "note"}
    if set(registry) != required or registry.get("schema_version") != "f40-training-registry.v1":
        raise EvaluationError("training registry schema is invalid")
    for field in ("source_ids", "creator_ids", "media_sha256"):
        if not isinstance(registry.get(field), list):
            raise EvaluationError("training registry schema is invalid")
    registry_sets = {
        "source_id": set(registry.get("source_ids", [])),
        "creator_id": set(registry.get("creator_ids", [])),
        "media_sha256": {str(value).upper() for value in registry.get("media_sha256", [])},
    }
    for case in cases:
        if case["split"] not in {"test", "safety", "holdout"}:
            continue
        for field, values in registry_sets.items():
            candidate = case[field].upper() if field == "media_sha256" else case[field]
            if candidate in values:
                raise EvaluationError(f"training leakage into {case['split']} for {field}={case[field]}")


def probe_case(case: dict[str, Any], ffprobe_path: Path) -> dict[str, Any]:
    executable = ffprobe_path.resolve()
    if not executable.is_file():
        raise EvaluationError("trusted ffprobe executable is missing")
    try:
        with av.open(str(Path(case["media_file"]).resolve()), mode="r") as container:
            video = next((stream for stream in container.streams if stream.type == "video"), None)
            audio = next((stream for stream in container.streams if stream.type == "audio"), None)
            duration_seconds = float(container.duration or 0) / float(av.time_base)
            width = int(video.width or 0) if video else 0
            height = int(video.height or 0) if video else 0
    except (av.error.FFmpegError, OSError, ValueError) as exc:
        raise EvaluationError(f"media probe failed for {case['case_id']}") from exc
    duration_ms = int(round(duration_seconds * 1000))
    orientation = "square" if width == height and width > 0 else "landscape" if width > height else "portrait"
    actual = {"duration_ms": duration_ms, "orientation": orientation, "has_video": video is not None, "has_audio": audio is not None, "width": width, "height": height}
    expected = case["label"]["expected"]
    failures: list[str] = []
    if abs(actual["duration_ms"] - expected["duration_ms"]) > expected["duration_tolerance_ms"]:
        failures.append("duration")
    for field in ("orientation", "has_video", "has_audio"):
        if actual[field] != expected[field]:
            failures.append(field)
    if case["no_good_clip"] != expected["no_good_clip"]:
        failures.append("no_good_clip")
    return {"actual": actual, "expected": expected, "failures": failures}


def execute_probe_evaluation(
    manifest_path: Path,
    repo_root: Path,
    output_path: Path,
    system_id: str,
    ffprobe_path: Path,
) -> dict[str, Any]:
    if not system_id or len(system_id) > 120:
        raise EvaluationError("system_id must be a non-empty bounded identifier")
    tracemalloc.start()
    run_started = time.perf_counter()
    verified = load_frozen_manifest(manifest_path, repo_root, probe_media=False)
    case_results: list[dict[str, Any]] = []
    failures: list[dict[str, Any]] = []
    for case in verified["cases"]:
        started = time.perf_counter()
        probe = probe_case(case, ffprobe_path)
        latency_ms = round((time.perf_counter() - started) * 1000, 3)
        passed = not probe["failures"]
        result = {
            "case_id": case["case_id"], "source_id": case["source_id"], "creator_id": case["creator_id"],
            "split": case["split"], "passed": passed, "technical_correctness": 1.0 if passed else 0.0,
            "latency_ms": latency_ms, "cost_usd": 0.0,
            "slices": {axis: case[axis] for axis in SLICE_AXES}, "probe": probe,
        }
        case_results.append(result)
        if not passed:
            failures.append({"case_id": case["case_id"], "stage": "ffprobe-ground-truth", "failures": probe["failures"]})
    _, peak_memory = tracemalloc.get_traced_memory()
    tracemalloc.stop()
    latencies = [case["latency_ms"] for case in case_results]
    passed_count = sum(1 for case in case_results if case["passed"])
    aggregate = {
        "case_count": len(case_results), "passed": passed_count, "failed": len(case_results) - passed_count,
        "pass_rate": round(passed_count / len(case_results), 6),
        "technical_correctness_mean": round(statistics.fmean(case["technical_correctness"] for case in case_results), 6),
        "latency_ms": {"p50": _percentile(latencies, 50), "p95": _percentile(latencies, 95), "p99": _percentile(latencies, 99), "total": round((time.perf_counter() - run_started) * 1000, 3)},
        "peak_memory_bytes": peak_memory, "cost_usd": round(sum(case["cost_usd"] for case in case_results), 6),
    }
    result = {
        "schema_version": RESULT_SCHEMA, "run_id": f"{system_id}-{int(time.time() * 1000)}",
        "generated_at": _utc_now(), "manifest_id": verified["manifest"]["manifest_id"],
        "manifest_version": verified["manifest"]["version"], "manifest_sha256": verified["manifest_sha256"],
        "system_id": system_id, "adapter": "pyav-libav-ground-truth.v2",
        "environment": _environment(ffprobe_path), "aggregate": aggregate,
        "slices": _slice_metrics(case_results), "cases": case_results, "failures": failures,
    }
    _write_json(output_path, result)
    return result


def _percentile(values: list[float], percentile: int) -> float:
    ordered = sorted(values)
    if not ordered:
        return 0.0
    position = (len(ordered) - 1) * (percentile / 100)
    lower = math.floor(position)
    upper = math.ceil(position)
    if lower == upper:
        return round(ordered[lower], 3)
    weight = position - lower
    return round(ordered[lower] * (1 - weight) + ordered[upper] * weight, 3)


def _slice_metrics(cases: list[dict[str, Any]]) -> dict[str, dict[str, Any]]:
    buckets: dict[str, list[dict[str, Any]]] = {}
    for case in cases:
        for axis, value in case["slices"].items():
            rendered = str(value).lower() if isinstance(value, bool) else str(value)
            buckets.setdefault(f"{axis}={rendered}", []).append(case)
    return {
        key: {
            "case_count": len(items),
            "pass_rate": round(sum(1 for item in items if item["passed"]) / len(items), 6),
            "technical_correctness_mean": round(statistics.fmean(item["technical_correctness"] for item in items), 6),
            "mean_latency_ms": round(statistics.fmean(item["latency_ms"] for item in items), 3),
            "cost_usd": round(sum(item["cost_usd"] for item in items), 6),
        }
        for key, items in sorted(buckets.items())
    }


def _environment(ffprobe_path: Path) -> dict[str, Any]:
    completed = subprocess.run([str(ffprobe_path.resolve()), "-version"], capture_output=True, text=True, timeout=10, check=True)
    return {
        "os": platform.platform(), "python": sys.version.split()[0],
        "ffprobe": completed.stdout.splitlines()[0] if completed.stdout else "unknown",
        "pyav": av.__version__,
        "libav": {name: ".".join(str(part) for part in version) for name, version in sorted(av.library_versions.items())},
        "pid": os.getpid(),
    }


def validate_human_review(subjective_change: bool, review: dict[str, Any] | None) -> dict[str, Any]:
    if not subjective_change:
        return {"required": False, "status": "not_required", "review_count": 0}
    if (
        not isinstance(review, dict)
        or set(review) != {"schema_version", "blinded", "reviews"}
        or review.get("schema_version") != "f40-human-review.v1"
    ):
        raise EvaluationError("human review schema is invalid")
    if review.get("blinded") is not True:
        raise EvaluationError("subjective comparison requires two distinct completed blinded human reviews")
    reviews = review.get("reviews")
    if not isinstance(reviews, list) or len(reviews) < 2:
        raise EvaluationError("subjective comparison requires two distinct completed blinded human reviews")
    reviewer_ids: set[str] = set()
    for item in reviews:
        if not isinstance(item, dict) or set(item) != {"reviewer_id", "completed_at", "preference"} or not item.get("reviewer_id") or not item.get("completed_at"):
            raise EvaluationError("subjective comparison requires two distinct completed blinded human reviews")
        if item.get("preference") not in {"champion", "challenger", "tie"}:
            raise EvaluationError("human review preference is invalid")
        reviewer_ids.add(str(item["reviewer_id"]))
    if len(reviewer_ids) < 2:
        raise EvaluationError("subjective comparison requires two distinct completed blinded human reviews")
    return {"required": True, "status": "complete", "review_count": len(reviews), "reviewer_count": len(reviewer_ids), "blinded": True}


def compare_results(
    champion: dict[str, Any],
    challenger: dict[str, Any],
    *,
    subjective_change: bool,
    human_review: dict[str, Any] | None = None,
) -> dict[str, Any]:
    _validate_result(champion, "champion")
    _validate_result(challenger, "challenger")
    if champion["manifest_sha256"] != challenger["manifest_sha256"]:
        raise EvaluationError("champion and challenger must use the same frozen manifest")
    review_state = validate_human_review(subjective_change, human_review)
    champion_cases = {item["case_id"]: item for item in champion["cases"]}
    challenger_cases = {item["case_id"]: item for item in challenger["cases"]}
    if set(champion_cases) != set(challenger_cases):
        raise EvaluationError("champion and challenger case identities differ")
    critical_regressions = [
        case_id for case_id in sorted(champion_cases)
        if champion_cases[case_id].get("passed") is True and challenger_cases[case_id].get("passed") is not True
    ]
    slice_keys = sorted(set(champion["slices"]) | set(challenger["slices"]))
    slice_deltas = {}
    for key in slice_keys:
        before = champion["slices"].get(key, {})
        after = challenger["slices"].get(key, {})
        slice_deltas[key] = {
            "champion_pass_rate": before.get("pass_rate"), "challenger_pass_rate": after.get("pass_rate"),
            "pass_rate_delta": _delta(after.get("pass_rate"), before.get("pass_rate")),
            "latency_ms_delta": _delta(after.get("mean_latency_ms"), before.get("mean_latency_ms")),
            "cost_usd_delta": _delta(after.get("cost_usd"), before.get("cost_usd")),
        }
    resource_delta = {
        "latency_p50_ms": _delta(challenger["aggregate"]["latency_ms"]["p50"], champion["aggregate"]["latency_ms"]["p50"]),
        "latency_p95_ms": _delta(challenger["aggregate"]["latency_ms"]["p95"], champion["aggregate"]["latency_ms"]["p95"]),
        "latency_p99_ms": _delta(challenger["aggregate"]["latency_ms"]["p99"], champion["aggregate"]["latency_ms"]["p99"]),
        "peak_memory_bytes": int(challenger["aggregate"]["peak_memory_bytes"]) - int(champion["aggregate"]["peak_memory_bytes"]),
        "cost_usd": _delta(challenger["aggregate"]["cost_usd"], champion["aggregate"]["cost_usd"]),
    }
    gate_passes = not critical_regressions and challenger["aggregate"]["failed"] == 0 and review_state["status"] in {"complete", "not_required"}
    return {
        "schema_version": COMPARISON_SCHEMA, "generated_at": _utc_now(),
        "manifest_sha256": champion["manifest_sha256"],
        "champion": {"run_id": champion["run_id"], "system_id": champion["system_id"]},
        "challenger": {"run_id": challenger["run_id"], "system_id": challenger["system_id"]},
        "quality_delta": {
            "pass_rate": _delta(challenger["aggregate"]["pass_rate"], champion["aggregate"]["pass_rate"]),
            "technical_correctness_mean": _delta(challenger["aggregate"].get("technical_correctness_mean", challenger["aggregate"]["pass_rate"]), champion["aggregate"].get("technical_correctness_mean", champion["aggregate"]["pass_rate"])),
        },
        "slice_deltas": slice_deltas, "resource_delta": resource_delta,
        "critical_regressions": critical_regressions, "human_review": review_state,
        "promotion_gate": {"status": "pass" if gate_passes else "blocked", "critical_regression_count": len(critical_regressions)},
    }


def _validate_result(result: dict[str, Any], label: str) -> None:
    required = {
        "schema_version", "run_id", "generated_at", "manifest_id", "manifest_version",
        "manifest_sha256", "system_id", "adapter", "environment", "aggregate", "slices",
        "cases", "failures",
    }
    if result.get("schema_version") != RESULT_SCHEMA or set(result) != required:
        raise EvaluationError(f"{label} result schema does not match {RESULT_SCHEMA}")
    if not isinstance(result["cases"], list) or not isinstance(result["slices"], dict):
        raise EvaluationError(f"{label} result cases/slices are invalid")
    aggregate = _require_mapping(result["aggregate"], f"{label}.aggregate")
    for key in ("case_count", "passed", "failed", "pass_rate", "latency_ms", "peak_memory_bytes", "cost_usd"):
        if key not in aggregate:
            raise EvaluationError(f"{label} result lacks aggregate {key}")


def _delta(after: Any, before: Any) -> float | None:
    if after is None or before is None:
        return None
    return round(float(after) - float(before), 6)


def _write_json(path: Path, payload: dict[str, Any]) -> None:
    path = path.resolve()
    path.parent.mkdir(parents=True, exist_ok=True)
    temporary = path.with_suffix(path.suffix + ".tmp")
    temporary.write_text(json.dumps(payload, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    temporary.replace(path)
