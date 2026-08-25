# F50 — Multilingual Clipping System

- **Domain:** understanding
- **Baseline status (2026-08-23):** missing

## Purpose

Support transcription, understanding, discovery, captions, translation, and optional dubbing across explicitly supported languages.

## User workflow

Detect/choose source language → transcribe with word timing → Video Map/discovery in source or user language → caption/translate → optional approved dubbing → QA by language.

## Functional rules

- Supported capabilities are declared per language; no universal claim from one model.
- Original transcript, corrected transcript, translation, transliteration, captions, and dubbed script remain distinct/versioned.
- Code-switching and language confidence are represented.
- Translation preserves names, numbers, claims, campaign vocabulary, and timing constraints.

## AI responsibilities

Language-capable ASR/LLM/translation/dubbing components handle declared tasks and surface uncertainty.

## Deterministic responsibilities

Language selection, model routing, terminology, versioning, text/timing storage, font coverage, layout, and QA requirements are deterministic.

## Dependencies

- F08
- F11
- F38
- F39
- F40
- F41

## Acceptance cases

1. Each launched language passes a frozen source-to-export set.
2. Code-switched segments retain correct timing and labels.
3. Unsupported language is reported before misleading output.
4. Translated captions use supported fonts and preserve critical facts.

## Required tests

T1 language routing/Unicode/timing; T2 per-language fixtures; T3 rendered fonts/captions; T4 native-speaker review by slice.

## Non-goals

Claiming every language before evaluation or automatic voice cloning.
