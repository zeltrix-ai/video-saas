from __future__ import annotations

import json
import sys
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "src"
if str(SRC) not in sys.path:
    sys.path.insert(0, str(SRC))

from clip_saas.ranking.hook_knowledge import (  # noqa: E402
    eligible_families,
    normalize_hook,
    recommend_families,
    select_supported_families,
    surface_template,
)


class HookKnowledgeTests(unittest.TestCase):
    def test_normalize_hook_handles_unicode_quotes_and_spaces(self) -> None:
        self.assertEqual(normalize_hook("  Don’t   Miss This  "), "don't miss this")

    def test_surface_template_replaces_conditioned_moment(self) -> None:
        self.assertEqual(
            surface_template("The part nobody expected was aces.", "aces"),
            "the part nobody expected was {moment}.",
        )

    def test_surface_template_abstracts_numbers(self) -> None:
        self.assertEqual(
            surface_template("I made $80.35 after 3 days.", ""),
            "i made ${number} after {number} days.",
        )

    def test_shopify_profile_prefers_result_and_challenge_reasoning(self) -> None:
        profile = (
            "Shopify tutorial challenge using free AI tools, $1 setup budget, "
            "sales result, profit, before-after store build and one-hour test"
        )
        names = [item["family"] for item in recommend_families(profile)]
        self.assertIn("Result First", names)
        self.assertIn("Challenge / Test", names)
        self.assertIn("Specificity", names)

    def test_keyword_matching_does_not_match_inside_another_word(self) -> None:
        names = [
            item["family"]
            for item in recommend_families("Sentiment analysis and argument quality")
        ]
        self.assertNotIn("Specificity", names)

    def test_evidence_filter_rejects_unsupported_result_first(self) -> None:
        with (ROOT / "config" / "hook-family-reasoning-v1.json").open(
            "r", encoding="utf-8"
        ) as handle:
            definitions = json.load(handle)["families"]
        names = eligible_families(definitions, {"audience_identity", "role_specific_problem"})
        self.assertIn("Identity / Fan Callout", names)
        self.assertNotIn("Result First", names)

    def test_video1_shopify_case_selects_reasoning_not_surface_copy(self) -> None:
        with (ROOT / "config" / "hook-family-reasoning-v1.json").open(
            "r", encoding="utf-8"
        ) as handle:
            definitions = json.load(handle)["families"]
        selected = select_supported_families(
            (
                "YouTube tutorial how-to challenge testing free AI tools to build a "
                "Shopify store under a $1 setup budget, followed by sales and profit results"
            ),
            definitions,
            {
                "measured_result",
                "verified_number",
                "challenge",
                "constraint",
                "testable_claim",
                "tutorial_step",
                "demonstrated_outcome",
            },
        )
        names = [item["family"] for item in selected]
        self.assertIn("Result First", names)
        self.assertIn("Specificity", names)
        self.assertIn("Challenge / Test", names)
        self.assertIn("Educational Value", names)


if __name__ == "__main__":
    unittest.main()
