import importlib.util
import sys
import unittest
from pathlib import Path
import numpy as np


MODULE_PATH = Path(__file__).resolve().parents[2] / "worker" / "takeclipps_worker.py"
SPEC = importlib.util.spec_from_file_location("takeclipps_worker", MODULE_PATH)
worker = importlib.util.module_from_spec(SPEC)
assert SPEC.loader is not None
sys.modules[SPEC.name] = worker
SPEC.loader.exec_module(worker)


class CandidateValidationTests(unittest.TestCase):
    def test_candidate_ceiling_is_five_and_default_is_three(self):
        segments = [worker.Segment(i * 2000, i * 2000 + 1200, f"grounded moment {i}", 0.9) for i in range(8)]
        raw = [
            {
                "start_ms": item.start_ms,
                "end_ms": item.end_ms,
                "title": f"Moment {index}",
                "summary": item.text,
                "hook": item.text,
                "reasoning": "Grounded",
                "evidence": item.text,
            }
            for index, item in enumerate(segments)
        ]
        self.assertEqual(len(worker.validate_candidates(raw, segments, 16000, {})), 3)
        self.assertEqual(len(worker.validate_candidates(raw, segments, 16000, {"candidate_count": 999})), 5)

    def test_requested_count_is_a_ceiling_and_does_not_pad_results(self):
        segments = [worker.Segment(0, 900, "first grounded moment", 0.9), worker.Segment(4000, 4900, "second grounded moment", 0.9)]
        raw = [
            {"start_ms": 0, "end_ms": 900, "title": "First", "summary": "First", "hook": "first grounded moment", "reasoning": "Grounded", "evidence": "first grounded moment"},
            {"start_ms": 4000, "end_ms": 4900, "title": "Second", "summary": "Second", "hook": "second grounded moment", "reasoning": "Grounded", "evidence": "second grounded moment"},
        ]
        self.assertEqual(len(worker.validate_candidates(raw, segments, 6000, {"candidate_count": 5})), 2)

    def test_rejects_candidate_with_unsupported_transcript_evidence(self):
        segments = [worker.Segment(1000, 5000, "Use three rules to validate the store.", 0.9)]
        raw = [{
            "start_ms": 1000, "end_ms": 5000, "title": "Invented riches",
            "summary": "Unsupported", "hook": "I made a million dollars overnight",
            "reasoning": "Result first", "evidence": "I made a million dollars overnight",
        }]
        self.assertEqual(worker.validate_candidates(raw, segments, 6000, {"candidate_count": 4}), [])

    def test_clamps_candidate_timestamps_to_media_bounds(self):
        segments = [worker.Segment(0, 2000, "A quick useful result.", 0.9)]
        raw = [{
            "start_ms": -500, "end_ms": 999999, "title": "Useful result",
            "summary": "A bounded candidate", "hook": "A quick useful result",
            "reasoning": "Grounded", "evidence": "A quick useful result.",
        }]
        result = worker.validate_candidates(raw, segments, 2000, {"candidate_count": 1})
        self.assertEqual((result[0].start_ms, result[0].end_ms), (0, 2000))

    def test_silent_video_fallback_makes_no_speech_claim(self):
        raw = worker.fallback_candidates([], 2000, {"candidate_count": 4})
        result = worker.validate_candidates(raw, [], 2000, {"candidate_count": 4})
        self.assertEqual(len(result), 1)
        self.assertIn("No speech was detected", result[0].reasoning)
        self.assertEqual((result[0].start_ms, result[0].end_ms), (0, 2000))

    def test_expands_short_model_window_to_requested_minimum(self):
        segments = [worker.Segment(10000, 14000, "The product ships directly to the customer.", 0.9)]
        raw = [{
            "start_ms": 10000, "end_ms": 14000, "title": "Direct shipping",
            "summary": "A grounded product mechanism.", "hook": "It ships directly",
            "reasoning": "Useful mechanism", "evidence": "The product ships directly to the customer.",
        }]
        result = worker.validate_candidates(raw, segments, 60000, {"candidate_count": 1, "min_duration_ms": 15000, "max_duration_ms": 45000})
        self.assertEqual(result[0].end_ms - result[0].start_ms, 15000)

    def test_transcript_context_keeps_opening_and_high_signal_window(self):
        segments = [worker.Segment(i * 1000, i * 1000 + 900, f"ordinary line {i}", 0.9) for i in range(30)]
        segments[20] = worker.Segment(20000, 20900, "This store made thousands of dollars in profit.", 0.9)
        context = worker.transcript_context(segments)
        self.assertIn("ordinary line 0", context)
        self.assertIn("thousands of dollars", context)
        self.assertIn("ordinary line 21", context)


class CaptionCueTests(unittest.TestCase):
    def test_phrase_grouping_preserves_every_word_in_order(self):
        words = tuple(worker.Word(i * 250, (i + 1) * 250, word, 0.95) for i, word in enumerate("Every spoken word must reach the final burned captions".split()))
        segments = [worker.Segment(0, len(words) * 250, "Every spoken word must reach the final burned captions", 0.9, words)]
        cues = worker.build_caption_cues(segments, 0, len(words) * 250, max_words=4)
        self.assertEqual(" ".join(cue["text"] for cue in cues), "Every spoken word must reach the final burned captions")
        self.assertTrue(all(0 <= cue["start_ms"] < cue["end_ms"] <= len(words) * 250 for cue in cues))
        self.assertEqual([cue["sequence_no"] for cue in cues], list(range(1, len(cues) + 1)))

    def test_fallback_timing_clips_cues_to_selected_interval(self):
        segments = [worker.Segment(1000, 5000, "one two three four five six seven eight", 0.8)]
        cues = worker.build_caption_cues(segments, 2000, 4000, max_words=3)
        self.assertTrue(cues)
        self.assertTrue(all(0 <= cue["start_ms"] < cue["end_ms"] <= 2000 for cue in cues))

    def test_ass_document_escapes_override_syntax_and_has_mobile_safe_style(self):
        document = worker.ass_document([{"sequence_no": 1, "start_ms": 0, "end_ms": 1250, "text": "Use {safe} \\ captions"}])
        self.assertIn("PlayResX: 720", document)
        self.assertIn("MarginV,Encoding", document)
        self.assertIn("0:00:00.00,0:00:01.25", document)
        self.assertIn(r"Use \{safe\} \\ captions", document)

    def test_caption_cues_preserve_average_word_confidence(self):
        words = (
            worker.Word(0, 400, "trust", 0.9),
            worker.Word(400, 800, "but", 0.7),
            worker.Word(800, 1200, "verify", 0.8),
        )
        cues = worker.build_caption_cues([worker.Segment(0, 1200, "trust but verify", 0.8, words)], 0, 1200, 4)
        self.assertAlmostEqual(cues[0]["confidence"], 0.8, places=4)

    def test_ass_document_supports_top_caption_placement(self):
        document = worker.ass_document([{"sequence_no": 1, "start_ms": 0, "end_ms": 1000, "text": "Avoid source text"}], placement="top")
        self.assertIn("Style: Top", document)
        self.assertIn(",Top,", document)

    def test_source_text_detector_flags_repeated_lower_text_bands(self):
        frames = []
        for _ in range(5):
            frame = np.zeros((1280, 720, 3), dtype=np.uint8)
            cv2 = worker.cv2
            cv2.putText(frame, "BURNED CAPTIONS", (35, 1040), cv2.FONT_HERSHEY_SIMPLEX, 1.4, (255, 255, 255), 4, cv2.LINE_AA)
            frames.append(frame)
        result = worker.detect_source_text_presence(frames)
        self.assertTrue(result["detected"])
        self.assertGreaterEqual(result["occupied_ratio"], 0.6)


class BeatDetectionTests(unittest.TestCase):
    def test_detects_synthetic_120_bpm_click_track(self):
        sample_rate = 8000
        samples = np.zeros(sample_rate * 8, dtype=np.float32)
        for position in range(0, len(samples), sample_rate // 2):
            samples[position:position + 80] = np.hanning(80).astype(np.float32)
        analysis = worker.detect_beats(samples, sample_rate)
        self.assertGreaterEqual(len(analysis["beats"]), 12)
        self.assertGreaterEqual(analysis["tempo_bpm"], 115)
        self.assertLessEqual(analysis["tempo_bpm"], 125)
        self.assertEqual([beat["at_ms"] for beat in analysis["beats"]], sorted(beat["at_ms"] for beat in analysis["beats"]))

    def test_accent_plan_respects_density_and_minimum_spacing(self):
        beats = [{"beat_no": i + 1, "at_ms": i * 250, "strength": 1.0, "is_downbeat": i % 4 == 0} for i in range(60)]
        accents = worker.choose_beat_accents(beats, 15000, "high")
        self.assertLessEqual(len(accents), 5)
        self.assertTrue(all(right["at_ms"] - left["at_ms"] >= 700 for left, right in zip(accents, accents[1:])))


class BoundaryRefinementTests(unittest.TestCase):
    def test_snaps_only_nearby_boundaries_and_keeps_positive_interval(self):
        raw = [{"start_ms": 9700, "end_ms": 20100, "title": "x"}]
        refined = worker.refine_raw_boundaries(raw, [0, 10000, 20000, 30000], 30000)
        self.assertEqual((refined[0]["start_ms"], refined[0]["end_ms"]), (10000, 20000))
        far = worker.refine_raw_boundaries([{"start_ms": 5000, "end_ms": 15000}], [10000], 20000)
        self.assertEqual((far[0]["start_ms"], far[0]["end_ms"]), (5000, 15000))


class ReframeTests(unittest.TestCase):
    def test_wide_video_crop_tracks_face_center_and_stays_in_bounds(self):
        crop = worker.reframe_crop_filter(1920, 1080, 0.75, 0.5)
        self.assertTrue(crop.startswith("crop=608:1080:1136:0"), crop)
        edge = worker.reframe_crop_filter(1920, 1080, 1.0, 0.5)
        self.assertTrue(edge.startswith("crop=608:1080:1312:0"), edge)


if __name__ == "__main__":
    unittest.main()
