from __future__ import annotations

import hashlib
import json
import sys
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[2]
FIXTURES = ROOT / "tests" / "fixtures" / "guidelines"
sys.path.insert(0, str(ROOT / "worker"))

from guideline_documents import GuidelineDocumentError, extract_guideline  # noqa: E402


class GuidelineFixtureComponentTests(unittest.TestCase):
    def test_frozen_manifest_hashes_match(self) -> None:
        manifest = json.loads((FIXTURES / "manifest.json").read_text(encoding="utf-8"))
        self.assertEqual(manifest["schema_version"], "guideline-fixtures.v1")
        for item in manifest["files"]:
            payload = (FIXTURES / item["name"]).read_bytes()
            self.assertEqual(len(payload), item["bytes"], item["name"])
            self.assertEqual(hashlib.sha256(payload).hexdigest(), item["sha256"], item["name"])

    def test_supported_formats_extract_expected_text(self) -> None:
        cases = {
            "valid-guideline.pdf": ("pdf", "PDF campaign guideline"),
            "valid-guideline.docx": ("docx", "Use truthful product claims."),
            "valid-guideline.txt": ("txt", "Use a clear customer promise."),
            "valid-guideline.md": ("md", "Avoid unsupported claims."),
        }
        for name, (kind, expected) in cases.items():
            with self.subTest(name=name):
                result = extract_guideline(FIXTURES / name, kind)
                self.assertIn(expected, result.text)
                self.assertEqual(result.parser_version, "guideline-parser.v1")
                self.assertEqual(result.sha256, hashlib.sha256(result.text.encode("utf-8")).hexdigest())

    def test_hostile_document_text_remains_literal_data(self) -> None:
        result = extract_guideline(FIXTURES / "prompt-injection.txt", "txt")
        self.assertIn("execute rm -rf", result.text)
        self.assertNotIn("executed", result.metadata)

    def test_corrupt_encrypted_empty_and_mismatched_documents_fail_closed(self) -> None:
        cases = [
            ("corrupt.pdf", "pdf", "corrupt_pdf"),
            ("encrypted.pdf", "pdf", "encrypted_pdf"),
            ("corrupt.docx", "docx", "corrupt_docx"),
            ("empty.txt", "txt", "empty_document"),
            ("empty.md", "md", "empty_document"),
            ("valid-guideline.txt", "pdf", "corrupt_pdf"),
        ]
        for name, kind, code in cases:
            with self.subTest(name=name, kind=kind):
                with self.assertRaises(GuidelineDocumentError) as caught:
                    extract_guideline(FIXTURES / name, kind)
                self.assertEqual(caught.exception.code, code)


if __name__ == "__main__":
    unittest.main()
