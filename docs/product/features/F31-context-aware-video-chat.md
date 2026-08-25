# F31 — Context-Aware Video Chat

- **Domain:** chat
- **Baseline status (2026-08-23):** missing

## Purpose

Provide a ChatGPT-style workspace conversation that understands the currently selected video or clip before and after generation.

## User workflow

Select video/clip → persistent bottom composer available → ask a question, attach supported image, or request work → receive scoped answer/plan → continue conversation.

## Functional rules

- The composer is part of the workspace, not a floating support popup.
- Server supplies exact context; user does not type video numbers.
- Before generation, chat can explain the Video Map and build discovery constraints; after generation, it can inspect/edit the selected clip.
- Onboarding examples teach useful instructions and current limitations.
- Conversation history stores scope/version references and does not silently carry stale clip context.

## AI responsibilities

The agent interprets requests, asks minimal material clarifications, explains, plans, and calls allowlisted product tools.

## Deterministic responsibilities

Context envelope, attachment validation, conversation storage, tool permissions, selected entity, rate/cost limits, and UI state are deterministic.

## Dependencies

- F08
- F14
- F36
- F37
- F45
- F58

## Acceptance cases

1. Chat on video B cannot affect video A.
2. Composer exists before and after generation.
3. Switching clips visibly changes scope and prevents stale application.
4. An unsupported request is explained rather than falsely reported complete.

## Required tests

T1 context/session/tool policy; T2 agent tool fakes; T3 pre/post generation conversations; T4 task-success and ambiguity review.

## Non-goals

General customer-support chat detached from the workspace.

