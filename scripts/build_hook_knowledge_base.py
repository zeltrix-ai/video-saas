"""Audit the supplied hook corpora and build a niche-aware reasoning index."""

from __future__ import annotations

import csv
import hashlib
import itertools
import json
import os
import platform
import sys
from collections import Counter, defaultdict
from pathlib import Path
from typing import Any, Iterable


ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "src"
if str(SRC) not in sys.path:
    sys.path.insert(0, str(SRC))

from clip_saas.ranking.hook_knowledge import (  # noqa: E402
    likely_plural_moment,
    normalize_hook,
    recommend_families,
    surface_template,
)


REQUIRED_LARGE_FIELDS = [
    "hook_id",
    "hook",
    "hook_family",
    "platform_fit",
    "category_id",
    "category",
    "niche",
    "source_content",
    "clipping_style",
    "ai_signals",
    "moment_signal",
    "research_status",
]


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest().upper()


def json_dump(path: Path, value: Any) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", encoding="utf-8", newline="\n") as handle:
        json.dump(value, handle, ensure_ascii=False, indent=2, sort_keys=True)
        handle.write("\n")


def normalized_record(record: dict[str, Any]) -> dict[str, str]:
    return {field: str(record.get(field, "")) for field in REQUIRED_LARGE_FIELDS}


def audit_large(csv_path: Path, jsonl_path: Path) -> tuple[dict[str, Any], list[dict[str, Any]]]:
    counts: dict[str, Counter[str]] = {
        "category": Counter(),
        "niche": Counter(),
        "family": Counter(),
        "platform": Counter(),
        "hook": Counter(),
        "template": Counter(),
    }
    missing = Counter()
    parity_mismatches: list[dict[str, Any]] = []
    grammar_risk_count = 0
    record_count = 0
    niche_rows: dict[tuple[str, str, str], dict[str, Any]] = {}

    with csv_path.open("r", encoding="utf-8-sig", newline="") as csv_handle, jsonl_path.open(
        "r", encoding="utf-8"
    ) as jsonl_handle:
        reader = csv.DictReader(csv_handle)
        missing_columns = sorted(set(REQUIRED_LARGE_FIELDS) - set(reader.fieldnames or []))
        if missing_columns:
            raise ValueError(f"Large CSV missing columns: {missing_columns}")

        json_records = (json.loads(line) for line in jsonl_handle if line.strip())
        for index, pair in enumerate(itertools.zip_longest(reader, json_records), start=1):
            csv_row, json_row = pair
            if csv_row is None or json_row is None:
                parity_mismatches.append({"row": index, "reason": "representation length mismatch"})
                continue

            record_count += 1
            left = normalized_record(csv_row)
            right = normalized_record(json_row)
            if left != right and len(parity_mismatches) < 20:
                differing = [field for field in REQUIRED_LARGE_FIELDS if left[field] != right[field]]
                parity_mismatches.append({"row": index, "fields": differing})

            for field in REQUIRED_LARGE_FIELDS:
                if not left[field].strip():
                    missing[field] += 1

            hook = normalize_hook(left["hook"])
            template = surface_template(left["hook"], left["moment_signal"])
            counts["category"][left["category"]] += 1
            counts["niche"][left["niche"]] += 1
            counts["family"][left["hook_family"]] += 1
            counts["platform"][left["platform_fit"]] += 1
            counts["hook"][hook] += 1
            counts["template"][template] += 1

            if "was {moment}" in template and likely_plural_moment(left["moment_signal"]):
                grammar_risk_count += 1

            key = (left["category_id"], left["category"], left["niche"])
            profile = niche_rows.setdefault(
                key,
                {
                    "category_id": int(left["category_id"]),
                    "category": left["category"],
                    "niche": left["niche"],
                    "record_count": 0,
                    "source_content": set(),
                    "clipping_styles": set(),
                    "ai_signals": set(),
                    "moment_signals": Counter(),
                    "families": Counter(),
                    "platforms": Counter(),
                },
            )
            profile["record_count"] += 1
            profile["source_content"].add(left["source_content"])
            profile["clipping_styles"].add(left["clipping_style"])
            profile["ai_signals"].add(left["ai_signals"])
            profile["moment_signals"][left["moment_signal"]] += 1
            profile["families"][left["hook_family"]] += 1
            profile["platforms"][left["platform_fit"]] += 1

    templates = counts["template"]
    hooks = counts["hook"]
    top_templates = [
        {"template": template, "count": count, "share": round(count / record_count, 6)}
        for template, count in templates.most_common(30)
    ]

    profiles: list[dict[str, Any]] = []
    for _, profile in sorted(niche_rows.items(), key=lambda item: (int(item[0][0]), item[0][2])):
        profile_text = " ".join(
            [
                profile["category"],
                profile["niche"],
                *sorted(profile["source_content"]),
                *sorted(profile["clipping_styles"]),
                *sorted(profile["ai_signals"]),
                *profile["moment_signals"].keys(),
            ]
        )
        profiles.append(
            {
                "category_id": profile["category_id"],
                "category": profile["category"],
                "niche": profile["niche"],
                "record_count": profile["record_count"],
                "source_content": sorted(profile["source_content"]),
                "clipping_styles": sorted(profile["clipping_styles"]),
                "ai_signals": sorted(profile["ai_signals"]),
                "moment_signals": [
                    {"signal": signal, "count": count}
                    for signal, count in profile["moment_signals"].most_common()
                ],
                "corpus_family_distribution": dict(profile["families"].most_common()),
                "platform_distribution": dict(profile["platforms"].most_common()),
                "reasoning_family_priorities": recommend_families(profile_text),
                "usage_guardrail": "Retrieve reasoning and evidence requirements first; raw hook wording is optional inspiration and never a performance label.",
            }
        )

    niche_record_counts = [profile["record_count"] for profile in profiles]
    singleton_platform_niches = sum(
        1 for profile in profiles if len(profile["platform_distribution"]) == 1
    )
    all_family_niches = sum(
        1 for profile in profiles if len(profile["corpus_family_distribution"]) == len(counts["family"])
    )
    dominant_family_shares = [
        max(profile["corpus_family_distribution"].values()) / profile["record_count"]
        for profile in profiles
    ]

    audit = {
        "record_count": record_count,
        "required_fields": REQUIRED_LARGE_FIELDS,
        "missing_values": dict(missing),
        "csv_jsonl_parity_mismatch_count": len(parity_mismatches),
        "csv_jsonl_parity_mismatch_samples": parity_mismatches,
        "category_count": len(counts["category"]),
        "niche_count": len(counts["niche"]),
        "family_count": len(counts["family"]),
        "platform_count": len(counts["platform"]),
        "unique_exact_hook_count": len(hooks),
        "exact_duplicate_row_count": sum(count - 1 for count in hooks.values() if count > 1),
        "unique_surface_template_count": len(templates),
        "surface_template_reuse_ratio": round(1 - (len(templates) / record_count), 6),
        "top_30_template_row_share": round(
            sum(item["count"] for item in top_templates) / record_count, 6
        ),
        "plural_after_singular_was_grammar_risk_count": grammar_risk_count,
        "niche_assignment_diagnostics": {
            "minimum_rows_per_niche": min(niche_record_counts),
            "maximum_rows_per_niche": max(niche_record_counts),
            "niches_with_exactly_one_platform": singleton_platform_niches,
            "single_platform_niche_rate": round(singleton_platform_niches / len(profiles), 6),
            "niches_containing_all_hook_families": all_family_niches,
            "all_family_niche_rate": round(all_family_niches / len(profiles), 6),
            "mean_dominant_family_share": round(
                sum(dominant_family_shares) / len(dominant_family_shares), 6
            ),
            "interpretation": "Platform and family columns describe generated corpus allocation, not validated niche/platform performance.",
        },
        "distributions": {
            "categories": dict(counts["category"].most_common()),
            "families": dict(counts["family"].most_common()),
            "platforms": dict(counts["platform"].most_common()),
        },
        "top_surface_templates": top_templates,
    }
    return audit, profiles


def audit_small(csv_path: Path) -> dict[str, Any]:
    with csv_path.open("r", encoding="utf-8-sig", newline="") as handle:
        rows = list(csv.DictReader(handle))
    hooks = Counter(normalize_hook(row.get("Hook", "")) for row in rows)
    return {
        "record_count": len(rows),
        "columns": list(rows[0].keys()) if rows else [],
        "unique_hook_count": len(hooks),
        "exact_duplicate_row_count": sum(count - 1 for count in hooks.values() if count > 1),
        "pattern_count": len({row.get("Pattern", "") for row in rows}),
        "suggested_niche_count": len({row.get("Suggested_Niche", "") for row in rows}),
        "platform_count": len({row.get("Best_Platform_Fit", "") for row in rows}),
        "strength_tier_distribution": dict(Counter(row.get("Strength_Tier", "") for row in rows)),
        "warning": "Strength tiers are corpus annotations without supplied outcome evidence and must not be treated as measured performance.",
    }


def write_jsonl(path: Path, rows: Iterable[dict[str, Any]]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", encoding="utf-8", newline="\n") as handle:
        for row in rows:
            handle.write(json.dumps(row, ensure_ascii=False, sort_keys=True) + "\n")


def main() -> int:
    source_root = ROOT / "data" / "hook-sources" / "clipping-hooks-2026"
    large_csv = source_root / "pack-200k" / "clipping_hooks_200k_2026.csv"
    large_jsonl = source_root / "pack-200k" / "clipping_hooks_200k_2026.jsonl"
    small_csv = source_root / "2400_short_form_hooks_2026.csv"
    family_path = ROOT / "config" / "hook-family-reasoning-v1.json"
    output_root = ROOT / "data" / "hook-knowledge" / "v1"

    for path in (large_csv, large_jsonl, small_csv, family_path):
        if not path.is_file():
            raise FileNotFoundError(path)

    with family_path.open("r", encoding="utf-8") as handle:
        family_definitions = json.load(handle)
    family_names = [item["name"] for item in family_definitions["families"]]
    if len(family_names) != len(set(family_names)):
        raise ValueError("Duplicate family definitions")

    large_audit, niche_profiles = audit_large(large_csv, large_jsonl)
    small_audit = audit_small(small_csv)
    corpus_audit = {
        "schema_version": "1.0.0",
        "generated_by": "scripts/build_hook_knowledge_base.py",
        "environment": {
            "python": platform.python_version(),
            "platform": platform.platform(),
        },
        "source_hashes": {
            "large_csv": sha256(large_csv),
            "large_jsonl": sha256(large_jsonl),
            "small_csv": sha256(small_csv),
            "family_reasoning": sha256(family_path),
        },
        "large_corpus": large_audit,
        "small_corpus": small_audit,
        "interpretation": {
            "performance_label_status": "unverified",
            "allowed_use": [
                "niche vocabulary",
                "moment-signal retrieval",
                "hook-family reasoning",
                "offline candidate generation experiments",
            ],
            "forbidden_inference": [
                "Tier A guarantees performance",
                "platform_fit is experimentally proven",
                "a raw hook can be copied without checking clip evidence",
            ],
        },
    }

    retrieval_policy = {
        "schema_version": "1.0.0",
        "order": [
            "classify category and niche from full multimodal video evidence",
            "identify the clip's viewer desire, moment type, proof, stakes, and payoff",
            "retrieve the niche profile's reasoning-family priorities",
            "filter families by evidence tags present in the candidate window",
            "generate new wording from the source facts and platform constraints",
            "reject unsupported promises, missing payoffs, and generic noun-swaps",
            "rank surviving hooks and retain reasons and cited evidence",
        ],
        "raw_hook_policy": "Raw hooks are optional linguistic inspiration after reasoning selection; never retrieve by surface similarity alone.",
        "performance_policy": "Platform analytics and paired human review are required before assigning winning weights.",
        "minimum_output_fields": [
            "hook_text",
            "hook_family",
            "niche",
            "viewer_desire_or_pain",
            "mechanism_or_subject",
            "evidence_timestamps",
            "payoff_timestamp",
            "truthfulness_check",
            "platform_fit_reason",
            "rejection_reasons",
        ],
    }

    json_dump(output_root / "corpus_audit.json", corpus_audit)
    json_dump(output_root / "retrieval_policy.json", retrieval_policy)
    write_jsonl(output_root / "niche_profiles.jsonl", niche_profiles)

    summary = {
        "large_records": large_audit["record_count"],
        "categories": large_audit["category_count"],
        "niches": large_audit["niche_count"],
        "families": large_audit["family_count"],
        "unique_surface_templates": large_audit["unique_surface_template_count"],
        "parity_mismatches": large_audit["csv_jsonl_parity_mismatch_count"],
        "niche_profiles_written": len(niche_profiles),
        "output_root": os.fspath(output_root),
    }
    print(json.dumps(summary, indent=2))

    if large_audit["csv_jsonl_parity_mismatch_count"]:
        return 2
    if len(niche_profiles) != large_audit["niche_count"]:
        return 3
    if large_audit["family_count"] != len(family_names):
        return 4
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
