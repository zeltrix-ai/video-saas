"""Deterministic helpers for auditing and retrieving hook reasoning patterns.

The functions in this module operate on hook metadata and evidence tags. They do
not treat corpus rows as performance labels and do not generate claims that are
absent from the source video.
"""

from __future__ import annotations

import re
import unicodedata
from collections import defaultdict
from typing import Iterable, Mapping, Sequence


_WHITESPACE = re.compile(r"\s+")
_NUMBER = re.compile(r"\b\d+(?:[.,]\d+)?\b")


def normalize_hook(text: str) -> str:
    """Return a stable comparison form without changing semantic words."""

    normalized = unicodedata.normalize("NFKC", text or "")
    normalized = normalized.replace("’", "'").replace("‘", "'")
    normalized = normalized.replace("“", '"').replace("”", '"')
    return _WHITESPACE.sub(" ", normalized).strip().casefold()


def surface_template(hook: str, moment_signal: str) -> str:
    """Replace a row's conditioned moment and numbers with semantic slots.

    This exposes mechanically repeated sentence structures while preserving the
    surrounding reasoning language for audit purposes.
    """

    normalized_hook = normalize_hook(hook)
    normalized_moment = normalize_hook(moment_signal)
    if normalized_moment:
        normalized_hook = normalized_hook.replace(normalized_moment, "{moment}")
    return _NUMBER.sub("{number}", normalized_hook)


def likely_plural_moment(moment_signal: str) -> bool:
    """Conservative heuristic for grammar-risk reporting, not generation."""

    words = normalize_hook(moment_signal).split()
    if not words:
        return False
    last = re.sub(r"[^a-z]", "", words[-1])
    if len(last) < 3 or last.endswith(("ss", "us", "is")):
        return False
    return last.endswith("s")


_FAMILY_KEYWORDS: Mapping[str, tuple[str, ...]] = {
    "Result First": (
        "result", "revenue", "profit", "sales", "conversion", "growth", "win",
        "winner", "achievement", "milestone", "score", "income", "roi",
    ),
    "Specificity": (
        "number", "price", "cost", "budget", "time", "score", "stat", "metric",
        "percentage", "revenue", "profit", "sales", "speed", "distance",
    ),
    "Curiosity Gap": (
        "unexpected", "surprise", "twist", "mystery", "secret", "hidden", "rare",
        "discovery", "turn", "reveal",
    ),
    "Tease / Reveal": (
        "reveal", "unboxing", "discovery", "build", "makeover", "result", "final",
        "launch", "announcement",
    ),
    "Reaction": (
        "reaction", "rage", "laugh", "shock", "celebration", "pop-off", "crowd",
        "cheer", "cry", "emotion", "facecam",
    ),
    "Emotion / Stakes": (
        "emotion", "stakes", "risk", "loss", "pressure", "dramatic", "fear",
        "conflict", "human", "consequence", "comeback",
    ),
    "Educational Value": (
        "tutorial", "lesson", "explain", "education", "breakdown", "guide", "how-to",
        "tips", "framework", "analysis", "course", "demo",
    ),
    "Authority / Lesson": (
        "expert", "coach", "founder", "teacher", "professional", "lesson", "advice",
        "experience", "interview", "keynote",
    ),
    "Warning / Mistake": (
        "mistake", "warning", "avoid", "failure", "error", "risk", "scam", "danger",
        "wrong", "myth",
    ),
    "Contrarian / Hot Take": (
        "hot take", "contrarian", "myth", "unpopular", "controvers", "disagree",
        "debate", "wrong",
    ),
    "Debate / Comment": (
        "debate", "argument", "comment", "disagree", "versus", "tradeoff", "opinion",
        "controvers",
    ),
    "Comparison": (
        "comparison", "versus", "vs", "before", "after", "better", "worse", "test",
        "alternative",
    ),
    "Transformation / Before-After": (
        "before", "after", "transformation", "makeover", "progress", "journey", "build",
        "renovation", "weight loss",
    ),
    "Challenge / Test": (
        "challenge", "test", "constraint", "attempt", "under $", "budget", "speedrun",
        "competition", "experiment", "goal",
    ),
    "Urgency / Time": (
        "deadline", "last-second", "final-circle", "countdown", "breaking", "urgent",
        "time limit", "less than", "fastest", "live",
    ),
    "Prediction / Stakes": (
        "prediction", "forecast", "future", "could", "next", "outcome", "odds", "stakes",
    ),
    "Visual Pattern Interrupt": (
        "visual", "crash", "explosion", "fast motion", "scene change", "headshot", "goal",
        "dunk", "save", "knockout", "reveal", "screen",
    ),
    "Identity / Fan Callout": (
        "fans", "creators", "students", "founders", "gamers", "owners", "community",
        "beginners", "professionals", "parents",
    ),
    "Social Proof / Replay": (
        "views", "viral", "audience", "replay", "record", "million", "crowd", "sales",
        "testimonial", "case study",
    ),
    "Story Cold Open": (
        "story", "journey", "incident", "moment", "turning point", "escape", "conflict",
        "documentary",
    ),
    "Question": (
        "question", "why", "how", "whether", "can ", "should ", "what ",
    ),
    "Direct Promise": (
        "tutorial", "guide", "how-to", "steps", "tips", "method", "framework", "demo",
        "answer", "resource",
    ),
    "Quote / Statement": (
        "quote", "interview", "podcast", "speech", "statement", "monologue",
    ),
    "POV / Relatable": (
        "relatable", "pov", "daily", "routine", "lifestyle", "frustration", "funny",
        "awkward", "family",
    ),
    "Context / Clipping": (
        "podcast", "interview", "stream", "vod", "match", "episode", "speech", "event",
        "context", "scoreboard",
    ),
}


def recommend_families(profile_text: str, limit: int = 8) -> list[dict[str, object]]:
    """Recommend reasoning families from niche signals without generating copy."""

    haystack = normalize_hook(profile_text)
    scored: dict[str, float] = defaultdict(float)
    reasons: dict[str, list[str]] = defaultdict(list)
    for family, keywords in _FAMILY_KEYWORDS.items():
        for keyword in keywords:
            normalized_keyword = normalize_hook(keyword).strip()
            pattern = rf"(?<!\w){re.escape(normalized_keyword)}(?!\w)"
            if re.search(pattern, haystack):
                scored[family] += 1.0
                reasons[family].append(normalized_keyword)

    # Standalone comprehension is useful for every extracted clip, but it is a
    # supporting family rather than a reason to overwhelm a strong native hook.
    scored["Context / Clipping"] += 0.25
    reasons["Context / Clipping"].append("standalone-clip requirement")

    ranked = sorted(scored, key=lambda name: (-scored[name], name))[:limit]
    return [
        {
            "family": family,
            "signal_score": round(scored[family], 2),
            "matched_signals": sorted(set(reasons[family])),
        }
        for family in ranked
    ]


def eligible_families(
    family_definitions: Sequence[Mapping[str, object]],
    available_evidence_tags: Iterable[str],
) -> list[str]:
    """Return families supported by at least one declared evidence tag."""

    available = {normalize_hook(tag) for tag in available_evidence_tags}
    eligible: list[str] = []
    for definition in family_definitions:
        required = {
            normalize_hook(str(tag))
            for tag in definition.get("evidence_tags", [])  # type: ignore[arg-type]
        }
        if required & available:
            eligible.append(str(definition["name"]))
    return eligible


def select_supported_families(
    profile_text: str,
    family_definitions: Sequence[Mapping[str, object]],
    available_evidence_tags: Iterable[str],
    limit: int = 6,
) -> list[dict[str, object]]:
    """Intersect niche-signal priorities with families supported by clip evidence."""

    supported = set(eligible_families(family_definitions, available_evidence_tags))
    ranked = recommend_families(profile_text, limit=len(family_definitions))
    return [item for item in ranked if item["family"] in supported][:limit]
