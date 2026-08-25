from __future__ import annotations

import json
import sys
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "src"))

from clip_saas.specialist_pipeline import PipelineBlocked, SpecialistPipeline  # noqa: E402


class SpecialistPipelineComponentTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.fixture = json.loads((ROOT / "tests/fixtures/f38/pipeline-cases.v1.json").read_text(encoding="utf-8"))

    @staticmethod
    def adapter(stage: str, calls: list[str]):
        def run(inputs, context):
            calls.append(stage)
            return {
                "adapter": "component-fake.v1",
                "stage_key": stage,
                "context_video_id": context["video_id"],
                "received_evidence": sorted(inputs["evidence"]),
            }
        return run

    def test_typed_fakes_execute_in_contract_order_and_cache_exactly(self) -> None:
        calls: list[str] = []
        cache: dict[str, dict] = {}
        required = self.fixture["required_stages"]
        adapters = {stage: self.adapter(stage, calls) for stage in required}
        first = SpecialistPipeline(adapters=adapters, cache=cache).run(self.fixture["source"])
        second = SpecialistPipeline(adapters=adapters, cache=cache).run(self.fixture["source"])
        self.assertEqual(calls, required)
        self.assertEqual(first["status"], "succeeded")
        self.assertTrue(all(item["status"] == "cached" for item in second["stages"].values()))

    def test_cache_never_crosses_video_or_workspace_context(self) -> None:
        calls: list[str] = []
        cache: dict[str, dict] = {}
        adapters = {stage: self.adapter(stage, calls) for stage in self.fixture["required_stages"]}
        SpecialistPipeline(adapters=adapters, cache=cache).run(self.fixture["source"])
        other_video = self.fixture["source"] | {"video_id": self.fixture["source"]["video_id"] + 1}
        SpecialistPipeline(adapters=adapters, cache=cache).run(other_video)
        other_workspace = self.fixture["source"] | {"workspace_id": self.fixture["source"]["workspace_id"] + 1}
        SpecialistPipeline(adapters=adapters, cache=cache).run(other_workspace)
        self.assertEqual(len(calls), len(self.fixture["required_stages"]) * 3)

    def test_compatible_release_snapshots_reuse_the_same_manifest_cache(self) -> None:
        cache: dict[str, dict] = {}
        calls: list[str] = []
        adapters = {stage: self.adapter(stage, calls) for stage in self.fixture["required_stages"]}
        first_context = self.fixture["source"] | {"release_manifest_checksum": "b" * 64}
        second_context = first_context | {"release_snapshot_id": first_context["release_snapshot_id"] + 1}
        SpecialistPipeline(adapters=adapters, cache=cache).run(first_context)
        reused = SpecialistPipeline(adapters=adapters, cache=cache).run(second_context)
        self.assertTrue(all(stage["status"] == "cached" for stage in reused["stages"].values()))
        self.assertTrue(all(stage["context"]["release_snapshot_id"] == second_context["release_snapshot_id"] for stage in reused["stages"].values()))

    def test_required_failure_blocks_every_downstream_adapter(self) -> None:
        calls: list[str] = []
        adapters = {stage: self.adapter(stage, calls) for stage in self.fixture["required_stages"]}
        with self.assertRaises(PipelineBlocked):
            SpecialistPipeline(adapters=adapters, failures={"transcription": "fixture_decoder_error"}).run(self.fixture["source"])
        self.assertEqual(calls, ["media_probe", "preprocessing"])

    def test_optional_failure_is_visible_and_never_fabricated_complete(self) -> None:
        result = SpecialistPipeline(failures={"speaker_diarization": "fixture_unavailable"}).run(self.fixture["source"])
        failed = result["stages"]["speaker_diarization"]
        self.assertEqual(result["evidence_status"], "partial")
        self.assertEqual(failed["output"], None)
        self.assertEqual(failed["failure"]["required"], False)
        self.assertEqual(failed["failure"]["policy"], "continue_unavailable")


if __name__ == "__main__":
    unittest.main()
