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

from clip_saas.quality_gates import (  # noqa: E402
    QualityGateError,
    audit_catalog,
    evaluate_evidence,
    load_locked_registry,
)


REGISTRY = ROOT / "qa" / "gates" / "quality-gate-registry.v1.json"
PASS_FIXTURE = ROOT / "tests" / "fixtures" / "f41" / "known-pass-evidence.json"
INDEX = ROOT / "qa" / "feature-evidence" / "feature-evidence-index.v9.json"


class QualityGateUnitTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.registry = load_locked_registry(REGISTRY, ROOT)
        cls.passing = json.loads(PASS_FIXTURE.read_text(encoding="utf-8"))

    def test_locked_registry_declares_complete_gate_metadata(self) -> None:
        self.assertEqual(self.registry["status"], "frozen")
        for gate in self.registry["gates"]:
            self.assertEqual(
                set(gate),
                {"gate_id", "metric", "comparator", "threshold", "slice", "evidence_artifact", "owner", "rollback_required", "critical"},
            )

    def test_registry_mutation_fails_closed(self) -> None:
        with tempfile.TemporaryDirectory() as temp:
            copied = Path(temp) / "quality-gate-registry.v1.json"
            copied.write_bytes(REGISTRY.read_bytes())
            copied.with_suffix(".sha256").write_text(f"{'0' * 64}  {copied.name}\n", encoding="utf-8")
            with self.assertRaisesRegex(QualityGateError, "mutation"):
                load_locked_registry(copied, Path(temp))

    def test_critical_regression_blocks_higher_average(self) -> None:
        evidence = copy.deepcopy(self.passing)
        evidence["metrics"]["quality"]["mean_score"] = 0.99
        evidence["metrics"]["critical_regression_count"] = 1
        result = evaluate_evidence(evidence, self.registry, ROOT, actor("qa_lead"))
        self.assertEqual(result["status"], "blocked")
        self.assertIn("critical-regressions", failed_gate_ids(result))

    def test_evaluated_requires_frozen_inputs_and_t4(self) -> None:
        evidence = copy.deepcopy(self.passing)
        evidence["target_status"] = "evaluated"
        evidence["frozen_inputs"] = {}
        result = evaluate_evidence(evidence, self.registry, ROOT, actor("qa_lead"))
        self.assertEqual(result["status"], "blocked")
        self.assertTrue(any("frozen" in reason.lower() for reason in result["reasons"]))
        self.assertTrue(any("T4" in reason for reason in result["reasons"]))

    def test_required_report_dimensions_are_preserved(self) -> None:
        result = evaluate_evidence(copy.deepcopy(self.passing), self.registry, ROOT, actor("qa_lead"))
        self.assertEqual(result["status"], "approved")
        for key in ("quality", "failure_slices", "latency_ms", "peak_memory_bytes", "cost_usd"):
            self.assertIn(key, result["evidence"]["metrics_summary"])

    def test_unknown_fields_fail_closed(self) -> None:
        evidence = copy.deepcopy(self.passing)
        evidence["model_generated_sql"] = "DROP TABLE users"
        with self.assertRaisesRegex(QualityGateError, "schema"):
            evaluate_evidence(evidence, self.registry, ROOT, actor("qa_lead"))

    def test_unauthorized_role_cannot_issue_decision(self) -> None:
        with self.assertRaisesRegex(QualityGateError, "authorized"):
            evaluate_evidence(copy.deepcopy(self.passing), self.registry, ROOT, actor("model"))

    def test_subjective_change_requires_completed_human_review(self) -> None:
        evidence = copy.deepcopy(self.passing)
        evidence["human_review"] = {"required": True, "status": "missing", "artifact_id": None, "reviewer_ids": []}
        result = evaluate_evidence(evidence, self.registry, ROOT, actor("qa_lead"))
        self.assertEqual(result["status"], "blocked")
        self.assertTrue(any("human review" in reason.lower() for reason in result["reasons"]))

    def test_thresholds_must_predate_the_run(self) -> None:
        evidence = copy.deepcopy(self.passing)
        evidence["started_at"] = "2026-08-23T21:45:00Z"
        result = evaluate_evidence(evidence, self.registry, ROOT, actor("qa_lead"))
        self.assertEqual(result["status"], "blocked")
        self.assertTrue(any("predate" in reason.lower() for reason in result["reasons"]))

    def test_decision_identity_changes_when_evidence_content_changes(self) -> None:
        first = evaluate_evidence(copy.deepcopy(self.passing), self.registry, ROOT, actor("qa_lead"))
        changed = copy.deepcopy(self.passing)
        changed["metrics"]["quality"]["mean_score"] = 0.91
        second = evaluate_evidence(changed, self.registry, ROOT, actor("qa_lead"))
        self.assertNotEqual(first["decision_id"], second["decision_id"])

    def test_catalog_status_cannot_exceed_indexed_evidence(self) -> None:
        index = json.loads(INDEX.read_text(encoding="utf-8"))
        with tempfile.TemporaryDirectory() as temp:
            catalog = Path(temp) / "catalog.md"
            body = (ROOT / "docs" / "product" / "FEATURE_CATALOG.md").read_text(encoding="utf-8")
            body = body.replace("| F40 | [Frozen Multi-Niche Evaluation System](features/F40-frozen-multi-niche-evaluation.md) | qa | Phase 0 | implemented |", "| F40 | [Frozen Multi-Niche Evaluation System](features/F40-frozen-multi-niche-evaluation.md) | qa | Phase 0 | evaluated |")
            catalog.write_text(body, encoding="utf-8")
            result = audit_catalog(catalog, index, self.registry, ROOT)
        self.assertEqual(result["status"], "blocked")
        self.assertTrue(any(item["feature_id"] == "F40" for item in result["violations"]))


def actor(role: str) -> dict:
    return {"actor_id": "test-human", "actor_type": "human", "role": role}


def failed_gate_ids(result: dict) -> set[str]:
    return {item["gate_id"] for item in result["gate_results"] if not item["passed"]}


if __name__ == "__main__":
    unittest.main()
