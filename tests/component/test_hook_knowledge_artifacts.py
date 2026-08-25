from __future__ import annotations

import hashlib
import json
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[2]


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest().upper()


class HookKnowledgeArtifactTests(unittest.TestCase):
    def test_frozen_source_hashes_match_manifest(self) -> None:
        manifest_path = ROOT / "evals" / "manifests" / "hook_corpus_2026_v1.json"
        manifest = json.loads(manifest_path.read_text(encoding="utf-8"))
        for source in manifest["sources"]:
            path = ROOT / source["path"]
            self.assertTrue(path.is_file(), source["id"])
            self.assertEqual(sha256(path), source["sha256"], source["id"])

    def test_audit_matches_frozen_pack_claims_without_parity_errors(self) -> None:
        audit_path = ROOT / "data" / "hook-knowledge" / "v1" / "corpus_audit.json"
        audit = json.loads(audit_path.read_text(encoding="utf-8"))["large_corpus"]
        self.assertEqual(audit["record_count"], 200000)
        self.assertEqual(audit["category_count"], 25)
        self.assertEqual(audit["niche_count"], 237)
        self.assertEqual(audit["family_count"], 25)
        self.assertEqual(audit["csv_jsonl_parity_mismatch_count"], 0)

    def test_family_definitions_have_required_reasoning_fields(self) -> None:
        path = ROOT / "config" / "hook-family-reasoning-v1.json"
        families = json.loads(path.read_text(encoding="utf-8"))["families"]
        self.assertEqual(len(families), 25)
        self.assertEqual(len({family["name"] for family in families}), 25)
        for family in families:
            for field in ("core_logic", "best_when", "evidence_tags", "failure_modes"):
                self.assertTrue(family[field], f"{family['name']} missing {field}")

    def test_every_niche_has_reasoning_profile_without_raw_hook_copy(self) -> None:
        path = ROOT / "data" / "hook-knowledge" / "v1" / "niche_profiles.jsonl"
        profiles = [json.loads(line) for line in path.read_text(encoding="utf-8").splitlines()]
        self.assertEqual(len(profiles), 237)
        self.assertEqual(len({(row["category_id"], row["niche"]) for row in profiles}), 237)
        for profile in profiles:
            self.assertTrue(profile["reasoning_family_priorities"])
            self.assertNotIn("hook", profile)
            self.assertIn("usage_guardrail", profile)


if __name__ == "__main__":
    unittest.main()
