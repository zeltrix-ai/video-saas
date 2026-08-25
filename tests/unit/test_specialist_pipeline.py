import json
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "src"))

from clip_saas.specialist_pipeline import (PipelineBlocked, SpecialistPipeline, contracts, exact_cache_key)  # noqa: E402


class SpecialistPipelineTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.fixture = json.loads((ROOT / "tests/fixtures/f38/pipeline-cases.v1.json").read_text(encoding="utf-8"))

    def test_every_stage_contract_is_complete_and_ordered(self):
        registry = contracts()
        self.assertEqual(list(registry), self.fixture["required_stages"])
        self.assertEqual([item.sequence_no for item in registry.values()], list(range(1, 12)))

    def test_cache_identity_is_exact_and_context_scoped(self):
        source = self.fixture["source"]
        one = exact_cache_key(source, contracts()["media_probe"], {"input":"v1"})
        self.assertEqual(one, exact_cache_key(source, contracts()["media_probe"], {"input":"v1"}))
        self.assertNotEqual(one, exact_cache_key(source | self.fixture["changed_context"], contracts()["media_probe"], {"input":"v1"}))

    def test_optional_failure_is_visible_and_pipeline_continues_partial(self):
        pipeline = SpecialistPipeline(failures={self.fixture["optional_failure"]: "not_available"})
        result = pipeline.run(self.fixture["source"])
        failed = result["stages"][self.fixture["optional_failure"]]
        self.assertEqual(failed["status"], "failed")
        self.assertEqual(failed["evidence_status"], "unavailable")
        self.assertEqual(result["status"], "succeeded_partial")

    def test_required_failure_blocks_downstream(self):
        pipeline = SpecialistPipeline(failures={self.fixture["required_failure"]: "decoder_error"})
        with self.assertRaises(PipelineBlocked) as raised: pipeline.run(self.fixture["source"])
        self.assertEqual(raised.exception.stage_key, self.fixture["required_failure"])

    def test_cached_outputs_require_compatible_versions(self):
        shared_cache = {}
        first = SpecialistPipeline(cache=shared_cache).run(self.fixture["source"])
        second = SpecialistPipeline(cache=shared_cache).run(self.fixture["source"])
        self.assertTrue(any(stage["status"] == "cached" for stage in second["stages"].values()))
        changed = SpecialistPipeline(cache=shared_cache, component_overrides=self.fixture["changed_component"]).run(self.fixture["source"])
        self.assertNotEqual(first["stages"]["transcription"]["cache_key"], changed["stages"]["transcription"]["cache_key"])

    def test_every_output_preserves_lineage_and_truthful_evidence(self):
        result = SpecialistPipeline(failures={"speaker_diarization": "not_available"}).run(self.fixture["source"])
        for output in result["stages"].values():
            self.assertEqual(output["context"]["video_id"], self.fixture["source"]["video_id"])
            self.assertIn("component_version", output["component"])
            self.assertNotEqual(output["evidence_status"], "complete" if output["status"] == "failed" else "unavailable")


if __name__ == "__main__": unittest.main()
