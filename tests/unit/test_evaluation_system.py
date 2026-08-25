from __future__ import annotations

import copy
import json
import sys
import tempfile
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "src"
if str(SRC) not in sys.path:
    sys.path.insert(0, str(SRC))

from clip_saas.evaluation import (  # noqa: E402
    EvaluationError,
    compare_results,
    load_frozen_manifest,
    validate_human_review,
    validate_manifest_data,
)


MANIFEST = ROOT / "evals" / "manifests" / "f40-multi-niche-v1.json"


class EvaluationSystemUnitTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.verified = load_frozen_manifest(MANIFEST, ROOT, probe_media=False)

    def test_frozen_lock_matches_manifest(self) -> None:
        self.assertEqual(
            self.verified["manifest_sha256"],
            "1A192BD91895D12F591A436708EEEE636F705B6D7585C05413F42B5EAA459E4E",
        )

    def test_manifest_mutation_is_rejected_by_lock(self) -> None:
        with tempfile.TemporaryDirectory() as temp:
            manifest_path = Path(temp) / "copy.json"
            manifest_path.write_bytes(MANIFEST.read_bytes())
            manifest_path.with_suffix(".sha256").write_text(f"{'0' * 64}  copy.json\n", encoding="utf-8")
            with self.assertRaisesRegex(EvaluationError, "frozen manifest mutation"):
                load_frozen_manifest(manifest_path, Path(temp), probe_media=False)

    def test_rejects_source_or_creator_split_leakage(self) -> None:
        for field in ("source_id", "creator_id", "media_sha256"):
            with self.subTest(field=field):
                manifest = copy.deepcopy(self.verified["manifest"])
                manifest["cases"][2][field] = manifest["cases"][0][field]
                with self.assertRaisesRegex(EvaluationError, "split leakage"):
                    validate_manifest_data(manifest, ROOT, verify_files=False)

    def test_rejects_training_registry_overlap_with_test(self) -> None:
        manifest = copy.deepcopy(self.verified["manifest"])
        registry = {
            "schema_version": "f40-training-registry.v1", "registry_id": "test", "generated_at": "2026-08-24T00:00:00Z",
            "source_ids": [manifest["cases"][4]["source_id"]], "creator_ids": [], "media_sha256": [], "note": "test",
        }
        with self.assertRaisesRegex(EvaluationError, "training leakage"):
            validate_manifest_data(manifest, ROOT, verify_files=False, training_registry=registry)

    def test_rejects_unsafe_paths(self) -> None:
        manifest = copy.deepcopy(self.verified["manifest"])
        for unsafe in ("../outside.mp4", "C:/outside.mp4", "https://example.com/video.mp4"):
            with self.subTest(path=unsafe):
                manifest["cases"][0]["media_path"] = unsafe
                with self.assertRaisesRegex(EvaluationError, "safe repository-relative path"):
                    validate_manifest_data(manifest, ROOT, verify_files=False)

    def test_customer_data_requires_complete_governance(self) -> None:
        manifest = copy.deepcopy(self.verified["manifest"])
        manifest["cases"][0]["provenance"] = {
            "kind": "customer-authorized", "license": "private", "customer_data": True, "recipe_id": "none"
        }
        with self.assertRaisesRegex(EvaluationError, "authorization"):
            validate_manifest_data(manifest, ROOT, verify_files=False)

    def test_missing_required_coverage_fails_closed(self) -> None:
        manifest = copy.deepcopy(self.verified["manifest"])
        manifest["cases"][0]["niche"] = "product"
        with self.assertRaisesRegex(EvaluationError, "coverage"):
            validate_manifest_data(manifest, ROOT, verify_files=False)

    def test_subjective_comparison_requires_two_distinct_blinded_reviews(self) -> None:
        with self.assertRaisesRegex(EvaluationError, "two distinct"):
            validate_human_review(True, {"schema_version": "f40-human-review.v1", "blinded": True, "reviews": [{"reviewer_id": "one", "completed_at": "2026-08-24T00:00:00Z"}]})
        status = validate_human_review(
            True,
            {"schema_version": "f40-human-review.v1", "blinded": True, "reviews": [
                {"reviewer_id": "one", "completed_at": "2026-08-24T00:00:00Z", "preference": "tie"},
                {"reviewer_id": "two", "completed_at": "2026-08-24T00:01:00Z", "preference": "challenger"},
            ]},
        )
        self.assertEqual(status["status"], "complete")

    def test_human_review_and_results_reject_unknown_schema_fields(self) -> None:
        with self.assertRaisesRegex(EvaluationError, "schema"):
            validate_human_review(True, {"schema_version": "wrong", "blinded": True, "reviews": [], "extra": "no"})
        champion = _minimal_result("A" * 64)
        challenger = _minimal_result("A" * 64)
        challenger["model_supplied_command"] = "never trust this"
        with self.assertRaisesRegex(EvaluationError, "schema"):
            compare_results(champion, challenger, subjective_change=False)

    def test_comparison_rejects_manifest_mismatch(self) -> None:
        champion = _minimal_result("A" * 64)
        challenger = _minimal_result("B" * 64)
        with self.assertRaisesRegex(EvaluationError, "same frozen manifest"):
            compare_results(champion, challenger, subjective_change=False)

    def test_objective_comparison_reports_slices_resources_and_cost(self) -> None:
        champion = _minimal_result("A" * 64)
        challenger = _minimal_result("A" * 64)
        report = compare_results(champion, challenger, subjective_change=False)
        self.assertEqual(report["promotion_gate"]["status"], "pass")
        self.assertEqual(report["human_review"]["status"], "not_required")
        self.assertIn("niche=product", report["slice_deltas"])
        self.assertIn("peak_memory_bytes", report["resource_delta"])
        self.assertIn("cost_usd", report["resource_delta"])


def _minimal_result(manifest_sha: str) -> dict:
    return {
        "schema_version": "f40-evaluation-result.v1",
        "run_id": "unit",
        "generated_at": "2026-08-24T00:00:00Z",
        "manifest_id": "unit-manifest",
        "manifest_version": "v1",
        "manifest_sha256": manifest_sha,
        "system_id": "probe.v1",
        "adapter": "ffprobe-ground-truth.v1",
        "environment": {},
        "aggregate": {"case_count": 1, "passed": 1, "failed": 0, "pass_rate": 1.0, "latency_ms": {"p50": 1.0, "p95": 1.0, "p99": 1.0}, "peak_memory_bytes": 10, "cost_usd": 0.0},
        "slices": {"niche=product": {"case_count": 1, "pass_rate": 1.0, "mean_latency_ms": 1.0}},
        "cases": [{"case_id": "one", "passed": True}],
        "failures": [],
    }


if __name__ == "__main__":
    unittest.main()
