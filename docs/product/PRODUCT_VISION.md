# Product vision and scope

## Product position

takeclipps is a controllable, campaign-aware AI clipping workspace. It turns source videos into grounded short-form candidates, lets users direct and revise the work through chat or manual controls, enforces confirmed campaign rules, and withholds clips that do not pass quality checks.

The comparison category is specialized AI clipping products. takeclipps is not trying to replace full professional editors such as Premiere, CapCut, or Descript.

## Primary users

- Individual clippers working under campaign instructions.
- Agencies managing several source videos and client approvals.
- Creators who want strong AI defaults without losing manual control.
- Campaign managers who need traceable compliance and repeatable outputs.

## Core promise

Upload or select a video
→ understand the video and its timestamps
→ provide or confirm campaign rules
→ tell the AI what to find
→ receive a small set of grounded candidates
→ edit through chat or controls
→ test, repair, and approve
→ export or publish only verified clips.

## Product principles

1. **Video-scoped context:** the user never has to type “video 1,” but every operation carries an exact internal video identity.
2. **Grounding before creativity:** selections and generated hooks must trace to source evidence; invention is never presented as source truth.
3. **Quality over quota:** fewer passing clips are better than filling a requested count with weak results.
4. **AI proposes, validators approve:** models return versioned structured plans; deterministic tools execute only validated actions.
5. **Manual and conversational parity:** anything the AI can apply from the approved creative library is also inspectable and adjustable manually.
6. **Locks are hard constraints:** negative instructions and explicit locks cannot be silently overridden.
7. **Test before delivery:** a render is not Ready until required ClipGuard checks pass.
8. **Explainability and recovery:** selections, edits, failures, and repairs have evidence, receipts, versions, and undo paths.
9. **Progressive complexity:** beginners get safe defaults; advanced users can control boundaries, layouts, captions, audio, and variants.
10. **Measured claims:** product and model quality claims require frozen multi-niche evaluation and human review.

## Success outcomes

- Users reach a first acceptable clip with fewer manual corrections.
- Campaign-critical violations are withheld before delivery.
- Returned clips are sufficiently distinct and independently useful.
- Users understand what the AI did and can safely undo it.
- Processing failures are visible, recoverable, and never misrepresented as success.

## Approved exclusions

The following ideas were explicitly removed from the product feature list:

- Cross-project content search.
- Advanced third-party import sources.
- A dedicated rights, safety, and asset-provenance product feature.
- Public API and webhooks.
- Dedicated privacy and retention controls.

These exclusions do not remove baseline legal, security, authorization, consent, deletion, or safe-media obligations imposed by `AGENTS.md` and existing application policy. They only mean those capabilities are not promoted as retained product features in this specification.

## Broader non-goals

- Full professional non-linear timeline editing.
- General-purpose text-to-video creation.
- Avatar or digital-actor generation.
- Automatically publishing without explicit account setup and user authorization.
- Claiming guaranteed virality or guaranteed commercial results.
