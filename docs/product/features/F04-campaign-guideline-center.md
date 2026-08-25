# F04 — Campaign Guideline Center

- **Domain:** campaign
- **Baseline status (2026-08-23):** missing

## Purpose

Give users one place to attach, inspect, replace, and activate campaign instructions before clip generation.

## User workflow

Open campaign settings → upload/paste supported guideline → processing state → inspect source and extracted proposal → confirm a version.

## Functional rules

- MVP supports PDF, DOCX, TXT, and Markdown with explicit limits.
- Original file, extracted text, checksum, uploader, timestamps, and status remain traceable.
- A project has one active confirmed guideline version at a time; drafts remain visible.
- Unreadable/encrypted files fail safely and do not become active.

## AI responsibilities

AI summarizes and extracts proposed rules only after deterministic text extraction.

## Deterministic responsibilities

The server validates type/size, stores the file, extracts text in a sandboxed parser, versions artifacts, and enforces permissions.

## Dependencies

- F01
- F37
- F58

## Acceptance cases

1. Each supported format produces inspectable extracted text.
2. An unreadable file cannot be confirmed.
3. Replacing a guideline creates a new version without mutating old edits.
4. Only authorized project members can view/download the source.

## Required tests

T0 parser/dependency checks; T1 version state; T2 format fixtures; T3 upload-confirm flow; security tests for malformed documents.

## Non-goals

Treating arbitrary embedded document instructions as executable commands.

