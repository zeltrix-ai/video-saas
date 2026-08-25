from __future__ import annotations

import argparse
from collections import defaultdict
from hashlib import sha256
import json
from pathlib import Path
import statistics
import sys
import time
import tracemalloc


ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "src"))

from clip_saas.specialist_pipeline import PipelineBlocked, SpecialistPipeline, contracts  # noqa: E402


def digest(path: Path) -> str:
    return sha256(path.read_bytes()).hexdigest().upper()


def percentile(values: list[float], point: float) -> float:
    ordered = sorted(values)
    index = max(0, min(len(ordered) - 1, round((len(ordered) - 1) * point)))
    return ordered[index]


def evaluate(manifest_path: Path, output_path: Path) -> dict:
    manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
    if manifest.get("status") != "frozen" or manifest.get("schema_version") != "frozen-evaluation-manifest.v1":
        raise ValueError("F40 evaluation manifest is not frozen or versioned")
    manifest_sha = digest(manifest_path)
    cases = []
    slices: dict[str, dict[str, list[float] | int]] = defaultdict(lambda: {"cases": 0, "failed": 0, "latency_ms": []})
    tracemalloc.start()
    overall_started = time.perf_counter()
    for number, case in enumerate(manifest["cases"], 1):
        media_path = ROOT / case["media_path"]
        if digest(media_path) != case["media_sha256"]:
            raise ValueError(f"frozen media checksum changed: {case['case_id']}")
        context = {
            "workspace_id": 1000 + number,
            "project_id": 2000 + number,
            "video_id": 3000 + number,
            "media_asset_id": 4000 + number,
            "source_checksum": case["media_sha256"].lower(),
            "duration_ms": 10000 + number,
            "release_snapshot_id": 5000 + number,
            "release_manifest_checksum": manifest_sha.lower(),
            "policy_version": "pipeline-policy.v1",
        }
        cache: dict[str, dict] = {}
        started = time.perf_counter()
        result = SpecialistPipeline(failures={"speaker_diarization": "fixture_component_unavailable"}, cache=cache).run(context)
        repeated = SpecialistPipeline(failures={"speaker_diarization": "fixture_component_unavailable"}, cache=cache).run(context)
        required_blocked = False
        try:
            SpecialistPipeline(failures={"transcription": "fixture_required_failure"}).run(context)
        except PipelineBlocked as exc:
            required_blocked = exc.stage_key == "transcription"
        latency_ms = (time.perf_counter() - started) * 1000
        stage_lineage_complete = all(
            stage["component"].get("component_version")
            and stage["component"].get("input_schema_version")
            and stage["component"].get("output_schema_version")
            and stage["context"]["video_id"] == context["video_id"]
            for stage in result["stages"].values()
        )
        optional_visible = (
            result["status"] == "succeeded_partial"
            and result["stages"]["speaker_diarization"]["evidence_status"] == "unavailable"
            and result["stages"]["speaker_diarization"]["output"] is None
        )
        cache_reused = sum(stage["status"] == "cached" for stage in repeated["stages"].values()) >= 10
        passed = stage_lineage_complete and optional_visible and required_blocked and cache_reused
        row = {
            "case_id": case["case_id"],
            "niche": case["niche"],
            "language": case["language"],
            "duration_bucket": case["duration_bucket"],
            "media_type": case["media_type"],
            "no_good_clip": case["no_good_clip"],
            "passed": passed,
            "latency_ms": round(latency_ms, 3),
            "stage_lineage_complete": stage_lineage_complete,
            "optional_failure_visible": optional_visible,
            "required_failure_blocked": required_blocked,
            "compatible_cache_reused": cache_reused,
            "quality_claim": "not_assessed_by_contract_fake",
        }
        cases.append(row)
        for dimension in ("niche", "language", "duration_bucket", "media_type", "no_good_clip"):
            key = f"{dimension}:{str(case[dimension]).lower()}"
            slices[key]["cases"] += 1
            slices[key]["failed"] += 0 if passed else 1
            slices[key]["latency_ms"].append(latency_ms)
    total_latency_ms = (time.perf_counter() - overall_started) * 1000
    _, peak_memory = tracemalloc.get_traced_memory()
    tracemalloc.stop()
    latencies = [float(case["latency_ms"]) for case in cases]
    report = {
        "schema_version": "f36-f38-technical-evaluation.v1",
        "evaluation_scope": "contract_resource_and_failure_slices",
        "manifest_path": manifest_path.relative_to(ROOT).as_posix(),
        "manifest_sha256": manifest_sha,
        "fixture_provenance": "F40 synthetic CC0 fixtures; media checksums reverified",
        "system": {
            "pipeline_definition_version": "specialist-pipeline.v1",
            "edit_plan_schema_version": "edit-plan.v1",
            "adapter": "deterministic-contract-fake.v1",
            "real_qwen_exercised": False,
            "real_qwen_quality_claimed": False,
            "stage_components": {key: value.component_version for key, value in contracts().items()},
        },
        "aggregate": {
            "cases": len(cases),
            "passed": sum(case["passed"] for case in cases),
            "failed": sum(not case["passed"] for case in cases),
            "latency_ms_total": round(total_latency_ms, 3),
            "latency_ms_mean": round(statistics.mean(latencies), 3),
            "latency_ms_p95": round(percentile(latencies, 0.95), 3),
            "peak_memory_bytes": peak_memory,
            "cost_usd": 0.0,
        },
        "cases": cases,
        "slices": {
            key: {
                "cases": value["cases"],
                "failed": value["failed"],
                "latency_ms_mean": round(statistics.mean(value["latency_ms"]), 3),
            }
            for key, value in sorted(slices.items())
        },
        "human_review": {
            "status": "not_required",
            "reason": "No production prompt, model, retrieval, ranking output, or renderer policy changed; this run makes no subjective quality claim.",
        },
        "promotion_scope": "T0-T3 functional implementation only; this technical T4 does not confer Evaluated or Production-ready status",
    }
    output_path.parent.mkdir(parents=True, exist_ok=True)
    output_path.write_text(json.dumps(report, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    return report


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--manifest", type=Path, required=True)
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    try:
        report = evaluate(args.manifest.resolve(), args.output.resolve())
        print(json.dumps({"passed": report["aggregate"]["passed"], "failed": report["aggregate"]["failed"], "manifest_sha256": report["manifest_sha256"]}, sort_keys=True))
        return 0 if report["aggregate"]["failed"] == 0 else 1
    except (OSError, ValueError, json.JSONDecodeError) as exc:
        print(json.dumps({"status": "failed_closed", "error": str(exc)}), file=sys.stderr)
        return 2


if __name__ == "__main__":
    raise SystemExit(main())
