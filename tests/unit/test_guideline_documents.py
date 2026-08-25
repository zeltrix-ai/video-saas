from __future__ import annotations

import sys
import unittest
from datetime import datetime, timezone
from pathlib import Path


sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "worker"))

from guideline_documents import (  # noqa: E402
    GuidelineDocumentError,
    normalize_extracted_text,
    selectable_status,
    should_reclaim,
)


class GuidelineDocumentUnitTests(unittest.TestCase):
    def test_normalization_is_deterministic_and_preserves_paragraphs(self) -> None:
        self.assertEqual(
            normalize_extracted_text("  Campaign\r\n\r\n  Keep   claims\tgrounded.  "),
            "Campaign\n\nKeep claims grounded.",
        )

    def test_normalization_rejects_empty_text(self) -> None:
        with self.assertRaisesRegex(GuidelineDocumentError, "no readable text"):
            normalize_extracted_text(" \n\t\r")

    def test_normalization_rejects_extracted_text_over_limit(self) -> None:
        with self.assertRaisesRegex(GuidelineDocumentError, "text limit"):
            normalize_extracted_text("x" * 21, max_chars=20)

    def test_only_successful_source_states_are_selectable(self) -> None:
        self.assertTrue(selectable_status("draft"))
        self.assertTrue(selectable_status("current"))
        for status in ("queued", "processing", "failed"):
            self.assertFalse(selectable_status(status))

    def test_expired_running_document_job_is_reclaimable_below_limit(self) -> None:
        now = datetime(2026, 8, 24, 0, 0, tzinfo=timezone.utc)
        expired = datetime(2026, 8, 23, 23, 59, tzinfo=timezone.utc)
        self.assertTrue(should_reclaim("running", expired, attempts=1, max_attempts=3, now=now))
        self.assertFalse(should_reclaim("running", expired, attempts=3, max_attempts=3, now=now))
        self.assertFalse(should_reclaim("succeeded", expired, attempts=1, max_attempts=3, now=now))


if __name__ == "__main__":
    unittest.main()
