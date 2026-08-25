# Clip SaaS web foundation acceptance contract

Run ID: `2026-08-23-web-foundation`

## Hypothesis

A mobile-first progressive web client backed by a normalized PHP/MySQL contract can expose the complete create, rank, edit, export, and learning journey at 360 CSS pixels without horizontal scrolling, while adapting into an efficient multi-column studio at 1024 CSS pixels and above.

## Required cases

1. The product schema documents every approved customer module and the safe user-feedback training loop.
2. Every SQL foreign-key target exists, tables have primary keys, and high-value uniqueness constraints prevent duplicate memberships, scores, consents, and dataset membership.
3. At 360 x 800, the app has no horizontal overflow, its main controls are at least 44 CSS pixels tall, bottom navigation respects safe-area insets, and all primary workflows remain reachable.
4. At 1440 x 900, the navigation becomes a sidebar and the editor uses the extra space without stretching reading content excessively.
5. The demo supports: create a project, configure an AI generation run, see ranked candidates with score reasons, open an editor, change tool panels, save feedback, manage learning consent, and inspect learned preferences.
6. Keyboard focus is visible, controls have accessible names, reduced-motion preferences are respected, and text can resize without hiding essential actions.
7. The PWA manifest is valid JSON and a service worker supplies the application shell/offline fallback without caching uploaded customer media or API responses.
8. JavaScript passes a syntax check and the browser console has no uncaught application errors in the tested flows.

## Non-goals for this foundation

- Production authentication, payments, social-platform publishing, and real GPU job execution.
- Direct online weight updates from customer feedback. Feedback must pass consent, provenance, validation, dataset versioning, evaluation, canary, and rollback gates.
- Claiming PHP/MySQL runtime validation when XAMPP/PHP/MySQL is not installed on this machine.
