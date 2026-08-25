from __future__ import annotations

import json
import sys
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[2]
for folder in (ROOT / "src", ROOT / "worker"):
    if str(folder) not in sys.path:
        sys.path.insert(0, str(folder))

from clip_saas.job_runtime import JOB_POLICIES  # noqa: E402
from takeclipps_worker import connect  # noqa: E402


class JobPolicyDatabaseComponentTests(unittest.TestCase):
    def test_database_policy_snapshot_matches_worker_policy(self) -> None:
        connection = connect()
        try:
            with connection.cursor() as cursor:
                cursor.execute(
                    "SELECT jt.type_key,jsp.stage_key,jsp.stage_order,jsp.completed_progress_percent,jsp.retry_safe,"
                    "jsp.timeout_seconds,jsp.max_attempts,jsp.cancellation_mode,jsp.backoff_base_seconds,jsp.backoff_cap_seconds,jsp.resource_limits "
                    "FROM job_stage_policies jsp JOIN job_types jt ON jt.job_type_id=jsp.job_type_id "
                    "WHERE jsp.policy_version='job-policy.v1' ORDER BY jt.type_key,jsp.stage_order"
                )
                rows = cursor.fetchall()
        finally:
            connection.close()

        expected_count = sum(len(policy["stages"]) for policy in JOB_POLICIES.values())
        self.assertEqual(len(rows), expected_count)
        by_type: dict[str, list[dict]] = {}
        for row in rows:
            by_type.setdefault(row["type_key"], []).append(row)
        for job_type, policy in JOB_POLICIES.items():
            actual = by_type[job_type]
            self.assertEqual([row["stage_key"] for row in actual], [stage["stage"] for stage in policy["stages"]])
            for row, stage in zip(actual, policy["stages"], strict=True):
                self.assertEqual(float(row["completed_progress_percent"]), float(stage["progress"]))
                self.assertEqual(bool(row["retry_safe"]), bool(stage["retry_safe"]))
                self.assertEqual(int(row["timeout_seconds"]), int(stage["timeout_seconds"]))
                self.assertEqual(int(row["max_attempts"]), int(policy["max_attempts"]))
                self.assertEqual(row["cancellation_mode"], stage["cancellation"])
                self.assertEqual(int(row["backoff_base_seconds"]), int(policy["backoff_base_seconds"]))
                self.assertEqual(int(row["backoff_cap_seconds"]), int(policy["backoff_cap_seconds"]))
                self.assertEqual(json.loads(row["resource_limits"]), policy["resource_limits"])


if __name__ == "__main__":
    unittest.main()
