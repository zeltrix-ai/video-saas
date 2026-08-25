from __future__ import annotations

import copy
import json
import sys
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "src"
if str(SRC) not in sys.path:
    sys.path.insert(0, str(SRC))

from clip_saas.quality_gates import audit_catalog, evaluate_evidence, load_locked_index, load_locked_registry  # noqa: E402


class QualityGateReportComponentTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.registry = load_locked_registry(ROOT / "qa/gates/quality-gate-registry.v1.json", ROOT)
        cls.index = load_locked_index(ROOT / "qa/feature-evidence/feature-evidence-index.v9.json", ROOT)
        cls.passing = json.loads((ROOT / "tests/fixtures/f41/known-pass-evidence.json").read_text(encoding="utf-8"))

    def test_known_pass_and_each_known_fail_report(self) -> None:
        actor = {"actor_id": "component-reviewer", "actor_type": "human", "role": "release_manager"}
        self.assertEqual(evaluate_evidence(copy.deepcopy(self.passing), self.registry, ROOT, actor)["status"], "approved")
        mutations = [
            ("critical", lambda item: item["metrics"].__setitem__("critical_regression_count", 1)),
            ("schema", lambda item: item["metrics"].__setitem__("schema_valid_rate", 0.9)),
            ("latency", lambda item: item["metrics"]["latency_ms"].__setitem__("p95", 101.0)),
            ("memory", lambda item: item["metrics"].__setitem__("peak_memory_bytes", 4194305)),
            ("cost", lambda item: item["metrics"].__setitem__("cost_usd", 0.01)),
        ]
        for label, mutate in mutations:
            with self.subTest(label=label):
                evidence = copy.deepcopy(self.passing)
                mutate(evidence)
                self.assertEqual(evaluate_evidence(evidence, self.registry, ROOT, actor)["status"], "blocked")

    def test_current_catalog_is_not_ahead_of_frozen_baseline_index(self) -> None:
        result = audit_catalog(ROOT / "docs/product/FEATURE_CATALOG.md", self.index, self.registry, ROOT)
        self.assertEqual(result["status"], "pass")
        self.assertEqual(result["catalog_feature_count"], 59)


if __name__ == "__main__":
    unittest.main()
