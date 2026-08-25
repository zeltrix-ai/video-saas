import copy
import json
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "src"))

from clip_saas.edit_plans import PlanValidationError, compile_plan, validate_proposal  # noqa: E402


class EditPlanTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.fixture = json.loads((ROOT / "tests/fixtures/f36/edit-plan-cases.v1.json").read_text(encoding="utf-8"))
        cls.context = {"schema_version": "context-envelope.v1", "request_id": "request:test-0001", "user_id": 1,
                       "workspace_id": 11, "project_id": 21, "video_id": 31, "media_asset_id": 51,
                       "clip_candidate_id": 71, "edit_version_id": 41, "guideline_version_id": None,
                       "generation_run_id": 81, "processing_job_id": 91, "release_snapshot_id": 61,
                       "project_defaults_revision": 1, "policy_version_id": 1}

    def validate(self, proposal=None, **kwargs):
        return validate_proposal(proposal or copy.deepcopy(self.fixture["valid_proposal"]), self.context,
                                 self.fixture["current_state"], self.fixture["source_duration_ms"],
                                 current_edit_version_id=41, locks=kwargs.get("locks", []))

    def test_valid_plan_preview_and_compiler_are_exact(self):
        plan = self.validate()
        self.assertEqual(plan["affected_properties"], ["caption_placement", "hook_text"])
        self.assertIn("boundaries", plan["preview"]["preserved_properties"])
        tool = compile_plan(plan, self.fixture["current_state"])
        self.assertEqual(tool.name, "edit_history.commit")
        self.assertEqual(tool.arguments["state"]["caption_placement"], "top")

    def test_unknown_action_fails_closed(self):
        proposal = copy.deepcopy(self.fixture["valid_proposal"]); proposal["actions"][0]["action_type"] = "run_shell"
        with self.assertRaises(PlanValidationError): self.validate(proposal)

    def test_trusted_identity_from_model_is_rejected(self):
        proposal = copy.deepcopy(self.fixture["valid_proposal"]); proposal["workspace_id"] = 999
        with self.assertRaises(PlanValidationError): self.validate(proposal)

    def test_executable_fields_are_rejected(self):
        proposal = copy.deepcopy(self.fixture["valid_proposal"]); proposal["actions"][0]["parameters"]["command"] = "ffmpeg -i x"
        with self.assertRaises(PlanValidationError): self.validate(proposal)

    def test_invalid_bounds_fail_closed(self):
        proposal = copy.deepcopy(self.fixture["valid_proposal"]); proposal["actions"] = [{"action_type":"set_boundaries","scope":"interval","parameters":{"start_ms":-1,"end_ms":70000},"reason":"test","evidence":[{"kind":"transcript","start_ms":0,"end_ms":1,"reference":"x"}]}]
        with self.assertRaises(PlanValidationError): self.validate(proposal)

    def test_stale_parent_and_locks_fail_closed(self):
        context = dict(self.context); context["edit_version_id"] = 40
        with self.assertRaises(PlanValidationError):
            validate_proposal(copy.deepcopy(self.fixture["valid_proposal"]), context, self.fixture["current_state"], 60000, current_edit_version_id=41, locks=[])
        with self.assertRaises(PlanValidationError): self.validate(locks=["captions"])

    def test_incompatible_actions_fail_closed(self):
        proposal = copy.deepcopy(self.fixture["valid_proposal"]); proposal["actions"].append(copy.deepcopy(proposal["actions"][0]))
        with self.assertRaises(PlanValidationError): self.validate(proposal)


if __name__ == "__main__": unittest.main()
