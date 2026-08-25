from __future__ import annotations

import sys
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[2]
for folder in (ROOT / "src", ROOT / "worker"):
    if str(folder) not in sys.path:
        sys.path.insert(0, str(folder))

from clip_saas.job_runtime import JobRuntimeError  # noqa: E402


class JobRuntimeWorkerComponentTests(unittest.TestCase):
    def test_worker_exposes_lease_guarded_runtime_operations(self) -> None:
        import takeclipps_worker as worker

        for name in ("claim_job", "advance_job", "complete_job", "handle_job_failure", "acknowledge_cancellation"):
            self.assertTrue(callable(getattr(worker, name, None)), name)

    def test_stale_lease_is_a_typed_failure(self) -> None:
        import takeclipps_worker as worker

        class Cursor:
            rowcount = 0

            def execute(self, *_args, **_kwargs):
                self.rowcount = 0

            def fetchone(self):
                return None

            def __enter__(self):
                return self

            def __exit__(self, *_args):
                return False

        class Connection:
            def ping(self, reconnect=True):
                return None

            def begin(self):
                return None

            def cursor(self):
                return Cursor()

            def rollback(self):
                return None

        with self.assertRaises(JobRuntimeError):
            worker.advance_job(Connection(), {"processing_job_id": 1, "lease_token": "stale", "type_key": "render"}, "probing")


if __name__ == "__main__":
    unittest.main()
