from pathlib import Path
from datetime import date

from docx import Document
from docx.enum.section import WD_SECTION
from docx.enum.table import WD_ALIGN_VERTICAL
from docx.enum.text import WD_ALIGN_PARAGRAPH, WD_BREAK
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Inches, Pt, RGBColor


OUT_DIR = Path(r"E:\Clip SAAS\deliverables")
OUT_PATH = OUT_DIR / "Clip_SaaS_Complete_Project_Problems_Register.docx"

NAVY = "203748"
BLUE = "2E74B5"
DARK_BLUE = "1F4D78"
MUTED = "666666"
GOLD = "A36A00"
PALE_BLUE = "E8EEF5"
LIGHT_GRAY = "F2F4F7"
BORDER = "C9D2DC"
WHITE = "FFFFFF"


RAW = r"""
## Product foundation
The exact customer problem may be unclear.
The product may solve an inconvenience rather than an urgent need.
The target user may already have an acceptable workflow.
"AI clipping" may be too broad to communicate clearly.
The product's primary outcome may not be measurable.
Customers may expect full video editing rather than clipping.
Customers may expect automatic publishing from day one.
Customers may misunderstand what the AI can do.
The product may lack a compelling advantage over competitors.
The proposed value may differ between niches.
The business may depend too heavily on one AI provider.
The initial vision may be too large for the available time and budget.
## Niche selection
The niches may have very different workflows.
The niches may have conflicting feature requirements.
One niche's ideal clip may be useless in another niche.
Users may use different terminology in each niche.
Some niches may have insufficient willingness to pay.
Some niches may need integrations unavailable through public APIs.
Certain niches may create significant legal exposure.
Some niches may have very small addressable markets.
Broad positioning may make the product feel generic.
Separate niche positioning may fragment the brand.
Supporting every niche simultaneously may slow development.
Niche-specific promises may become difficult to maintain.
## Customer discovery
Interview participants may not represent paying customers.
Users may express interest without purchasing.
Interview questions may unintentionally lead respondents.
Feedback may focus on minor features rather than core value.
Creators, agencies, and internal marketing teams may need different products.
Beginners and professional editors may need different interfaces.
Customer workflows may be misunderstood.
The current time and cost of manual clipping may be unknown.
Existing tool-switching barriers may be underestimated.
Required output quality may not be defined.
Customers may refuse to upload confidential recordings.
Early feedback may overrepresent technically advanced users.
## Competitive research
Competitor pricing may change.
Competitors may release similar features quickly.
Free editors may satisfy casual users.
Social platforms may add native AI clipping.
Large editing products may bundle clipping for free.
Competitor output quality may be difficult to benchmark objectively.
Feature comparisons may ignore workflow quality.
Competitors may subsidize processing costs.
Competitors may have exclusive platform partnerships.
Switching costs may protect existing competitors.
Competitor marketing claims may distort expectations.
A genuine defensible advantage may be difficult to create.
## Product scope
The MVP may include too many features.
The MVP may omit the feature users actually need.
"Automatic clipping" may not have a precise acceptance criterion.
Required video lengths may not be defined.
Supported file sizes may not be defined.
Supported formats and codecs may not be defined.
Supported languages may not be defined.
Target aspect ratios may not be defined.
Maximum processing time may not be defined.
Minimum output quality may not be defined.
Manual editing boundaries may not be defined.
Launch criteria may become subjective.
## Requirements management
Requirements may live only in conversations.
Product decisions may lack documented reasons.
Edge cases may not be recorded.
User stories may omit failure behavior.
Acceptance tests may not exist.
Scope changes may enter development without review.
Design and engineering requirements may diverge.
Marketing promises may exceed implemented behavior.
Dependencies between features may be overlooked.
Feature ownership may be unclear.
Technical constraints may be discovered too late.
The definition of "done" may vary between contributors.
## Business formation
The correct company structure may be unclear.
Founder ownership may not be documented.
Intellectual-property assignment may be missing.
Contractor agreements may not transfer ownership.
Company and product names may conflict with trademarks.
The desired domain may be unavailable.
Social handles may be unavailable.
Banking or payment accounts may be delayed.
Tax registrations may be incomplete.
Bookkeeping processes may be absent.
Business insurance may be needed.
Different countries may impose different SaaS obligations.
## Brand and positioning
The name may be difficult to remember or spell.
"Clip" branding may be confused with unrelated products.
Messaging may try to address every niche at once.
The homepage may describe technology instead of benefits.
Before-and-after examples may not match each niche.
Branding may look like another generic AI product.
The visual identity may not work inside exported videos.
The tone may not appeal across all niches.
Customer trust signals may be missing.
AI limitations may not be communicated honestly.
Brand claims may be difficult to substantiate.
Product naming may conflict across plans and features.
## Legal and policy
Terms of service may be missing or incomplete.
The privacy policy may not reflect actual data flows.
Data-processing agreements may be required.
Users may upload content they do not own.
Music in uploaded videos may be copyrighted.
Stock footage licenses may prohibit AI processing.
Generated clips may infringe third-party rights.
Speaker likeness and voice rights may be implicated.
Biometric or face-processing laws may apply.
Children's content may trigger additional requirements.
Takedown and copyright-complaint processes may be absent.
Legal jurisdiction and dispute terms may be unsuitable.
## Privacy
Videos may contain confidential information.
Transcripts may contain personal data.
Users may not understand how AI providers process uploads.
Vendors may retain data longer than expected.
Training-on-customer-data settings may be misunderstood.
Data deletion may not propagate across every vendor.
Backups may retain deleted content.
Analytics tools may capture sensitive metadata.
Logs may contain filenames, URLs, or transcript text.
Consent requirements may differ between countries.
A user-data export mechanism may be missing.
Account deletion may leave orphaned assets.
## Development setup
The repository structure may not support future services.
Local setup may be undocumented.
Development may depend on manually configured software.
Environment variables may be inconsistent.
Secrets may accidentally enter version control.
Development and production versions may drift.
Dependency versions may not be pinned.
Builds may not be reproducible.
Linting and formatting may not be standardized.
Branching and review practices may be undefined.
Seed data may not exist.
Developers may lack representative test videos.
## Architecture
A monolith may become difficult to scale.
Premature microservices may create unnecessary complexity.
Long-running video jobs may not fit request-response infrastructure.
Job state may be lost during server restarts.
Service boundaries may be poorly chosen.
Processing may not be idempotent.
Retried jobs may create duplicate clips or charges.
Application and media-processing workloads may compete for resources.
Region selection may increase latency or legal risk.
Provider-specific architecture may create lock-in.
Capacity limits may be discovered only after launch.
Architecture documentation may become outdated.
## Authentication and accounts
Email verification may fail or enter spam.
Password-reset messages may not arrive.
Social-login providers may return inconsistent profile data.
Duplicate accounts may be created through different login methods.
Session expiration may interrupt editing.
Authentication tokens may be stored insecurely.
Account enumeration may be possible.
Brute-force protection may be insufficient.
Team invitations may be sent to the wrong address.
Ownership transfer may be missing.
Deleted team members may retain access.
Account recovery may be vulnerable to social engineering.
## Teams and permissions
Personal and workspace assets may become mixed.
Roles may be too broad.
Users may access another workspace's videos.
Shared links may expose private clips.
Permission changes may not invalidate active sessions.
Collaborators may overwrite each other's edits.
Audit history may be unavailable.
Projects may have unclear ownership.
Removing a member may break scheduled publishing.
Agency users may need client separation.
Clients may need approval-only permissions.
Usage limits may be difficult to allocate among members.
## Video ingestion
Large browser uploads may time out.
Interrupted uploads may restart from zero.
Mobile uploads may fail on unstable networks.
Incorrect MIME types may bypass validation.
File extensions may not match actual codecs.
Corrupted media may crash processing.
Password-protected files may be unreadable.
Variable-frame-rate footage may cause timing drift.
Rotated mobile footage may have incorrect orientation.
Cloud-import links may expire.
YouTube or social imports may violate platform terms.
URL imports may expose the system to server-side request forgery.
## Media compatibility
Browser-supported formats may differ from processing formats.
HEVC licensing and compatibility may create problems.
Ten-bit or HDR footage may render incorrectly.
Unusual audio sample rates may fail transcription.
Multi-channel audio may be mixed incorrectly.
Videos may have no audio track.
Videos may contain multiple audio or subtitle tracks.
Damaged timestamps may desynchronize audio and video.
Very long recordings may exceed provider limits.
Very short recordings may not provide enough context.
Screen recordings may use unusual resolutions.
Mixed-resolution source segments may complicate processing.
## Storage and file lifecycle
Video storage may become the largest expense.
Original, proxy, preview, and output files may be duplicated.
Temporary files may not be cleaned up.
Incomplete uploads may consume storage indefinitely.
Retention policies may be unclear.
Users may expect originals to remain forever.
Storage-region requirements may differ by customer.
Signed URLs may expire during long downloads.
Public object permissions may expose private media.
Cache invalidation may serve old versions.
Restores from backup may omit media objects.
Deleting database records may not delete physical files.
## Processing pipeline
FFmpeg jobs may consume excessive CPU or memory.
A malformed input may hang a worker.
Worker crashes may leave jobs permanently "processing."
Job progress may be inaccurate.
Cancellation may not stop provider charges.
Retries may repeat completed stages.
Intermediate outputs may become inconsistent.
Processing order may fail under high concurrency.
One slow stage may block the whole queue.
Hardware acceleration may behave differently across environments.
GPU capacity may be scarce or expensive.
Render results may vary between software versions.
## Transcription
Accents may reduce transcription quality.
Niche vocabulary may be transcribed incorrectly.
Names, brands, and technical terms may be misspelled.
Multiple speakers may be confused.
Overlapping speech may be lost.
Music and background noise may damage accuracy.
Speaker diarization may be unreliable.
Word-level timestamps may drift.
Punctuation may be unnatural.
Profanity handling may not match user preference.
Code-switching between languages may fail.
Transcription costs may become uneconomic for long uploads.
## Language support
A language may be transcribed but not understood well by the scoring model.
Right-to-left captions may render incorrectly.
Fonts may lack required characters.
Line-breaking rules may differ by language.
Translation may change meaning or tone.
Translated captions may no longer fit timing.
Cultural references may be misunderstood.
Automatic language detection may choose the wrong language.
Multilingual recordings may need per-segment detection.
Search and keyword extraction may be language-dependent.
Moderation coverage may vary by language.
Customer support may not cover advertised languages.
## AI highlight detection
The AI may select contextless statements.
It may miss the genuinely strongest moment.
It may favor sensational content over valuable content.
It may repeatedly select overlapping segments.
Selected clips may begin too late.
Selected clips may end before the payoff.
Clips may include pauses or filler.
The model may misunderstand humor or sarcasm.
It may expose private remarks from a long recording.
It may select claims that are unsafe without qualification.
Highlight quality may vary dramatically by niche.
There may be no objective definition of a "viral" clip.
## AI reliability
Model outputs may not follow the required schema.
Provider outages may halt the pipeline.
Model updates may change output quality unexpectedly.
Context windows may be insufficient for long videos.
Chunking may cause the model to miss long-range context.
AI-generated titles may invent facts.
Generated descriptions may misrepresent the speaker.
AI classifications may contain niche-specific bias.
Confidence scores may not reflect actual quality.
Repeated runs may produce different results.
Prompts may leak through malicious transcript content.
Provider safety filters may block legitimate content.
## Clip scoring and ranking
Engagement scores may be presented as more scientific than they are.
Rankings may favor certain speakers or content styles.
A universal scoring model may fail across niches.
Scores may not correlate with actual platform performance.
New creators may lack historical data for personalization.
Performance feedback may be unavailable from social platforms.
Clickbait scores may conflict with brand safety.
Users may distrust unexplained scores.
Score calibration may drift after model changes.
Ranking may overvalue hooks and undervalue context.
Similar clips may receive inconsistent scores.
Low-quality transcription may corrupt every downstream score.
## Captions
Caption timing may feel delayed.
Lines may be too long for mobile screens.
Captions may cover faces or important visuals.
Animated captions may reduce readability.
Word highlighting may not match speech.
Caption styles may become repetitive.
Font licensing may not cover generated exports.
Emojis may render differently across platforms.
Profanity masking may alter legitimate words.
Users may need manual transcript correction.
Edited transcript text may become desynchronized.
Accessibility captions may require different formatting from promotional captions.
## Reframing and subject tracking
Face detection may fail with profiles or poor lighting.
Multiple speakers may cause framing to jump.
Screen shares may be cropped incorrectly.
Important products or demonstrations may leave the frame.
Split-screen content may not fit vertical layouts.
Camera cuts may confuse tracking.
Captions may compete with the reframed subject.
Tracking may behave poorly on animation or gameplay.
Users may need manual keyframes.
Safe areas differ between social platforms.
Reframing may reduce source resolution too far.
Automated crops may create embarrassing compositions.
## Editing experience
A full timeline editor may be too complex to build.
A simplified editor may feel too restrictive.
Preview playback may not match final output.
Browser editing may lag on low-end devices.
Autosave may overwrite desired changes.
Concurrent browser tabs may create conflicting versions.
Undo and redo may not cover every action.
Keyboard shortcuts may conflict with the browser.
Text edits may trigger expensive rerenders.
Waveform generation may be slow.
Frame-accurate seeking may be difficult.
Users may lose work after session expiration.
## Templates and branding
Generic templates may not suit every niche.
Too many templates may overwhelm users.
Templates may break with long names or captions.
User logos may have poor resolution.
Transparent assets may render incorrectly.
Brand fonts may be unavailable for server rendering.
Color combinations may fail contrast requirements.
Brand kits may need workspace-level permissions.
Template updates may alter existing projects.
Custom templates may create support complexity.
Agencies may need a separate kit for every client.
Templates may become visually outdated quickly.
## Audio
Loudness may differ between clips.
Noise reduction may distort speech.
Background music may overpower dialogue.
Music licensing may not cover social distribution.
Automatic ducking may sound unnatural.
Silence removal may create abrupt cuts.
Audio and video may drift during export.
Separate microphones may require synchronization.
Users may need manual volume automation.
Generated voiceovers may require disclosure.
Audio enhancement costs may be underestimated.
Platforms may mute clips containing copyrighted music.
## Exporting
Export jobs may fail near completion.
Render queues may become slow during peak periods.
Output resolution may not match plan limits.
Bitrate may be too low or unnecessarily expensive.
File sizes may exceed social-platform limits.
Color profiles may change during rendering.
HDR may become washed out in SDR exports.
Watermarks may appear in the wrong position.
Users may circumvent watermark restrictions.
Download links may expire before completion.
Duplicate export clicks may create duplicate charges.
Cancelled subscriptions may interrupt active renders.
## Social publishing
Social APIs may require lengthy approval.
Platforms may restrict direct publishing.
API permissions may be revoked.
Access tokens may expire unexpectedly.
Publishing capabilities may differ by account type.
Upload limits may change.
Required fields may differ between platforms.
Thumbnail support may be inconsistent.
Scheduled publishing may fail silently.
Duplicate posts may be created during retries.
Users may blame the product for platform moderation.
Platform policy changes may break integrations without warning.
## Content safety and abuse
Users may upload illegal content.
Users may generate harassment clips.
Clips may remove context to misrepresent a person.
The product may be used for political misinformation.
Users may attempt to create sexual or exploitative content.
Extremist material may enter the pipeline.
Moderation may produce false positives.
Human review may expose staff to harmful material.
Appeals and account-enforcement processes may be absent.
Repeat offenders may create new accounts.
Public sharing may become a malware or phishing vector.
Abuse prevention may conflict with legitimate journalism or research.
## Security
Cross-tenant access could expose customer videos.
File uploads may contain malicious payloads.
Media parsers may contain vulnerabilities.
Signed URLs may be reusable longer than intended.
API keys may leak through logs or client bundles.
Webhooks may be forged.
OAuth tokens may be stored unencrypted.
Administrative tools may lack strong authentication.
Dependency vulnerabilities may go unpatched.
Rate limits may be insufficient.
Security headers may be incomplete.
An incident-response process may not exist.
## Database and data integrity
The data model may not support teams later.
Jobs and projects may enter contradictory states.
Database migrations may lock production tables.
Partial failures may create orphaned records.
Soft-deleted content may still appear in searches.
Time-zone handling may break schedules.
Usage counters may become inaccurate.
Billing data may disagree with processing records.
Restoring a backup may lose recent edits.
Search indexes may become stale.
Large transcript fields may degrade performance.
Audit logs may not capture important changes.
## Billing and subscriptions
The pricing unit may be confusing.
"Minutes" may mean uploaded, processed, or exported minutes.
Retries may accidentally count against usage.
Free trials may be abused.
Users may create multiple free accounts.
Failed payments may interrupt critical work.
Proration may confuse customers.
Plan upgrades may not apply immediately.
Downgrades may exceed new storage limits.
Refund rules may be disputed.
Taxes and invoices may vary by country.
Payment-provider disputes may create losses.
## Unit economics
Transcription cost may exceed projections.
LLM cost may scale with video length.
Rendering may require expensive compute.
Storage and delivery costs may compound over time.
Failed jobs may still incur vendor costs.
Free users may consume most infrastructure.
Heavy users may make unlimited plans unprofitable.
Customer-support costs may exceed subscription revenue.
Social API or vendor pricing may increase.
Currency conversion may reduce margins.
Refunds and chargebacks may erase profit.
Gross margin may be impossible to calculate accurately without usage metering.
## Performance and scalability
The dashboard may slow as project counts grow.
Transcript loading may block the interface.
Upload bandwidth may become saturated.
Worker capacity may not scale quickly enough.
Database connection limits may be reached.
Queue delays may violate user expectations.
Sudden viral traffic may exhaust quotas.
Autoscaling may start too slowly.
Third-party rate limits may become bottlenecks.
Browser memory may grow during long editing sessions.
CDN configuration may not suit large video files.
Scaling down may terminate active jobs.
## Reliability
A single vendor outage may stop all processing.
Jobs may remain stuck without detection.
Retry storms may overload recovering services.
Status indicators may report success before files are ready.
Background failures may not reach users.
Database and object storage may become inconsistent.
Regional outages may make all assets unavailable.
Disaster-recovery procedures may be untested.
Backups may exist but be unrestorable.
Deployment failures may interrupt active uploads.
Clock differences may break signed URLs or schedules.
Maintenance tasks may block production workloads.
## User experience
Onboarding may request too much information.
Users may not know what type of video to upload.
Empty states may provide no direction.
Processing may feel frozen.
Error messages may not explain recovery steps.
AI-generated results may appear without enough control.
Too many decisions may slow first value.
Important controls may be hidden.
Destructive actions may be too easy.
Terminology may differ from users' existing editing tools.
Mobile and desktop experiences may diverge.
Users may not understand remaining plan usage.
## Accessibility
Keyboard navigation may be incomplete.
Focus order may be incorrect.
Controls may lack accessible names.
Color may be the only status indicator.
Captions may not meet readability standards.
Motion effects may ignore reduced-motion preferences.
The editor may be unusable with screen readers.
Drag-and-drop actions may lack keyboard alternatives.
Contrast may fail in niche-specific templates.
Error messages may not be announced.
Video previews may lack accessible controls.
Accessibility may be tested too late.
## Mobile and browser support
Mobile browsers may terminate background uploads.
iOS codec behavior may differ from desktop.
Safari may handle media seeking differently.
Browser storage limits may interrupt editing.
Camera-roll videos may have unusual metadata.
Touch controls may be too small.
Responsive editors may become overcrowded.
Older devices may overheat during preview generation.
Browser extensions may interfere with uploads.
Private browsing may break authentication.
Users may close the app during long processing.
Unsupported browsers may fail without a useful message.
## Testing
Test footage may not represent real customer files.
Happy-path tests may hide media edge cases.
AI outputs may make tests nondeterministic.
Golden-output tests may become stale after model updates.
Large-file tests may be too expensive to run frequently.
Browser automation may struggle with video timelines.
Payment tests may differ from production behavior.
Social API sandboxes may be limited.
Queue and retry behavior may be insufficiently tested.
Permission tests may miss cross-tenant leaks.
Load testing may not reproduce real media workloads.
Disaster recovery may never be rehearsed.
## Quality assurance
Visual clipping may occur only in particular templates.
Caption errors may appear only at certain resolutions.
Audio defects may be missed without headphones.
Preview quality may hide export defects.
Long content may expose memory leaks.
Manual QA may become a bottleneck.
Different reviewers may rate AI clips inconsistently.
Niche experts may be required for quality evaluation.
Release candidates may not be tested on production-like infrastructure.
Bug severity may be judged inconsistently.
Regressions may reappear after unrelated changes.
A launch build may differ from the tested build.
## Analytics
Success events may not be defined.
Analytics may measure clicks rather than delivered value.
User identity may split across devices.
Trial users may pollute retention metrics.
Internal testing may contaminate reports.
Event names may change without migration.
Funnel steps may be recorded in the wrong order.
Ad blockers may suppress client-side data.
Export completion may not mean a clip was used.
Social performance data may be unavailable.
Niche comparisons may lack sufficient sample sizes.
Privacy obligations may limit analytics collection.
## Observability
Logs may not connect frontend actions to background jobs.
Errors may lack user, project, or job context.
Vendor failures may appear as generic errors.
Metrics may not distinguish queue time from processing time.
Alerts may trigger too often.
Critical failures may not trigger alerts.
Cost spikes may go unnoticed.
Stuck jobs may not have automatic detection.
Distributed tracing may be incomplete.
Dashboards may not show niche-specific failure rates.
Logs may expose sensitive transcript data.
Retention may be too short for delayed investigations.
## Administration and internal tools
Support staff may not be able to inspect failed jobs.
Admin access may be excessively powerful.
Acting as a user may create privacy concerns.
Manual credit adjustments may lack audit history.
Account suspension may not stop active jobs.
Moderation decisions may be difficult to review.
Reprocessing tools may create duplicate costs.
Feature flags may be difficult to manage.
Vendor status may not be visible centrally.
Customer data exports may require engineering work.
Deleted content may remain visible in admin tools.
Internal tools may become an unmaintained second product.
## Marketing site
The homepage may not identify the target user quickly.
Demo outputs may look better than normal results.
Niche pages may contain duplicated or thin content.
Pricing explanations may be unclear.
Processing limits may be hidden.
The site may load slowly because of video examples.
Mobile visitors may struggle to play comparisons.
Calls to action may lead to an unfinished flow.
Trust, privacy, and ownership information may be missing.
Competitor comparison claims may be inaccurate.
Testimonials may not represent typical results.
Marketing content may promise unsupported integrations.
## Search and content marketing
Broad AI-video keywords may be extremely competitive.
Niche keywords may have low search volume.
Programmatic niche pages may be repetitive.
Content may attract viewers who never create videos.
Search-engine policy changes may reduce traffic.
AI-generated articles may weaken brand credibility.
Product-led examples may expose customer content.
Tutorials may become obsolete after UI changes.
Localization may multiply maintenance work.
Attribution may fail across long buying cycles.
Content production may distract from product validation.
Competitors may copy successful positioning.
## Sales and partnerships
Agencies may demand features outside the roadmap.
Enterprise prospects may require security certifications.
Procurement cycles may be long.
Buyers may require custom contracts.
Proof-of-concept work may consume engineering capacity.
Sales promises may create hidden commitments.
Resellers may position the product incorrectly.
Influencer affiliates may exaggerate results.
Commission fraud may occur.
Partnerships may depend on unstable APIs.
Large customers may demand data residency.
Discounts may permanently damage pricing expectations.
## Customer support
Users may need help interpreting failed uploads.
AI-quality complaints may be subjective.
Support may lack access to reproduce private-media issues.
Users may expect manual editing services.
Refund requests may increase after poor AI results.
Multiple niches may require specialized support knowledge.
Time-zone coverage may be inadequate.
Support channels may become fragmented.
Response-time promises may be unrealistic.
Known issues may not be documented.
Feature requests may be mistaken for bugs.
Customer files may be shared insecurely during troubleshooting.
## Launch preparation
Launch scope may continue changing.
A production checklist may be missing.
Domain, DNS, email, or SSL configuration may fail.
Production secrets may be incomplete.
Vendor accounts may remain in test mode.
Payment webhooks may point to staging.
Email authentication may be missing.
Legal pages may contain placeholders.
Support documentation may be unfinished.
Monitoring may not cover critical flows.
Restore and rollback procedures may not be tested.
Launch ownership and decision authority may be unclear.
## Launch-day problems
Signup traffic may exceed capacity.
Email verification may be rate-limited.
An onboarding bug may block all new users.
Free-trial abuse may begin immediately.
The first uploaded formats may expose unknown failures.
Queues may grow faster than they drain.
Vendor quotas may be exhausted.
Payment failures may prevent upgrades.
Public criticism may focus on one bad output.
Support volume may exceed capacity.
Analytics may fail during the most important period.
Emergency changes may introduce additional regressions.
## Post-launch operation
Activation may be lower than signup volume suggests.
Users may generate one clip and never return.
Processing cost may grow faster than revenue.
Users may export content without publishing it.
Churn reasons may not be collected accurately.
Feature requests may pull the product in conflicting directions.
High-value niches may differ from initial assumptions.
Customer behavior may invalidate the pricing model.
Technical debt may slow every release.
Support fixes may bypass normal product priorities.
Early enterprise requests may distort the roadmap.
The team may optimize metrics that do not reflect customer outcomes.
## Per-niche validation checklist
Define what counts as a valuable clip in that niche.
Identify the real buyer, user, approver, and content owner.
Determine the niche's normal source-video length.
Determine its common video and audio formats.
Identify its common recording tools.
Build a dictionary of niche terminology.
Build evaluation footage representative of the niche.
Establish niche-specific transcription benchmarks.
Establish niche-specific highlight-quality benchmarks.
Determine ideal clip lengths.
Determine acceptable hook styles.
Determine whether context must be preserved.
Identify prohibited or dangerous clip types.
Identify required disclaimers.
Determine appropriate caption density.
Determine preferred aspect ratios.
Determine preferred templates and visual styles.
Determine whether faces, screens, products, or gameplay should control framing.
Identify typical publishing destinations.
Confirm relevant platform-account types.
Determine niche-specific posting metadata.
Identify peak workflow and publishing times.
Determine collaboration and approval requirements.
Determine brand-kit requirements.
Determine confidentiality expectations.
Determine storage and retention expectations.
Identify applicable privacy regulations.
Identify applicable professional regulations.
Determine whether minors commonly appear.
Determine whether sensitive personal data appears.
Determine whether copyrighted third-party media is common.
Determine whether the niche uses licensed music.
Determine whether misleading edits could cause material harm.
Identify claims the AI must never invent.
Identify words or topics requiring moderation.
Determine language, accent, and localization needs.
Determine acceptable processing time.
Determine willingness to pay.
Determine the most understandable billing unit.
Calculate niche-specific unit economics.
Identify niche-specific competitors.
Identify switching costs.
Identify required integrations.
Validate whether those integrations have usable APIs.
Design niche-specific onboarding.
Create niche-specific demo inputs and outputs.
Create niche-specific landing-page messaging.
Create niche-specific help documentation.
Recruit niche experts for evaluation.
Recruit pilot customers.
Measure generated-clip acceptance rate.
Measure manual correction time.
Measure exported-clip publishing rate.
Measure resulting content performance where available.
Record why suggested clips are rejected.
Tune prompts or models without harming other niches.
Decide whether the niche needs a separate model configuration.
Decide whether the niche needs separate templates.
Decide whether the niche needs separate moderation policies.
Decide whether the niche is supportable, profitable, and safe enough to launch.
"""


PARTS = [
    (1, "Part I - Strategy, validation, and governance", "Product foundation"),
    (2, "Part II - Product architecture and media intelligence", "Development setup"),
    (3, "Part III - Delivery, operations, and commercialization", "Content safety and abuse"),
    (4, "Part IV - Niche-by-niche validation", "Per-niche validation checklist"),
]

NICHE_WATCHOUTS = [
    ("Podcasts and interviews", "Speaker switching, context removal, guest consent, and long runtimes."),
    ("Gaming", "Gameplay-aware cropping, streamer overlays, copyrighted music, and high-motion encoding."),
    ("Education", "Formulas, screen shares, accuracy, student privacy, and accessibility."),
    ("Finance", "Misleading claims, missing risk disclosures, outdated information, and regulatory exposure."),
    ("Healthcare", "Medical misinformation, patient privacy, professional disclaimers, and sensitive footage."),
    ("Legal", "Confidentiality, privilege, jurisdiction differences, and inaccurate summaries."),
    ("News and politics", "Misinformation, quote manipulation, source attribution, and election rules."),
    ("Sports", "Broadcast rights, scoreboard preservation, rapid motion, and league restrictions."),
    ("Real estate", "Agent branding, address privacy, fair-housing language, and listing expiration."),
    ("E-commerce", "Product detection, price accuracy, advertising claims, and asset licensing."),
    ("Coaching and self-help", "Testimonial claims, sensitive disclosures, and aggressive hook generation."),
    ("Religion", "Quotation accuracy, denominational context, and culturally sensitive moderation."),
    ("Corporate meetings", "Confidential material, access control, retention, and internal approval."),
    ("Webinars", "Slides plus speaker framing, lead information, silence, and technical terminology."),
    ("Agencies", "Client isolation, approvals, multiple brand kits, permissions, and consolidated billing."),
]


def parse_raw(raw):
    categories = []
    current = None
    for source_line in raw.strip().splitlines():
        line = source_line.strip()
        if not line:
            continue
        if line.startswith("## "):
            current = [line[3:], []]
            categories.append(current)
        else:
            if current is None:
                raise ValueError("Problem appears before a category heading")
            current[1].append(line)
    return categories


def set_cell_shading(cell, fill):
    tc_pr = cell._tc.get_or_add_tcPr()
    shd = tc_pr.find(qn("w:shd"))
    if shd is None:
        shd = OxmlElement("w:shd")
        tc_pr.append(shd)
    shd.set(qn("w:fill"), fill)


def set_cell_margins(cell, top=80, start=120, bottom=80, end=120):
    tc = cell._tc
    tc_pr = tc.get_or_add_tcPr()
    tc_mar = tc_pr.first_child_found_in("w:tcMar")
    if tc_mar is None:
        tc_mar = OxmlElement("w:tcMar")
        tc_pr.append(tc_mar)
    for edge, value in (("top", top), ("start", start), ("bottom", bottom), ("end", end)):
        node = tc_mar.find(qn(f"w:{edge}"))
        if node is None:
            node = OxmlElement(f"w:{edge}")
            tc_mar.append(node)
        node.set(qn("w:w"), str(value))
        node.set(qn("w:type"), "dxa")


def set_table_borders(table, color=BORDER, size="4"):
    tbl_pr = table._tbl.tblPr
    borders = tbl_pr.find(qn("w:tblBorders"))
    if borders is None:
        borders = OxmlElement("w:tblBorders")
        tbl_pr.append(borders)
    for edge in ("top", "left", "bottom", "right", "insideH", "insideV"):
        element = borders.find(qn(f"w:{edge}"))
        if element is None:
            element = OxmlElement(f"w:{edge}")
            borders.append(element)
        element.set(qn("w:val"), "single")
        element.set(qn("w:sz"), size)
        element.set(qn("w:space"), "0")
        element.set(qn("w:color"), color)


def set_table_geometry(table, widths_dxa, indent_dxa=120):
    total = sum(widths_dxa)
    table.autofit = False
    tbl_pr = table._tbl.tblPr

    layout = tbl_pr.find(qn("w:tblLayout"))
    if layout is None:
        layout = OxmlElement("w:tblLayout")
        tbl_pr.append(layout)
    layout.set(qn("w:type"), "fixed")

    tbl_w = tbl_pr.find(qn("w:tblW"))
    if tbl_w is None:
        tbl_w = OxmlElement("w:tblW")
        tbl_pr.append(tbl_w)
    tbl_w.set(qn("w:w"), str(total))
    tbl_w.set(qn("w:type"), "dxa")

    tbl_ind = tbl_pr.find(qn("w:tblInd"))
    if tbl_ind is None:
        tbl_ind = OxmlElement("w:tblInd")
        tbl_pr.append(tbl_ind)
    tbl_ind.set(qn("w:w"), str(indent_dxa))
    tbl_ind.set(qn("w:type"), "dxa")

    grid = table._tbl.tblGrid
    for child in list(grid):
        grid.remove(child)
    for width in widths_dxa:
        col = OxmlElement("w:gridCol")
        col.set(qn("w:w"), str(width))
        grid.append(col)

    for row in table.rows:
        for idx, (cell, width) in enumerate(zip(row.cells, widths_dxa)):
            cell.width = Inches(width / 1440)
            tc_pr = cell._tc.get_or_add_tcPr()
            tc_w = tc_pr.find(qn("w:tcW"))
            if tc_w is None:
                tc_w = OxmlElement("w:tcW")
                tc_pr.append(tc_w)
            tc_w.set(qn("w:w"), str(width))
            tc_w.set(qn("w:type"), "dxa")
            set_cell_margins(cell)
            cell.vertical_alignment = WD_ALIGN_VERTICAL.CENTER


def set_run_font(run, name="Calibri", size=None, color=None, bold=None, italic=None):
    run.font.name = name
    run._element.get_or_add_rPr().get_or_add_rFonts().set(qn("w:ascii"), name)
    run._element.get_or_add_rPr().get_or_add_rFonts().set(qn("w:hAnsi"), name)
    if size is not None:
        run.font.size = Pt(size)
    if color is not None:
        run.font.color.rgb = RGBColor.from_string(color)
    if bold is not None:
        run.bold = bold
    if italic is not None:
        run.italic = italic


def set_repeat_table_header(row):
    tr_pr = row._tr.get_or_add_trPr()
    tbl_header = OxmlElement("w:tblHeader")
    tbl_header.set(qn("w:val"), "true")
    tr_pr.append(tbl_header)


def keep_table_together(table):
    """Keep a short table together by chaining all rows except the last."""
    for row in table.rows[:-1]:
        for cell in row.cells:
            for paragraph in cell.paragraphs:
                paragraph.paragraph_format.keep_with_next = True


def add_page_field(paragraph, field_name):
    run = paragraph.add_run()
    begin = OxmlElement("w:fldChar")
    begin.set(qn("w:fldCharType"), "begin")
    instr = OxmlElement("w:instrText")
    instr.set(qn("xml:space"), "preserve")
    instr.text = field_name
    separate = OxmlElement("w:fldChar")
    separate.set(qn("w:fldCharType"), "separate")
    text = OxmlElement("w:t")
    text.text = "1"
    end = OxmlElement("w:fldChar")
    end.set(qn("w:fldCharType"), "end")
    run._r.extend([begin, instr, separate, text, end])
    set_run_font(run, size=8.5, color=MUTED)


def add_shared_numbering(document):
    numbering = document.part.numbering_part.element
    existing_abstract = [int(x.get(qn("w:abstractNumId"))) for x in numbering.findall(qn("w:abstractNum"))]
    existing_num = [int(x.get(qn("w:numId"))) for x in numbering.findall(qn("w:num"))]
    abstract_id = max(existing_abstract, default=0) + 1
    num_id = max(existing_num, default=0) + 1

    abstract = OxmlElement("w:abstractNum")
    abstract.set(qn("w:abstractNumId"), str(abstract_id))
    nsid = OxmlElement("w:nsid")
    nsid.set(qn("w:val"), "4A6B7C8D")
    abstract.append(nsid)
    multi = OxmlElement("w:multiLevelType")
    multi.set(qn("w:val"), "singleLevel")
    abstract.append(multi)
    lvl = OxmlElement("w:lvl")
    lvl.set(qn("w:ilvl"), "0")
    start = OxmlElement("w:start")
    start.set(qn("w:val"), "1")
    lvl.append(start)
    num_fmt = OxmlElement("w:numFmt")
    num_fmt.set(qn("w:val"), "decimal")
    lvl.append(num_fmt)
    suff = OxmlElement("w:suff")
    suff.set(qn("w:val"), "tab")
    lvl.append(suff)
    lvl_text = OxmlElement("w:lvlText")
    lvl_text.set(qn("w:val"), "%1.")
    lvl.append(lvl_text)
    lvl_jc = OxmlElement("w:lvlJc")
    lvl_jc.set(qn("w:val"), "left")
    lvl.append(lvl_jc)
    ppr = OxmlElement("w:pPr")
    tabs = OxmlElement("w:tabs")
    tab = OxmlElement("w:tab")
    tab.set(qn("w:val"), "num")
    tab.set(qn("w:pos"), "540")
    tabs.append(tab)
    ppr.append(tabs)
    ind = OxmlElement("w:ind")
    ind.set(qn("w:left"), "540")
    ind.set(qn("w:hanging"), "270")
    ppr.append(ind)
    spacing = OxmlElement("w:spacing")
    spacing.set(qn("w:after"), "80")
    spacing.set(qn("w:line"), "300")
    spacing.set(qn("w:lineRule"), "auto")
    ppr.append(spacing)
    lvl.append(ppr)
    rpr = OxmlElement("w:rPr")
    fonts = OxmlElement("w:rFonts")
    fonts.set(qn("w:ascii"), "Calibri")
    fonts.set(qn("w:hAnsi"), "Calibri")
    rpr.append(fonts)
    lvl.append(rpr)
    abstract.append(lvl)
    # OOXML requires all abstract numbering definitions to appear before the
    # concrete <w:num> instances. Word repairs out-of-order numbering XML by
    # remapping list IDs, which can merge unrelated lists and corrupt layout.
    first_num = numbering.find(qn("w:num"))
    if first_num is None:
        numbering.append(abstract)
    else:
        numbering.insert(numbering.index(first_num), abstract)

    num = OxmlElement("w:num")
    num.set(qn("w:numId"), str(num_id))
    abstract_num_id = OxmlElement("w:abstractNumId")
    abstract_num_id.set(qn("w:val"), str(abstract_id))
    num.append(abstract_num_id)
    numbering.append(num)
    return num_id


def apply_num(paragraph, num_id):
    ppr = paragraph._p.get_or_add_pPr()
    num_pr = ppr.find(qn("w:numPr"))
    if num_pr is not None:
        ppr.remove(num_pr)
    num_pr = OxmlElement("w:numPr")
    ilvl = OxmlElement("w:ilvl")
    ilvl.set(qn("w:val"), "0")
    num_id_el = OxmlElement("w:numId")
    num_id_el.set(qn("w:val"), str(num_id))
    num_pr.extend([ilvl, num_id_el])
    # numPr must precede spacing/indent in CT_PPr. Appending it after those
    # elements makes the paragraph properties invalid and can cause Word to
    # visually collide adjacent list and heading paragraphs during repair.
    p_style = ppr.find(qn("w:pStyle"))
    insert_at = ppr.index(p_style) + 1 if p_style is not None else 0
    ppr.insert(insert_at, num_pr)


def add_bullet(document, text):
    p = document.add_paragraph(style="List Bullet")
    p.paragraph_format.space_after = Pt(4)
    p.paragraph_format.line_spacing = 1.25
    run = p.add_run(text)
    set_run_font(run, size=11, color="202124")
    return p


def configure_styles(document):
    styles = document.styles
    normal = styles["Normal"]
    normal.font.name = "Calibri"
    normal._element.rPr.rFonts.set(qn("w:ascii"), "Calibri")
    normal._element.rPr.rFonts.set(qn("w:hAnsi"), "Calibri")
    normal.font.size = Pt(11)
    normal.font.color.rgb = RGBColor.from_string("202124")
    normal.paragraph_format.space_before = Pt(0)
    normal.paragraph_format.space_after = Pt(6)
    normal.paragraph_format.line_spacing = 1.25

    h1 = styles["Heading 1"]
    h1.font.name = "Calibri"
    h1._element.rPr.rFonts.set(qn("w:ascii"), "Calibri")
    h1._element.rPr.rFonts.set(qn("w:hAnsi"), "Calibri")
    h1.font.size = Pt(16)
    h1.font.bold = True
    h1.font.color.rgb = RGBColor.from_string(BLUE)
    h1.paragraph_format.space_before = Pt(18)
    h1.paragraph_format.space_after = Pt(10)
    h1.paragraph_format.keep_with_next = True

    h2 = styles["Heading 2"]
    h2.font.name = "Calibri"
    h2._element.rPr.rFonts.set(qn("w:ascii"), "Calibri")
    h2._element.rPr.rFonts.set(qn("w:hAnsi"), "Calibri")
    h2.font.size = Pt(13)
    h2.font.bold = True
    h2.font.color.rgb = RGBColor.from_string(BLUE)
    h2.paragraph_format.space_before = Pt(14)
    h2.paragraph_format.space_after = Pt(7)
    h2.paragraph_format.keep_with_next = True

    h3 = styles["Heading 3"]
    h3.font.name = "Calibri"
    h3._element.rPr.rFonts.set(qn("w:ascii"), "Calibri")
    h3._element.rPr.rFonts.set(qn("w:hAnsi"), "Calibri")
    h3.font.size = Pt(12)
    h3.font.bold = True
    h3.font.color.rgb = RGBColor.from_string(DARK_BLUE)
    h3.paragraph_format.space_before = Pt(10)
    h3.paragraph_format.space_after = Pt(5)
    h3.paragraph_format.keep_with_next = True

    for list_style_name in ("List Bullet", "List Number"):
        style = styles[list_style_name]
        style.font.name = "Calibri"
        style._element.rPr.rFonts.set(qn("w:ascii"), "Calibri")
        style._element.rPr.rFonts.set(qn("w:hAnsi"), "Calibri")
        style.font.size = Pt(11)
        style.paragraph_format.left_indent = Inches(0.375)
        style.paragraph_format.first_line_indent = Inches(-0.188)
        style.paragraph_format.space_after = Pt(4)
        style.paragraph_format.line_spacing = 1.25


def configure_section(section):
    section.page_width = Inches(8.5)
    section.page_height = Inches(11)
    section.top_margin = Inches(1)
    section.right_margin = Inches(1)
    section.bottom_margin = Inches(1)
    section.left_margin = Inches(1)
    section.header_distance = Inches(0.492)
    section.footer_distance = Inches(0.492)
    section.different_first_page_header_footer = False
    # Named override: no running page furniture. This prevents desktop Word's
    # odd/even header compatibility behavior from producing inconsistent pages
    # in a long, table-driven working register.


def add_title_page(document):
    p = document.add_paragraph()
    p.paragraph_format.space_before = Pt(82)
    p.paragraph_format.space_after = Pt(18)
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    run = p.add_run("PRODUCT OPERATIONS")
    set_run_font(run, size=10.5, color=GOLD, bold=True)

    p = document.add_paragraph()
    p.paragraph_format.space_before = Pt(0)
    p.paragraph_format.space_after = Pt(10)
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    run = p.add_run("Clip SaaS")
    set_run_font(run, size=30, color=NAVY, bold=True)

    p = document.add_paragraph()
    p.paragraph_format.space_before = Pt(0)
    p.paragraph_format.space_after = Pt(28)
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    run = p.add_run("Complete Project Problems Register")
    set_run_font(run, size=15, color=DARK_BLUE)

    p = document.add_paragraph()
    p.paragraph_format.space_before = Pt(8)
    p.paragraph_format.space_after = Pt(10)
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    run = p.add_run("684 identified risks from project setup through launch and early operation")
    set_run_font(run, size=11.5, color="454545", italic=True)

    p = document.add_paragraph()
    p.paragraph_format.space_before = Pt(76)
    p.paragraph_format.space_after = Pt(4)
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    run = p.add_run("Prepared for the founding, product, engineering, and launch teams")
    set_run_font(run, size=10.5, color=MUTED)

    p = document.add_paragraph()
    p.paragraph_format.space_after = Pt(0)
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    run = p.add_run(date.today().strftime("%B %d, %Y"))
    set_run_font(run, size=10.5, color=MUTED, bold=True)
    document.add_page_break()


def add_intro(document):
    document.add_heading("How to use this register", level=1)
    p = document.add_paragraph()
    p.paragraph_format.space_after = Pt(10)
    lead = p.add_run("Purpose. ")
    set_run_font(lead, size=11, color=NAVY, bold=True)
    rest = p.add_run(
        "Use this as the master risk inventory for discovery, planning, implementation, QA, launch readiness, and post-launch review. "
        "It is intentionally broader than an MVP backlog: not every item requires immediate work, but every item must receive an explicit decision."
    )
    set_run_font(rest, size=11, color="202124")

    for text in (
        "Assign every applicable item an owner, priority, status, target date, and verification evidence.",
        "Mark an item Not applicable only with a written reason; do not silently remove it.",
        "Convert launch-critical items into acceptance criteria and release gates.",
        "Repeat the per-niche checklist independently for every niche; do not reuse assumptions without validation.",
    ):
        add_bullet(document, text)

    document.add_heading("Working assumption", level=2)
    p = document.add_paragraph(
        "Clip SaaS accepts long-form video, identifies strong moments with AI, creates captioned and reframed short clips, exports them, and may publish them to social platforms. "
        "The product is intended to support multiple content niches. If the final scope differs, revise the affected sections before treating this register as authoritative."
    )
    p.paragraph_format.space_after = Pt(10)

    document.add_heading("Recommended tracking fields", level=2)
    fields = [
        ("Applicability", "Applicable / Not applicable / Unknown"),
        ("Priority", "P0 launch blocker / P1 important / P2 later"),
        ("Status", "Unreviewed / Investigating / Planned / Mitigated / Accepted"),
        ("Owner", "One directly responsible person"),
        ("Evidence", "Test result, policy, decision record, dashboard, or customer proof"),
    ]
    table = document.add_table(rows=1, cols=2)
    table.style = "Table Grid"
    hdr = table.rows[0].cells
    hdr[0].text = "Field"
    hdr[1].text = "Expected value"
    set_repeat_table_header(table.rows[0])
    for cell in hdr:
        set_cell_shading(cell, PALE_BLUE)
        for run in cell.paragraphs[0].runs:
            set_run_font(run, size=10.5, color=NAVY, bold=True)
    for label, value in fields:
        cells = table.add_row().cells
        cells[0].text = label
        cells[1].text = value
        for run in cells[0].paragraphs[0].runs:
            set_run_font(run, size=10, color=NAVY, bold=True)
        for run in cells[1].paragraphs[0].runs:
            set_run_font(run, size=10, color="202124")
    set_table_geometry(table, [2700, 6660])
    set_table_borders(table)
    keep_table_together(table)

    document.add_heading("Lifecycle map", level=2)
    phase_rows = [
        ("Part I", "Strategy, validation, and governance", "Problems 1-120"),
        ("Part II", "Product architecture and media intelligence", "Problems 121-360"),
        ("Part III", "Delivery, operations, and commercialization", "Problems 361-624"),
        ("Part IV", "Per-niche validation", "Problems 625-684"),
    ]
    table = document.add_table(rows=1, cols=3)
    table.style = "Table Grid"
    headers = table.rows[0].cells
    for cell, text in zip(headers, ("Part", "Focus", "Coverage")):
        cell.text = text
        set_cell_shading(cell, PALE_BLUE)
        for run in cell.paragraphs[0].runs:
            set_run_font(run, size=10.5, color=NAVY, bold=True)
    set_repeat_table_header(table.rows[0])
    for part, focus, coverage in phase_rows:
        cells = table.add_row().cells
        for cell, text in zip(cells, (part, focus, coverage)):
            cell.text = text
            for run in cell.paragraphs[0].runs:
                set_run_font(run, size=10, color="202124")
    set_table_geometry(table, [1300, 5700, 2360])
    set_table_borders(table)
    keep_table_together(table)
    # Let Part I follow naturally after the lifecycle map so a split table does
    # not leave a mostly blank page behind.


def build_document():
    categories = parse_raw(RAW)
    problem_count = sum(len(items) for _, items in categories)
    assert problem_count == 684, f"Expected 684 problems, got {problem_count}"

    document = Document()
    configure_styles(document)
    document.settings.odd_and_even_pages_header_footer = False
    for section in document.sections:
        configure_section(section)

    properties = document.core_properties
    properties.title = "Clip SaaS Complete Project Problems Register"
    properties.subject = "Comprehensive multi-niche product risk inventory"
    properties.author = "Clip SaaS"
    properties.keywords = "Clip SaaS, product risks, launch readiness, multi-niche, AI video"
    properties.comments = "Prepared as a working product-operations reference."

    add_title_page(document)
    add_intro(document)

    part_lookup = {start: (number, title) for number, title, start in PARTS}
    category_number = 0
    running_problem = 0

    for category, problems in categories:
        part_started = False
        if category in part_lookup:
            part_number, part_title = part_lookup[category]
            if running_problem > 0:
                document.add_page_break()
            document.add_heading(part_title, level=1)
            p = document.add_paragraph()
            p.paragraph_format.space_after = Pt(12)
            run = p.add_run(
                "Review each problem for applicability, ownership, priority, evidence, and launch impact."
                if part_number < 4
                else "Complete this section separately for every niche before approving that niche for launch."
            )
            set_run_font(run, size=10.5, color=MUTED, italic=True)
            part_started = True

        if running_problem > 0 and not part_started:
            document.add_page_break()

        category_number += 1
        document.add_heading(f"{category_number}. {category}", level=2)
        chunks = [problems[i:i + 12] for i in range(0, len(problems), 12)]
        for chunk_index, chunk in enumerate(chunks):
            if chunk_index > 0:
                document.add_page_break()
                document.add_heading(
                    f"{category_number}. {category} (continued {chunk_index + 1} of {len(chunks)})",
                    level=2,
                )
            table = document.add_table(rows=1, cols=2)
            table.style = "Table Grid"
            headers = table.rows[0].cells
            headers[0].text = "ID"
            headers[1].text = "Problem"
            for cell in headers:
                set_cell_shading(cell, PALE_BLUE)
                for run in cell.paragraphs[0].runs:
                    set_run_font(run, size=9.5, color=NAVY, bold=True)
            headers[0].paragraphs[0].alignment = WD_ALIGN_PARAGRAPH.CENTER
            set_repeat_table_header(table.rows[0])
            for problem in chunk:
                running_problem += 1
                cells = table.add_row().cells
                cells[0].text = str(running_problem)
                cells[1].text = problem
                cells[0].paragraphs[0].alignment = WD_ALIGN_PARAGRAPH.CENTER
                for run in cells[0].paragraphs[0].runs:
                    set_run_font(run, size=9.5, color=DARK_BLUE, bold=True)
                for run in cells[1].paragraphs[0].runs:
                    set_run_font(run, size=9.5, color="202124")
                for cell in cells:
                    cell.paragraphs[0].paragraph_format.space_before = Pt(0)
                    cell.paragraphs[0].paragraph_format.space_after = Pt(0)
                    cell.paragraphs[0].paragraph_format.line_spacing = 1.15
            set_table_geometry(table, [900, 8460])
            set_table_borders(table, color=BORDER, size="3")

    document.add_page_break()
    document.add_heading("Appendix A - Niche-specific danger areas", level=1)
    p = document.add_paragraph(
        "These examples show why a shared clipping engine still needs separate evaluation, configuration, policy, and messaging for each niche."
    )
    p.paragraph_format.space_after = Pt(10)

    for niche, risk in NICHE_WATCHOUTS:
        p = document.add_paragraph()
        p.paragraph_format.left_indent = Inches(0.18)
        p.paragraph_format.first_line_indent = Inches(-0.18)
        p.paragraph_format.space_after = Pt(5)
        p.paragraph_format.keep_together = True
        lead = p.add_run(f"{niche}: ")
        set_run_font(lead, size=10.5, color=NAVY, bold=True)
        rest = p.add_run(risk)
        set_run_font(rest, size=10.5, color="202124")

    document.add_heading("Critical operating principle", level=2)
    p = document.add_paragraph()
    p.paragraph_format.space_before = Pt(4)
    p.paragraph_format.space_after = Pt(0)
    lead = p.add_run("Do not treat every niche as one product configuration. ")
    set_run_font(lead, size=11, color=NAVY, bold=True)
    rest = p.add_run(
        "The infrastructure can remain shared, but clip selection, vocabulary, framing, templates, safety, compliance, evaluation, onboarding, and marketing require a validated profile for every niche."
    )
    set_run_font(rest, size=11, color="202124")

    OUT_DIR.mkdir(parents=True, exist_ok=True)
    document.save(OUT_PATH)
    print(f"Created {OUT_PATH}")
    print(f"Categories: {len(categories)}")
    print(f"Problems: {problem_count}")


if __name__ == "__main__":
    build_document()
