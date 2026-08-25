from __future__ import annotations

import json
import sys
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "src"
if str(SRC) not in sys.path:
    sys.path.insert(0, str(SRC))

from clip_saas.job_runtime import (  # noqa: E402
    JobRuntimeError,
    backoff_seconds,
    build_checkpoint,
    policy_for,
    recovery_route,
    validate_progress,
    validate_transition,
)


class JobRuntimeUnitTests(unittest.TestCase):
    def test_every_supported_stage_has_complete_policy(self) -> None:
        for job_type in ("generate", "render", "guideline_extract"):
            policy = policy_for(job_type)
            self.assertGreaterEqual(policy["max_attempts"], 1)
            self.assertGreater(policy["resource_limits"]["wall_seconds"], 0)
            self.assertIn(policy["cancellation_mode"], {"cooperative", "before_start_only"})
            self.assertGreater(len(policy["stages"]), 1)
            for stage in policy["stages"]:
                self.assertEqual(
                    set(stage),
                    {"stage", "progress", "retry_safe", "checkpoint", "timeout_seconds", "cancellation"},
                )

    def test_transitions_are_allowlisted_and_terminal_is_final(self) -> None:
        validate_transition("queued", "running")
        validate_transition("running", "succeeded")
        with self.assertRaises(JobRuntimeError):
            validate_transition("succeeded", "running")
        with self.assertRaises(JobRuntimeError):
            validate_transition("queued", "succeeded")

    def test_progress_is_monotonic_and_bounded(self) -> None:
        self.assertEqual(validate_progress(20, 20), 20)
        self.assertEqual(validate_progress(20, 45.5), 45.5)
        with self.assertRaises(JobRuntimeError):
            validate_progress(20, 19.99)
        with self.assertRaises(JobRuntimeError):
            validate_progress(20, 101)

    def test_backoff_is_deterministic_and_capped(self) -> None:
        self.assertEqual([backoff_seconds(n, 5, 60) for n in range(1, 7)], [5, 10, 20, 40, 60, 60])

    def test_checkpoint_is_versioned_bounded_and_json_safe(self) -> None:
        checkpoint = build_checkpoint("transcribing", {"transcript_id": 12})
        self.assertEqual(checkpoint["schema_version"], "job-checkpoint.v1")
        self.assertEqual(checkpoint["completed_stage"], "transcribing")
        json.dumps(checkpoint)
        with self.assertRaises(JobRuntimeError):
            build_checkpoint("rendering", {"bad": object()})

    def test_recovery_routes_retry_cancel_and_exhaustion(self) -> None:
        fixture = json.loads((ROOT / "tests/fixtures/f58/job-runtime-cases.v1.json").read_text(encoding="utf-8"))
        routes = {
            item["case_id"]: recovery_route(
                status=item["status"],
                attempt=item["attempt"],
                max_attempts=item["max_attempts"],
                retry_safe=policy_for(item["job_type"], item["stage"])["retry_safe"],
                cancel_requested=item["expected_route"] == "cancelled",
            )
            for item in fixture["cases"]
        }
        for item in fixture["cases"]:
            self.assertEqual(routes[item["case_id"]], item["expected_route"])


if __name__ == "__main__":
    unittest.main()
