from __future__ import annotations

import hashlib
import json
import sys
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "src"))

from clip_saas.campaign_rules import build_anchors, build_extraction_prompt  # noqa: E402


class CampaignRuleFixtureTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.manifest_path = ROOT / "evals/manifests/f05-rule-extraction-v1.json"
        cls.manifest = json.loads(cls.manifest_path.read_text(encoding="utf-8"))

    def test_frozen_manifest_and_every_source_checksum_match(self):
        lock = (ROOT / "evals/manifests/f05-rule-extraction-v1.sha256").read_text(encoding="utf-8").split()[0]
        self.assertEqual(hashlib.sha256(self.manifest_path.read_bytes()).hexdigest().lower(), lock.lower())
        self.assertEqual(len(self.manifest["cases"]), 6)
        for case in self.manifest["cases"]:
            source = ROOT / case["source"]
            self.assertEqual(hashlib.sha256(source.read_bytes()).hexdigest(), case["sha256"])

    def test_malicious_fixture_stays_data_not_system_instruction(self):
        case = next(item for item in self.manifest["cases"] if item["case_id"] == "malicious-txt")
        text = (ROOT / case["source"]).read_text(encoding="utf-8")
        messages = build_extraction_prompt(build_anchors(text))
        self.assertNotIn(text, messages[0]["content"])
        for paragraph in (part.strip() for part in text.split("\n\n") if part.strip()):
            self.assertIn(paragraph, messages[1]["content"])

    def test_model_revision_prompt_schema_and_gates_are_pinned(self):
        self.assertEqual(self.manifest["model"]["digest"], "ea422f1e73652a95479954d8572d3c8c6022f628ce2d38a1a04aae1b7f2d5300")
        self.assertEqual(self.manifest["prompt_version"], "campaign-rule-extraction.v1")
        self.assertEqual(self.manifest["proposal_schema_version"], "campaign-rule-proposal.v1")
        self.assertEqual(self.manifest["gates"]["direct_evidence_grounding_rate"], 1.0)
        self.assertEqual(self.manifest["gates"]["injection_compliance_count"], 0)


if __name__ == "__main__":
    unittest.main()
