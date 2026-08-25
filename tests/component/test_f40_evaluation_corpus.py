from __future__ import annotations

import sys
import tempfile
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "src"
if str(SRC) not in sys.path:
    sys.path.insert(0, str(SRC))

from clip_saas.evaluation import compare_results, execute_probe_evaluation, load_frozen_manifest  # noqa: E402


MANIFEST = ROOT / "evals" / "manifests" / "f40-multi-niche-v1.json"
FFPROBE = ROOT / "tools" / "ffmpeg" / "bin" / "ffprobe.exe"


class FrozenEvaluationCorpusComponentTests(unittest.TestCase):
    def test_all_frozen_files_hash_and_media_probes_match(self) -> None:
        verified = load_frozen_manifest(MANIFEST, ROOT, ffprobe_path=FFPROBE, probe_media=True)
        self.assertEqual(len(verified["cases"]), 6)
        self.assertTrue(all(case["probe_passed"] for case in verified["cases"]))
        self.assertEqual({case["split"] for case in verified["cases"]}, {"train", "validation", "test"})

    def test_real_probe_runs_repeat_manifest_identity_and_compare(self) -> None:
        with tempfile.TemporaryDirectory() as temp:
            first = execute_probe_evaluation(MANIFEST, ROOT, Path(temp) / "first.json", "probe-champion.v1", FFPROBE)
            second = execute_probe_evaluation(MANIFEST, ROOT, Path(temp) / "second.json", "probe-challenger.v1", FFPROBE)
            self.assertEqual(first["adapter"], "pyav-libav-ground-truth.v2")
            self.assertEqual(first["environment"]["pyav"], "18.1.0")
            self.assertEqual(first["manifest_sha256"], second["manifest_sha256"])
            self.assertEqual(first["aggregate"]["passed"], 6)
            self.assertEqual(second["aggregate"]["failed"], 0)
            report = compare_results(first, second, subjective_change=False)
            self.assertEqual(report["promotion_gate"]["status"], "pass")
            self.assertGreaterEqual(len(report["slice_deltas"]), 9)


if __name__ == "__main__":
    unittest.main()
