from __future__ import annotations

import hashlib
import re
import unicodedata
import zipfile
from dataclasses import dataclass
from datetime import datetime
from pathlib import Path
from xml.etree import ElementTree

from pypdf import PdfReader


PARSER_VERSION = "guideline-parser.v1"
MAX_EXTRACTED_CHARS = 2_000_000
MAX_PDF_PAGES = 100
MAX_DOCX_ENTRIES = 500
MAX_DOCX_UNCOMPRESSED_BYTES = 20 * 1024 * 1024
MAX_DOCX_XML_BYTES = 5 * 1024 * 1024


class GuidelineDocumentError(ValueError):
    def __init__(self, code: str, message: str):
        super().__init__(message)
        self.code = code


@dataclass(frozen=True)
class ExtractionResult:
    text: str
    sha256: str
    parser_version: str
    metadata: dict[str, int | str]


def normalize_extracted_text(text: str, max_chars: int = MAX_EXTRACTED_CHARS) -> str:
    normalized = unicodedata.normalize("NFC", text).replace("\r\n", "\n").replace("\r", "\n")
    normalized = "".join(character for character in normalized if character in "\n\t" or ord(character) >= 32)
    paragraphs: list[str] = []
    current: list[str] = []
    for raw_line in normalized.split("\n"):
        line = re.sub(r"[\t ]+", " ", raw_line).strip()
        if line:
            current.append(line)
        elif current:
            paragraphs.append("\n".join(current))
            current = []
    if current:
        paragraphs.append("\n".join(current))
    result = "\n\n".join(paragraphs).strip()
    if not result:
        raise GuidelineDocumentError("empty_document", "Document contains no readable text.")
    if len(result) > max_chars:
        raise GuidelineDocumentError("extracted_text_too_large", "Extracted text exceeds the deterministic text limit.")
    return result


def selectable_status(status: str) -> bool:
    return status in {"draft", "current"}


def should_reclaim(status: str, lease_expires_at: datetime | None, *, attempts: int, max_attempts: int, now: datetime) -> bool:
    return status == "running" and lease_expires_at is not None and lease_expires_at <= now and attempts < max_attempts


def _result(text: str, metadata: dict[str, int | str]) -> ExtractionResult:
    normalized = normalize_extracted_text(text)
    return ExtractionResult(normalized, hashlib.sha256(normalized.encode("utf-8")).hexdigest(), PARSER_VERSION, metadata)


def _extract_plain(path: Path, document_type: str) -> ExtractionResult:
    try:
        payload = path.read_bytes()
        if b"\x00" in payload:
            raise UnicodeDecodeError("utf-8", payload, 0, 1, "NUL byte")
        text = payload.decode("utf-8-sig")
    except UnicodeDecodeError as exception:
        raise GuidelineDocumentError("unreadable_text", "Text document must be valid UTF-8.") from exception
    return _result(text, {"document_type": document_type, "bytes_read": len(payload)})


def _extract_pdf(path: Path) -> ExtractionResult:
    try:
        if not path.read_bytes()[:5] == b"%PDF-":
            raise GuidelineDocumentError("corrupt_pdf", "PDF signature is invalid.")
        reader = PdfReader(path, strict=True)
        if reader.is_encrypted:
            raise GuidelineDocumentError("encrypted_pdf", "Encrypted PDFs are not supported. Upload an unlocked copy.")
        if len(reader.pages) > MAX_PDF_PAGES:
            raise GuidelineDocumentError("pdf_page_limit", f"PDF exceeds the {MAX_PDF_PAGES}-page MVP limit.")
        text = "\n\n".join((page.extract_text() or "") for page in reader.pages)
    except GuidelineDocumentError:
        raise
    except Exception as exception:
        raise GuidelineDocumentError("corrupt_pdf", "PDF could not be read safely.") from exception
    return _result(text, {"document_type": "pdf", "page_count": len(reader.pages)})


def _extract_docx(path: Path) -> ExtractionResult:
    try:
        if not zipfile.is_zipfile(path):
            raise GuidelineDocumentError("corrupt_docx", "DOCX is not a valid Office archive.")
        with zipfile.ZipFile(path) as archive:
            entries = archive.infolist()
            if len(entries) > MAX_DOCX_ENTRIES:
                raise GuidelineDocumentError("docx_entry_limit", "DOCX contains too many archive entries.")
            total_size = sum(entry.file_size for entry in entries)
            if total_size > MAX_DOCX_UNCOMPRESSED_BYTES:
                raise GuidelineDocumentError("docx_expansion_limit", "DOCX expands beyond the safe processing limit.")
            if any(entry.flag_bits & 0x1 for entry in entries):
                raise GuidelineDocumentError("encrypted_docx", "Encrypted DOCX files are not supported.")
            names = {entry.filename for entry in entries}
            if "word/document.xml" not in names:
                raise GuidelineDocumentError("corrupt_docx", "DOCX has no readable main document.")
            xml_payload = archive.read("word/document.xml")
            if len(xml_payload) > MAX_DOCX_XML_BYTES or b"<!DOCTYPE" in xml_payload.upper() or b"<!ENTITY" in xml_payload.upper():
                raise GuidelineDocumentError("unsafe_docx_xml", "DOCX XML is outside safe parser limits.")
    except GuidelineDocumentError:
        raise
    except (OSError, zipfile.BadZipFile, KeyError) as exception:
        raise GuidelineDocumentError("corrupt_docx", "DOCX could not be read safely.") from exception
    try:
        root = ElementTree.fromstring(xml_payload)
    except ElementTree.ParseError as exception:
        raise GuidelineDocumentError("corrupt_docx", "DOCX XML is malformed.") from exception
    namespace = "{http://schemas.openxmlformats.org/wordprocessingml/2006/main}"
    paragraphs: list[str] = []
    for paragraph in root.iter(namespace + "p"):
        text = "".join(node.text or "" for node in paragraph.iter(namespace + "t")).strip()
        if text:
            paragraphs.append(text)
    return _result("\n\n".join(paragraphs), {"document_type": "docx", "entry_count": len(entries), "uncompressed_bytes": total_size})


def extract_guideline(path: Path, document_type: str) -> ExtractionResult:
    trusted_path = Path(path)
    if not trusted_path.is_file():
        raise GuidelineDocumentError("source_missing", "Guideline source file is missing.")
    if document_type == "pdf":
        return _extract_pdf(trusted_path)
    if document_type == "docx":
        return _extract_docx(trusted_path)
    if document_type in {"txt", "md"}:
        return _extract_plain(trusted_path, document_type)
    raise GuidelineDocumentError("unsupported_document_type", "Document type is not supported.")


def extract_pasted_text(text: str) -> ExtractionResult:
    return _result(text, {"document_type": "pasted_text", "bytes_read": len(text.encode("utf-8"))})
