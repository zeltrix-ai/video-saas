from pathlib import Path
from datetime import date
import re

from docx import Document
from docx.enum.table import WD_ALIGN_VERTICAL
from docx.enum.text import WD_ALIGN_PARAGRAPH, WD_TAB_ALIGNMENT
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.shared import Inches, Pt, RGBColor

import build_product_problem_register as source


OUT_DIR = Path(r"E:\Clip SAAS\deliverables")
OUT_PATH = OUT_DIR / "Clip_SaaS_684_Problem_Solution_Playbook.docx"

NAVY = "203748"
BLUE = "2E74B5"
DARK_BLUE = "1F4D78"
MUTED = "666666"
GOLD = "A36A00"
PALE_BLUE = "E8EEF5"
PALE_GOLD = "FFF5DD"
LIGHT_GRAY = "F2F4F7"
BORDER = "C9D2DC"
WHITE = "FFFFFF"
INK = "202124"


CATEGORY_OWNER = {
    "Product foundation": "Founder + Product",
    "Niche selection": "Founder + Product Research",
    "Customer discovery": "Product Research",
    "Competitive research": "Product + Growth",
    "Product scope": "Product + Engineering",
    "Requirements management": "Product Operations",
    "Business formation": "Founder + Legal/Finance",
    "Brand and positioning": "Brand + Product Marketing",
    "Legal and policy": "Legal + Product",
    "Privacy": "Privacy + Security",
    "Development setup": "Engineering",
    "Architecture": "Engineering Lead",
    "Authentication and accounts": "Engineering + Security",
    "Teams and permissions": "Engineering + Security",
    "Video ingestion": "Media Engineering",
    "Media compatibility": "Media Engineering",
    "Storage and file lifecycle": "Platform + Privacy",
    "Processing pipeline": "Media Platform",
    "Transcription": "ML + Media Engineering",
    "Language support": "ML + Localization",
    "AI highlight detection": "ML + Product",
    "AI reliability": "ML + Safety",
    "Clip scoring and ranking": "ML + Product",
    "Captions": "Media + Accessibility",
    "Reframing and subject tracking": "Computer Vision + Media",
    "Editing experience": "Product Design + Engineering",
    "Templates and branding": "Design Systems + Media",
    "Audio": "Media Engineering",
    "Exporting": "Media Engineering",
    "Social publishing": "Integrations + Product",
    "Content safety and abuse": "Trust & Safety",
    "Security": "Security Engineering",
    "Database and data integrity": "Platform Engineering",
    "Billing and subscriptions": "Billing + Finance",
    "Unit economics": "Finance + Product",
    "Performance and scalability": "Platform Engineering",
    "Reliability": "Site Reliability Engineering",
    "User experience": "Product Design + Research",
    "Accessibility": "Accessibility + Product",
    "Mobile and browser support": "Frontend + QA",
    "Testing": "Engineering + QA",
    "Quality assurance": "QA + Product",
    "Analytics": "Data + Product",
    "Observability": "Site Reliability Engineering",
    "Administration and internal tools": "Operations + Engineering",
    "Marketing site": "Growth + Web Engineering",
    "Search and content marketing": "Content + Growth",
    "Sales and partnerships": "Sales + Partnerships",
    "Customer support": "Customer Support + Product",
    "Launch preparation": "Launch Program Lead",
    "Launch-day problems": "Incident Commander + Launch Team",
    "Post-launch operation": "Operations + Product",
    "Per-niche validation checklist": "Niche Lead + Cross-functional Review",
}


DOMAIN_CONTROL = {
    "Product foundation": (
        "Convert the assumption into a written, testable product decision; validate it with target users and paid-pilot behavior before committing scope.",
        "An approved decision record links customer evidence to a measurable MVP outcome.",
    ),
    "Niche selection": (
        "Create a separate niche profile, score demand, workflow fit, risk, integrations, and economics, then sequence niches instead of launching all at once.",
        "The niche has a scored profile, named owner, and an explicit go, hold, or reject decision.",
    ),
    "Customer discovery": (
        "Observe the real workflow, quantify the current cost and failure points, and validate claims through behavior or payment rather than stated interest alone.",
        "Interview notes, workflow evidence, and pilot behavior support the requirement.",
    ),
    "Competitive research": (
        "Maintain a dated competitor benchmark using identical source videos, task completion time, output quality, pricing, and switching friction.",
        "A reproducible benchmark and current comparison sheet support the product decision.",
    ),
    "Product scope": (
        "Write an explicit MVP boundary and measurable acceptance criterion, then reject additions that do not support the primary customer outcome.",
        "The scoped behavior passes its acceptance test and the release gate has no unresolved ambiguity.",
    ),
    "Requirements management": (
        "Record the requirement, rationale, owner, dependencies, failure behavior, and acceptance test in the tracked product specification.",
        "The requirement is traceable from decision through implementation and passing test evidence.",
    ),
    "Business formation": (
        "Resolve the matter with qualified legal, tax, or finance guidance; document ownership, registrations, contracts, and recurring compliance duties.",
        "Signed records and an owner-controlled compliance calendar are stored in the company repository.",
    ),
    "Brand and positioning": (
        "Test the message and identity with each priority niche, anchor claims in demonstrated outcomes, and keep one master brand with niche-specific proof.",
        "Target users understand the promise and every public claim has supporting evidence.",
    ),
    "Legal and policy": (
        "Map the applicable rights and obligations, implement contract and product controls, and obtain qualified legal review before enabling the risky workflow.",
        "Approved policy text, operational procedures, and product enforcement are all in place.",
    ),
    "Privacy": (
        "Minimize collected data, document every processor and retention path, provide user controls, and test deletion and export end to end.",
        "The data-flow map and privacy tests prove collection, access, retention, export, and deletion behavior.",
    ),
    "Development setup": (
        "Automate and document a reproducible development environment with pinned dependencies, validated configuration, protected secrets, and representative fixtures.",
        "A clean machine can build, test, and run the project from the documented setup.",
    ),
    "Architecture": (
        "Define a simple service boundary and durable job contract with idempotency, retries, isolation, capacity limits, and a documented migration path.",
        "Architecture tests and failure drills prove recovery without duplicate work or data loss.",
    ),
    "Authentication and accounts": (
        "Use a proven identity provider or hardened auth implementation, normalize identities, protect recovery flows, and test abuse and session edge cases.",
        "Security tests cover login, recovery, session expiry, enumeration, rate limits, and account linking.",
    ),
    "Teams and permissions": (
        "Enforce workspace isolation and least privilege at the data layer, centralize authorization, and log every membership and ownership change.",
        "Automated cross-tenant tests and audit logs prove unauthorized access is denied.",
    ),
    "Video ingestion": (
        "Use resumable uploads, server-side media inspection, quarantine, integrity checks, and explicit limits before accepting a file into processing.",
        "Representative normal, interrupted, mislabeled, corrupt, and oversized uploads pass the ingestion test matrix.",
    ),
    "Media compatibility": (
        "Publish a supported-media contract, normalize accepted inputs to a canonical format, and test a maintained corpus of real-world files.",
        "The compatibility corpus passes with correct timing, orientation, color, audio, and metadata.",
    ),
    "Storage and file lifecycle": (
        "Define asset states, encryption, tenancy boundaries, retention, deletion, backup behavior, and lifecycle jobs with auditable transitions.",
        "Lifecycle tests prove correct access, expiration, deletion propagation, and recovery behavior.",
    ),
    "Processing pipeline": (
        "Model processing as durable, idempotent stages with explicit state, timeouts, retries, dead-letter handling, and per-stage telemetry.",
        "Failure injection shows jobs resume safely and never create duplicate outputs or charges.",
    ),
    "Transcription": (
        "Benchmark transcription on representative niche audio, preserve timestamps and confidence, and provide correction or fallback for low-confidence segments.",
        "The evaluation set meets approved word-error, timing, speaker, and terminology thresholds.",
    ),
    "Language support": (
        "Define supported locales, build native-speaker evaluation sets, localize the complete workflow, and fall back safely when confidence is low.",
        "Native reviewers approve accuracy, layout, terminology, and failure behavior for each launched locale.",
    ),
    "AI highlight detection": (
        "Create a labeled niche benchmark, define what makes a valuable and safe clip, score candidate outputs, and retain human correction controls.",
        "Blind evaluation meets the niche acceptance target without violating context or safety rules.",
    ),
    "AI reliability": (
        "Constrain model inputs and outputs, validate structured results, track confidence and versions, and provide deterministic fallbacks or human review.",
        "Adversarial and regression evaluations pass, and every model failure produces a safe recoverable state.",
    ),
    "Clip scoring and ranking": (
        "Define a transparent scoring rubric per niche, calibrate it on accepted and rejected examples, and expose feedback for continuous evaluation.",
        "Top-ranked clips outperform the baseline on blind human acceptance and correction-time measures.",
    ),
    "Captions": (
        "Generate captions from timestamped words, enforce readable line and safe-area rules, and provide correction, styling, and accessibility checks.",
        "Caption timing, text, line breaks, contrast, and export placement pass the reference suite.",
    ),
    "Reframing and subject tracking": (
        "Detect the niche-relevant subject, smooth the crop path, preserve safe areas, and let users override framing when confidence falls.",
        "Representative footage retains the intended subject without jitter, clipping, or unreadable overlays.",
    ),
    "Editing experience": (
        "Design the shortest recoverable editing flow, autosave non-destructively, expose undo and previews, and test it with novice and expert users.",
        "Users complete the core edit and export task within the agreed usability target without losing work.",
    ),
    "Templates and branding": (
        "Use validated, versioned templates with safe zones, brand-token constraints, preview parity, and fallbacks for missing assets.",
        "The template matrix renders correctly across supported ratios, languages, and brand combinations.",
    ),
    "Audio": (
        "Analyze levels and tracks, apply bounded processing, preserve sync, and offer preview and manual override for uncertain results.",
        "The audio corpus passes loudness, sync, clipping, channel, and intelligibility checks.",
    ),
    "Exporting": (
        "Define export profiles, validate duration and media integrity, make jobs retryable, and verify the final file on target platforms.",
        "Every supported profile passes automated inspection and real-platform upload tests.",
    ),
    "Social publishing": (
        "Treat publishing as an idempotent integration workflow with explicit permissions, validation, rate-limit handling, retries, and reconciliation.",
        "Sandbox and live-canary tests prove correct account, metadata, scheduling, status, and duplicate prevention.",
    ),
    "Content safety and abuse": (
        "Define prohibited uses, combine automated detection with reporting and review, preserve evidence, and enforce proportionate account actions.",
        "Safety scenarios pass detection, escalation, appeal, retention, and enforcement tests.",
    ),
    "Security": (
        "Apply threat modeling, least privilege, secure defaults, dependency scanning, encryption, rate limits, and tested incident response.",
        "Critical findings are closed and penetration, dependency, secret, and incident-response checks pass.",
    ),
    "Database and data integrity": (
        "Enforce constraints and transactions, make migrations reversible, protect tenancy boundaries, and continuously test backup and restore.",
        "Integrity tests and a timed restore prove consistent data with no cross-tenant exposure.",
    ),
    "Billing and subscriptions": (
        "Use an immutable usage and billing ledger, make webhooks idempotent, reconcile provider records, and publish clear limits and recovery paths.",
        "Invoice, upgrade, downgrade, retry, refund, tax, and reconciliation scenarios balance exactly.",
    ),
    "Unit economics": (
        "Measure cost per input minute, job, storage period, support event, and acquisition channel; enforce margins through quotas and pricing.",
        "A sensitivity model shows acceptable margin at expected and stress-case usage.",
    ),
    "Performance and scalability": (
        "Set service-level objectives and budgets, load-test realistic media and concurrency, isolate bottlenecks, and add backpressure before scaling.",
        "Capacity tests meet latency and throughput targets with documented headroom and cost.",
    ),
    "Reliability": (
        "Define service-level objectives, remove single points of failure, test backup and rollback, and rehearse incident response with clear ownership.",
        "Failure drills meet recovery targets without unacceptable data loss or duplicate processing.",
    ),
    "User experience": (
        "Prototype the complete journey, test it with representative users, simplify high-friction steps, and provide clear status and recovery guidance.",
        "Usability tests meet task-success, comprehension, and recovery targets for each primary persona.",
    ),
    "Accessibility": (
        "Build to WCAG-aligned requirements, support keyboard and assistive technology, and test contrast, focus, captions, labels, and motion.",
        "Automated checks and manual assistive-technology testing pass for every critical journey.",
    ),
    "Mobile and browser support": (
        "Publish a support matrix, use progressive enhancement, and run automated plus device-level tests for uploads, editing, and export.",
        "Every supported browser and device completes the critical-path regression suite.",
    ),
    "Testing": (
        "Create a risk-based test pyramid with representative media fixtures, deterministic mocks, integration coverage, and release-blocking regression checks.",
        "The required suites pass reliably and each critical failure mode has an automated test.",
    ),
    "Quality assurance": (
        "Define objective quality rubrics, maintain golden inputs and outputs, run cross-functional release review, and track escaped defects.",
        "The release meets quality thresholds and has no unresolved release-blocking defects.",
    ),
    "Analytics": (
        "Create an event dictionary tied to decisions, validate instrumentation, protect user data, and monitor funnel and quality metrics by niche.",
        "Events reconcile with source records and dashboards answer the defined product questions.",
    ),
    "Observability": (
        "Instrument traces, metrics, and privacy-safe logs around every critical job stage; define actionable alerts and diagnostic runbooks.",
        "A staged failure is detected, diagnosed, and routed to the correct owner within the target time.",
    ),
    "Administration and internal tools": (
        "Build least-privilege, audited operational tools with confirmation, reason capture, safe defaults, and reversible actions.",
        "Role tests and audit review prove staff can resolve cases without unauthorized access or silent changes.",
    ),
    "Marketing site": (
        "Build fast, accessible, evidence-based niche journeys with accurate claims, clear pricing, privacy controls, and measurable conversion events.",
        "Performance, accessibility, legal, analytics, and conversion checks pass before traffic is sent.",
    ),
    "Search and content marketing": (
        "Create original niche content from verified expertise, map it to customer intent, and maintain quality, attribution, and update ownership.",
        "Content earns qualified engagement or leads without policy violations, factual errors, or duplicate pages.",
    ),
    "Sales and partnerships": (
        "Define qualification, approved claims, security and legal review, integration ownership, and a repeatable handoff from sale to delivery.",
        "Signed commitments match product capability and every dependency has an accountable owner and date.",
    ),
    "Customer support": (
        "Instrument self-service and support workflows, define severity and escalation, protect customer data, and feed recurring causes into product fixes.",
        "Support meets response targets and recurring issues have tracked root-cause actions.",
    ),
    "Launch preparation": (
        "Use a cross-functional launch checklist with owners, evidence, capacity and incident rehearsals, rollback criteria, and a go/no-go review.",
        "Every launch-blocking item is closed or explicitly accepted by the accountable owner.",
    ),
    "Launch-day problems": (
        "Run an incident-command structure with live telemetry, support triage, controlled changes, customer communication, and a tested rollback path.",
        "The team can detect, decide, communicate, mitigate, and reconcile the scenario in rehearsal.",
    ),
    "Post-launch operation": (
        "Operate a weekly risk and metric review, prioritize root causes, manage capacity and vendors, and convert incidents and feedback into owned work.",
        "Trends, actions, owners, deadlines, and verified outcomes are recorded in the operating review.",
    ),
    "Per-niche validation checklist": (
        "Complete the task inside a versioned niche profile using representative evidence, then require product, ML, legal, and operations sign-off where applicable.",
        "The niche profile contains evidence, thresholds, owners, and an explicit launch decision.",
    ),
}


def clean_subject(problem):
    text = problem.strip().rstrip(".")
    match = re.match(r"(.+?)\s+may\s+(?:not\s+)?(?:be\s+)?(.+)$", text, flags=re.I)
    if match:
        subject = match.group(1).strip()
    else:
        subject = text
    return subject[0].lower() + subject[1:] if subject else "the risk"


def tailored_solution(category, problem):
    lower = problem.lower()
    subject = clean_subject(problem)
    base_action, base_evidence = DOMAIN_CONTROL[category]

    if category == "Per-niche validation checklist":
        return niche_solution(problem)

    if category == "Content safety and abuse":
        if "false positives" in lower or "legitimate journalism" in lower:
            return (
                "Calibrate moderation on allowed and prohibited examples, preserve a documented exception policy, and provide timely human review and appeal for disputed decisions.",
                "Precision and recall meet the safety target and the appeal drill resolves legitimate content correctly.",
            )
        if "human review" in lower:
            return (
                "Minimize reviewer exposure with automated triage, blurred or sampled previews, access controls, rotation, wellness support, and a clear escalation path.",
                "Reviewer-safety procedures pass operational review and exposure is limited and auditable.",
            )
        if "appeals" in lower:
            return (
                "Implement a documented enforcement ladder with evidence retention, user notice, appeal deadlines, independent review, and reversible account actions.",
                "A full enforcement-and-appeal simulation completes with correct records and outcomes.",
            )
        if "new accounts" in lower:
            return (
                "Detect repeat abuse through privacy-respecting risk signals, progressive friction, rate limits, and linked-case review instead of relying on one account identifier.",
                "Red-team attempts cannot cheaply resume abuse and legitimate users retain an appeal route.",
            )
        if "malware" in lower or "phishing" in lower:
            return (
                "Scan shared assets and links, isolate downloads, restrict executable content, add abuse reporting, and revoke malicious shares quickly with audit evidence.",
                "Malware and phishing simulations are blocked, alerted, and removed within the response target.",
            )
        if "misrepresent" in lower or "misinformation" in lower:
            return (
                "Detect risky context removal and deceptive claims, preserve source traceability, require review for high-impact domains, and enforce niche-specific misinformation policy.",
                "Adversarial examples are flagged and reviewers can trace each clip back to its source context.",
            )
        return (
            "Add the scenario to the abuse taxonomy, combine automated detection with reporting and trained review, preserve evidence, and enforce proportionate account actions.",
            "The scenario passes detection, escalation, appeal, retention, and enforcement tests.",
        )

    # Cross-cutting controls take precedence over category defaults.
    if "urgent need" in lower or "inconvenience" in lower:
        return (
            "Quantify the frequency, cost, delay, and consequences of the current workaround, then require paid-pilot behavior that proves the problem is urgent enough to switch for.",
            "Target customers repeatedly use and pay for the core outcome without being pushed by the team.",
        )
    if "difficult to remember or spell" in lower:
        return (
            "Test a short list of names for unaided recall, spelling, pronunciation, domain and handle availability, and trademark conflict before selecting one.",
            "The chosen name passes user recall testing and documented legal and availability checks.",
        )
    if any(k in lower for k in ("copyright", "trademark", "licensed music", "third-party rights", "content they do not own", "ownership")):
        return (
            "Verify ownership and permitted uses at upload and publishing, record license/consent evidence, provide takedown handling, and block unsupported rights scenarios.",
            "A rights checklist, retained evidence, and takedown drill pass legal review.",
        )
    if any(k in lower for k in ("privacy", "personal data", "confidential", "sensitive", "retention", "deletion", "biometric", "minors", "children")):
        return (
            "Map the data and legal basis, minimize collection, restrict access, define retention and deletion, and test the control across every processor and backup.",
            "The privacy review and end-to-end lifecycle test show no unowned or orphaned data.",
        )
    if any(k in lower for k in ("secrets", "token", "brute-force", "enumeration", "insecure", "unauthorized", "vulnerable", "cross-site", "injection", "account recovery")):
        return (
            "Threat-model this path, enforce least privilege and secure storage, add validation and rate limits, and cover it with automated abuse tests and monitoring.",
            "Security review and adversarial tests pass with actionable alerts enabled.",
        )
    if any(k in lower for k in ("duplicate clips", "duplicate charges", "idempotent", "retried jobs", "webhook")):
        return (
            "Introduce stable idempotency keys, transactional state transitions, deduplication, and reconciliation so retries cannot repeat outputs, actions, or charges.",
            "Repeated and out-of-order requests produce one correct, reconciled result.",
        )
    if any(k in lower for k in ("backup", "restore", "data loss", "server restarts", "rollback", "disaster")):
        return (
            "Set recovery objectives, automate protected backups and state checkpoints, and rehearse restore and rollback using production-like data and permissions.",
            "A timed recovery drill meets the approved recovery and data-loss targets.",
        )
    if any(k in lower for k in ("pricing", "willingness to pay", "unit economics", "processing costs", "profit", "margin", "expensive")):
        return (
            "Measure real usage and cost drivers, test price and limits with paying customers, and model expected and stress-case margin before committing the offer.",
            "Paid-pilot evidence and the sensitivity model meet the approved margin threshold.",
        )
    if any(k in lower for k in ("unclear", "not be defined", "not be measurable", "subjective", "vary between", "inconsistent")):
        return (
            f"Define {subject} as a written, measurable standard with examples, boundaries, an owner, and a release-blocking acceptance test.",
            "Stakeholders approve the standard and representative cases pass its acceptance test.",
        )
    if any(k in lower for k in ("missing", "absent", "may not exist", "unavailable")):
        return (
            f"Implement and document {subject}, assign a permanent owner, add monitoring where applicable, and verify the complete workflow before it becomes a dependency.",
            "The capability exists in production-like conditions and its owner has signed the check.",
        )
    if any(k in lower for k in ("fail", "crash", "timeout", "time out", "interrupt", "outage", "unavailable", "not arrive", "not fit")):
        return (
            "Design explicit failure handling with validation, bounded retries, saved progress, fallback or rollback, user-visible status, and operational alerts.",
            "Failure-injection tests recover safely without lost work, duplicate actions, or silent errors.",
        )
    if any(k in lower for k in ("incorrect", "inaccurate", "quality", "drift", "misidentify", "misleading", "hallucinat", "context")):
        return (
            "Create representative labeled examples, define an objective quality and safety threshold, evaluate every version, and route low-confidence cases to correction or review.",
            "Blind regression evaluation meets the approved threshold and records failure categories.",
        )
    if any(k in lower for k in ("slow", "latency", "capacity", "scale", "concurrency", "queue", "processing time")):
        return (
            "Set latency and throughput objectives, load-test realistic files and concurrency, add quotas and backpressure, and scale the measured bottleneck with cost controls.",
            "Stress tests meet the service objective with documented capacity and cost headroom.",
        )
    if any(k in lower for k in ("upload", "file size", "mime", "codec", "format", "frame rate", "orientation", "cloud-import")):
        return (
            "Publish an input contract, inspect the actual media server-side, use resumable transfer and canonical normalization, and test representative valid and hostile files.",
            "The media compatibility matrix passes, including interruption and corruption cases.",
        )
    if any(k in lower for k in ("export", "aspect ratio", "resolution", "bitrate", "render")):
        return (
            "Define versioned export profiles with safe-area and integrity checks, render deterministic fixtures, and verify the files on each target platform.",
            "Automated inspection and target-platform uploads pass for every supported profile.",
        )
    if any(k in lower for k in ("publish", "social platform", "platform api", "rate limit", "scheduled")):
        return (
            "Validate account and metadata before publishing, use idempotent jobs with rate-limit handling, reconcile platform status, and provide retry or manual fallback.",
            "Sandbox and canary publishing complete without wrong-account, duplicate, or unknown-state errors.",
        )
    if any(k in lower for k in ("understand", "confus", "difficult to use", "workflow", "onboarding", "interface", "manual correction")):
        return (
            "Prototype the end-to-end task, test it with representative users, simplify the confusing step, and add contextual guidance plus recoverable defaults.",
            "Usability testing meets the agreed task-success and comprehension threshold.",
        )
    if any(k in lower for k in ("competitor", "switching cost", "addressable market", "market", "urgent need", "paying customer")):
        return (
            "Collect current market evidence, compare the complete workflow using identical inputs, and validate differentiation through paid adoption rather than stated preference.",
            "A dated benchmark and customer behavior support the go-to-market decision.",
        )
    return base_action, base_evidence


def niche_solution(problem):
    lower = problem.lower()
    if "valuable clip" in lower or "highlight-quality" in lower or "acceptance rate" in lower:
        return (
            "Have niche experts and target users label representative source videos, turn accepted and rejected examples into a scoring rubric, and benchmark the model against it.",
            "The niche benchmark reaches its approved blind-review acceptance target.",
        )
    if any(k in lower for k in ("buyer", "user, approver", "willingness to pay", "billing unit", "unit economics")):
        return (
            "Interview each buying role, run a paid pilot, measure usage and service cost, and document who pays, what unit feels fair, and what margin remains.",
            "Paid behavior and a niche-level economic model support the commercial decision.",
        )
    if any(k in lower for k in ("source-video length", "video and audio formats", "recording tools", "processing time")):
        return (
            "Collect a representative corpus from real niche workflows, record its technical distribution, and turn the findings into supported-input and performance requirements.",
            "The corpus is versioned and passes the niche compatibility and timing suite.",
        )
    if any(k in lower for k in ("dictionary", "transcription benchmarks", "language", "accent", "localization")):
        return (
            "Build a reviewer-approved terminology and language corpus, benchmark transcription by condition, and add vocabulary or model configuration for recurring errors.",
            "Native or domain-expert review meets the approved accuracy threshold.",
        )
    if any(k in lower for k in ("clip lengths", "hook styles", "context", "caption density", "aspect ratios", "templates", "visual styles", "framing")):
        return (
            "Run structured preference tests on real niche content, document accepted and rejected examples, and encode the result in a versioned niche presentation profile.",
            "Target users approve the profile and sample exports pass blind review.",
        )
    if any(k in lower for k in ("prohibited", "disclaimers", "privacy regulations", "professional regulations", "minors", "sensitive personal", "copyrighted", "licensed music", "material harm", "must never invent", "moderation")):
        return (
            "Complete a niche legal and safety review, encode prohibited outputs and required disclosures in policy and product controls, and test known dangerous scenarios.",
            "Qualified reviewers approve the policy and the red-team suite passes.",
        )
    if any(k in lower for k in ("publishing destinations", "platform-account", "posting metadata", "publishing times")):
        return (
            "Observe real publishing workflows, verify platform permissions and metadata rules, and configure destination-specific defaults, scheduling, and validation.",
            "A pilot publishes correctly to every supported destination and account type.",
        )
    if any(k in lower for k in ("collaboration", "approval", "brand-kit", "confidentiality", "storage and retention")):
        return (
            "Map roles, approvals, asset boundaries, confidentiality, and retention with pilot teams, then encode least-privilege workflow defaults in the niche profile.",
            "The pilot completes its review flow with correct access and lifecycle behavior.",
        )
    if any(k in lower for k in ("competitors", "switching costs", "integrations", "usable apis")):
        return (
            "Benchmark the existing workflow, verify integration APIs with a technical spike, and quantify migration effort before promising the niche integration.",
            "The benchmark and spike prove a supportable differentiation and integration path.",
        )
    if any(k in lower for k in ("onboarding", "demo inputs", "landing-page", "help documentation")):
        return (
            "Create the asset from real niche language and examples, test comprehension with target users, and version it alongside the niche configuration.",
            "Target users complete the intended journey without assisted explanation.",
        )
    if any(k in lower for k in ("niche experts", "pilot customers")):
        return (
            "Recruit participants using explicit qualification criteria, secure consent and expectations, and maintain a balanced evaluation panel plus paid pilot cohort.",
            "The required roles are represented and scheduled for repeatable evaluation.",
        )
    if any(k in lower for k in ("publishing rate", "content performance", "rejected", "correction time")):
        return (
            "Instrument the full clip funnel, define the metric and denominator, capture rejection reasons, and review results by niche without exposing customer content.",
            "The dashboard reconciles to source events and supports a documented product decision.",
        )
    if any(k in lower for k in ("tune prompts", "separate model", "separate templates", "separate moderation")):
        return (
            "Compare shared and niche-specific configurations on regression sets for every launched niche, then isolate only the component that improves results without cross-niche harm.",
            "The chosen configuration wins the benchmark and all cross-niche regressions pass.",
        )
    if "supportable, profitable, and safe" in lower:
        return (
            "Run a final cross-functional gate covering demand, quality, safety, compliance, reliability, support load, and unit economics; launch only with explicit approvals.",
            "The signed niche scorecard records a go, limited pilot, hold, or reject decision.",
        )
    return DOMAIN_CONTROL["Per-niche validation checklist"]


def set_cell_text(cell, text, *, size=8.6, color=INK, bold=False, align=None):
    cell.text = ""
    p = cell.paragraphs[0]
    p.paragraph_format.space_before = Pt(0)
    p.paragraph_format.space_after = Pt(0)
    p.paragraph_format.line_spacing = 1.05
    if align is not None:
        p.alignment = align
    run = p.add_run(text)
    source.set_run_font(run, size=size, color=color, bold=bold)


def set_no_split(row):
    tr_pr = row._tr.get_or_add_trPr()
    cant_split = OxmlElement("w:cantSplit")
    tr_pr.append(cant_split)


def add_solution_cell(cell, action, evidence):
    cell.text = ""
    p = cell.paragraphs[0]
    p.paragraph_format.space_before = Pt(0)
    p.paragraph_format.space_after = Pt(0)
    p.paragraph_format.line_spacing = 1.05
    label = p.add_run("Action: ")
    source.set_run_font(label, size=8.5, color=DARK_BLUE, bold=True)
    body = p.add_run(action)
    source.set_run_font(body, size=8.5, color=INK)
    p.add_run("\n")
    label = p.add_run("Done when: ")
    source.set_run_font(label, size=8.3, color=GOLD, bold=True)
    body = p.add_run(evidence)
    source.set_run_font(body, size=8.3, color=INK)


def add_header_footer(document):
    section = document.sections[0]
    header = section.header
    p = header.paragraphs[0]
    p.alignment = WD_ALIGN_PARAGRAPH.LEFT
    p.paragraph_format.space_after = Pt(0)
    r = p.add_run("CLIP SAAS  |  PROBLEM-SOLUTION PLAYBOOK")
    source.set_run_font(r, size=8.5, color=MUTED, bold=True)

    footer = section.footer
    footer_p = footer.paragraphs[0]
    footer_p.paragraph_format.space_after = Pt(0)
    footer_p.paragraph_format.tab_stops.add_tab_stop(Inches(6.5), WD_TAB_ALIGNMENT.RIGHT)
    r = footer_p.add_run("Build by closing evidence-backed risks")
    source.set_run_font(r, size=8, color=MUTED)
    r = footer_p.add_run("\tPage ")
    source.set_run_font(r, size=8, color=MUTED)
    source.add_page_field(footer_p, "PAGE")


def add_cover(document):
    for _ in range(6):
        p = document.add_paragraph()
        p.paragraph_format.space_after = Pt(0)

    p = document.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_after = Pt(18)
    r = p.add_run("BUILD OPERATIONS")
    source.set_run_font(r, size=10.5, color=GOLD, bold=True)

    p = document.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_after = Pt(8)
    r = p.add_run("Clip SaaS")
    source.set_run_font(r, size=30, color=NAVY, bold=True)

    p = document.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_after = Pt(24)
    r = p.add_run("684-Problem Solution Playbook")
    source.set_run_font(r, size=16, color=DARK_BLUE)

    p = document.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_after = Pt(80)
    r = p.add_run("Actionable controls and completion evidence from project setup through launch and niche rollout")
    source.set_run_font(r, size=11, color=MUTED, italic=True)

    p = document.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    p.paragraph_format.space_after = Pt(4)
    r = p.add_run("Prepared for the founding, product, engineering, ML, legal, growth, and operations teams")
    source.set_run_font(r, size=9.5, color=MUTED)

    p = document.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    r = p.add_run(date.today().strftime("%B %d, %Y"))
    source.set_run_font(r, size=10, color=NAVY, bold=True)
    document.add_page_break()


def add_intro(document):
    document.add_heading("How to use this playbook", level=1)
    p = document.add_paragraph(
        "Each row pairs one identified project risk with the control needed to reduce it and the evidence required to close it. Work in ID order unless a safety, legal, security, privacy, or data-integrity risk blocks earlier progress."
    )
    p.paragraph_format.space_after = Pt(10)

    rows = [
        ("Action", "The concrete control, decision, implementation, test, or operating process to establish."),
        ("Done when", "The minimum evidence needed before the risk can be marked controlled."),
        ("Owner", "The accountable function for coordinating closure; supporting teams still participate."),
        ("Rule", "No problem is closed by discussion alone. Attach evidence and record the decision."),
    ]
    for label, detail in rows:
        p = document.add_paragraph()
        p.paragraph_format.left_indent = Inches(0.18)
        p.paragraph_format.first_line_indent = Inches(-0.18)
        p.paragraph_format.space_after = Pt(5)
        lead = p.add_run(f"{label}: ")
        source.set_run_font(lead, size=9.5, color=DARK_BLUE, bold=True)
        body = p.add_run(detail)
        source.set_run_font(body, size=9.5, color=INK)

    document.add_heading("Build sequence", level=2)
    phases = [
        ("Phase 1", "Problems 1-120", "Validate demand, niche strategy, scope, company, legal, and privacy foundations."),
        ("Phase 2", "Problems 121-360", "Build the core platform, media pipeline, AI evaluation system, editing, export, and publishing."),
        ("Phase 3", "Problems 361-624", "Harden safety, security, data, billing, reliability, UX, go-to-market, support, and launch operations."),
        ("Phase 4", "Problems 625-684", "Complete the 60-point validation gate separately for every niche before launch."),
    ]
    table = document.add_table(rows=1, cols=3)
    table.style = "Table Grid"
    for i, text in enumerate(("Phase", "Coverage", "Gate")):
        set_cell_text(table.rows[0].cells[i], text, size=9, color=NAVY, bold=True, align=WD_ALIGN_PARAGRAPH.CENTER if i < 2 else WD_ALIGN_PARAGRAPH.LEFT)
        source.set_cell_shading(table.rows[0].cells[i], PALE_BLUE)
    source.set_repeat_table_header(table.rows[0])
    for phase, coverage, gate in phases:
        cells = table.add_row().cells
        set_cell_text(cells[0], phase, size=9, color=DARK_BLUE, bold=True, align=WD_ALIGN_PARAGRAPH.CENTER)
        set_cell_text(cells[1], coverage, size=9, align=WD_ALIGN_PARAGRAPH.CENTER)
        set_cell_text(cells[2], gate, size=9)
        set_no_split(table.rows[-1])
    source.set_table_geometry(table, [1300, 1700, 6360])
    source.set_table_borders(table, color=BORDER, size="3")
    for row in table.rows:
        for cell in row.cells:
            source.set_cell_margins(cell, top=90, bottom=90, start=120, end=120)
            cell.vertical_alignment = WD_ALIGN_VERTICAL.CENTER

    document.add_heading("Closure discipline", level=2)
    p = document.add_paragraph()
    p.paragraph_format.space_before = Pt(2)
    p.paragraph_format.space_after = Pt(0)
    r = p.add_run("Open -> Owned -> Implemented -> Verified -> Monitored. ")
    source.set_run_font(r, size=10.5, color=NAVY, bold=True)
    r = p.add_run(
        "If evidence is missing, the item remains open. Reopen it whenever the niche, vendor, model, architecture, regulation, pricing, or platform behavior changes."
    )
    source.set_run_font(r, size=10.5, color=INK)


def part_for_id(problem_id):
    if problem_id <= 120:
        return "Part I - Strategy, validation, and governance"
    if problem_id <= 360:
        return "Part II - Product architecture and media intelligence"
    if problem_id <= 624:
        return "Part III - Delivery, operations, and commercialization"
    return "Part IV - Per-niche validation"


def add_category_pages(document, category_number, category, problems, start_id):
    owner = CATEGORY_OWNER[category]
    chunks = [problems[i:i + 8] for i in range(0, len(problems), 8)]
    running_id = start_id
    for chunk_index, chunk in enumerate(chunks):
        document.add_page_break()
        if chunk_index == 0:
            document.add_heading(f"{category_number}. {category}", level=2)
        else:
            document.add_heading(f"{category_number}. {category} (continued {chunk_index + 1} of {len(chunks)})", level=2)

        p = document.add_paragraph()
        p.paragraph_format.space_after = Pt(7)
        label = p.add_run("Primary owner: ")
        source.set_run_font(label, size=9, color=MUTED, bold=True)
        value = p.add_run(owner)
        source.set_run_font(value, size=9, color=NAVY, bold=True)

        table = document.add_table(rows=1, cols=3)
        table.style = "Table Grid"
        for i, text in enumerate(("ID", "Problem", "Solution and verification")):
            align = WD_ALIGN_PARAGRAPH.CENTER if i == 0 else WD_ALIGN_PARAGRAPH.LEFT
            set_cell_text(table.rows[0].cells[i], text, size=8.8, color=NAVY, bold=True, align=align)
            source.set_cell_shading(table.rows[0].cells[i], PALE_BLUE)
        source.set_repeat_table_header(table.rows[0])

        for problem in chunk:
            action, evidence = tailored_solution(category, problem)
            cells = table.add_row().cells
            set_cell_text(cells[0], str(running_id), size=8.7, color=DARK_BLUE, bold=True, align=WD_ALIGN_PARAGRAPH.CENTER)
            set_cell_text(cells[1], problem, size=8.6)
            add_solution_cell(cells[2], action, evidence)
            for cell in cells:
                source.set_cell_margins(cell, top=85, bottom=85, start=105, end=105)
                cell.vertical_alignment = WD_ALIGN_VERTICAL.CENTER
            set_no_split(table.rows[-1])
            running_id += 1

        source.set_table_geometry(table, [650, 3150, 5560])
        source.set_table_borders(table, color=BORDER, size="3")
        for cell in table.rows[0].cells:
            source.set_cell_margins(cell, top=95, bottom=95, start=105, end=105)
            cell.vertical_alignment = WD_ALIGN_VERTICAL.CENTER
    return running_id


def configure_document(document):
    source.configure_styles(document)
    for section in document.sections:
        source.configure_section(section)

    styles = document.styles
    normal = styles["Normal"]
    normal.font.name = "Calibri"
    normal.font.size = Pt(10.5)
    normal.font.color.rgb = RGBColor.from_string(INK)
    normal.paragraph_format.space_after = Pt(6)
    normal.paragraph_format.line_spacing = 1.25

    for name, size, color, before, after in (
        ("Heading 1", 16, BLUE, 18, 10),
        ("Heading 2", 13, BLUE, 14, 7),
        ("Heading 3", 12, DARK_BLUE, 10, 5),
    ):
        style = styles[name]
        style.font.name = "Calibri"
        style.font.size = Pt(size)
        style.font.bold = True
        style.font.color.rgb = RGBColor.from_string(color)
        style.paragraph_format.space_before = Pt(before)
        style.paragraph_format.space_after = Pt(after)
        style.paragraph_format.keep_with_next = True

    add_header_footer(document)


def build_document():
    categories = source.parse_raw(source.RAW)
    problem_count = sum(len(items) for _, items in categories)
    assert len(categories) == 53, len(categories)
    assert problem_count == 684, problem_count

    document = Document()
    configure_document(document)
    add_cover(document)
    add_intro(document)

    current_part = None
    running_id = 1
    for category_number, (category, problems) in enumerate(categories, start=1):
        part = part_for_id(running_id)
        if part != current_part:
            document.add_page_break()
            document.add_heading(part, level=1)
            p = document.add_paragraph(
                "Close each item with recorded evidence before treating the related capability or phase as ready."
            )
            p.paragraph_format.space_after = Pt(0)
            current_part = part
        running_id = add_category_pages(document, category_number, category, problems, running_id)

    assert running_id == 685, running_id

    document.add_page_break()
    document.add_heading("Final launch rule", level=1)
    p = document.add_paragraph()
    p.paragraph_format.space_after = Pt(8)
    r = p.add_run("Do not launch every niche from one shared assumption set. ")
    source.set_run_font(r, size=11, color=NAVY, bold=True)
    r = p.add_run(
        "The platform may share infrastructure, but every niche must separately pass the 60-point profile covering customer value, media behavior, AI quality, safety, privacy, compliance, workflow, integrations, economics, support, and go-to-market readiness."
    )
    source.set_run_font(r, size=11, color=INK)

    p = document.add_paragraph()
    p.paragraph_format.space_before = Pt(8)
    r = p.add_run("Definition of ready: ")
    source.set_run_font(r, size=11, color=GOLD, bold=True)
    r = p.add_run(
        "all applicable P0/P1 risks are verified, unresolved exceptions have named owners and explicit acceptance, rollback and incident procedures are rehearsed, and the niche has a signed go decision."
    )
    source.set_run_font(r, size=11, color=INK)

    props = document.core_properties
    props.title = "Clip SaaS 684-Problem Solution Playbook"
    props.subject = "Actionable solutions and completion evidence for every identified project risk"
    props.author = "Clip SaaS"
    props.keywords = "Clip SaaS, problem solution, build checklist, launch, niches"

    OUT_DIR.mkdir(parents=True, exist_ok=True)
    document.save(OUT_PATH)
    print(f"Created {OUT_PATH}")
    print(f"Categories: {len(categories)}")
    print(f"Problems solved: {problem_count}")


if __name__ == "__main__":
    build_document()
