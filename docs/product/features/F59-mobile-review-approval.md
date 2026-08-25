# F59 — Mobile-Responsive Review and Approval

- **Domain:** review
- **Baseline status (2026-08-23):** partial

## Purpose

Let users reliably review, comment, approve, reject, and make simple adjustments from a phone.

## User workflow

Open project/review link on phone → select clip → play with captions → inspect QA/version → comment/approve/reject → make supported simple changes → confirm.

## Functional rules

- Core review actions work without horizontal scrolling or hover-only controls.
- Touch targets, keyboard, orientation, safe areas, captions, and media controls meet accessibility expectations.
- Complex desktop-only editing is clearly deferred rather than presented broken.
- Mobile actions use the same authorization, version, and approval state as desktop.

## AI responsibilities

Chat may provide mobile-friendly guidance and perform validated simple changes through the same control plane.

## Deterministic responsibilities

Responsive layout, touch interactions, playback, comment/approval APIs, state synchronization, and device capability handling are deterministic.

## Dependencies

- F29
- F31
- F46
- F54
- F58

## Acceptance cases

1. 390px viewport can play, comment, approve/reject, and view receipt without overflow.
2. No essential action requires hover.
3. Approval targets the exact current version and detects staleness.
4. Unsupported complex edit offers desktop handoff or chat alternative.

## Required tests

T0 responsive/accessibility checks; T3 real mobile viewport touch/keyboard/orientation; T5 supported browser/device matrix.

## Non-goals

Full professional timeline editing on mobile.

