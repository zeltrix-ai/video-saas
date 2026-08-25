"""Deterministic F36 EditPlan validation and compilation.

Model proposals never carry trusted identity.  This module accepts the proposal
and a separately constructed server context, fails closed, and compiles only to
an application-owned edit-history call descriptor.
"""

from __future__ import annotations

from dataclasses import dataclass
from hashlib import sha256
import json
import math
from typing import Any


class PlanValidationError(ValueError):
    def __init__(self, code: str, message: str | None = None):
        super().__init__(message or code)
        self.code = code


@dataclass(frozen=True)
class ToolCall:
    name: str
    arguments: dict[str, Any]


TOP_LEVEL_FIELDS = {
    "schema_version", "actions", "preserved_properties", "assumptions",
    "reason", "confirmation_required",
}
ACTION_FIELDS = {"action_type", "scope", "parameters", "reason", "evidence"}
EVIDENCE_FIELDS = {"kind", "start_ms", "end_ms", "reference"}
TRUSTED_CONTEXT_FIELDS = {
    "user_id", "workspace_id", "account_id", "project_id", "video_id",
    "media_asset_id", "clip_candidate_id", "guideline_version_id",
    "generation_run_id", "processing_job_id", "edit_version_id",
    "release_snapshot_id", "project_defaults_revision", "policy_version_id",
    "request_id", "context",
}
EXECUTABLE_FIELDS = {
    "command", "shell", "sql", "path", "url", "ffmpeg", "filter_graph",
    "code", "script", "arguments", "argv",
}
PROPERTY_GROUPS = {
    "boundaries": {"source_start_ms", "source_end_ms"},
    "hook": {"hook_text"},
    "captions": {"captions_enabled", "caption_style_id", "caption_placement", "source_text_policy", "caption_cues"},
    "reframe": {"reframe_mode"},
    "music": {"music_asset_id", "music_mix_percent", "speech_ducking_enabled", "beat_sync_strength"},
}
ACTION_PROPERTIES = {
    "set_boundaries": {"source_start_ms", "source_end_ms"},
    "set_hook_text": {"hook_text"},
    "set_caption_placement": {"caption_placement"},
    "set_reframe_mode": {"reframe_mode"},
    "set_music_mix": {"music_mix_percent", "speech_ducking_enabled"},
}
PARAMETER_FIELDS = {
    "set_boundaries": {"start_ms", "end_ms"},
    "set_hook_text": {"hook_text"},
    "set_caption_placement": {"placement"},
    "set_reframe_mode": {"mode"},
    "set_music_mix": {"mix_percent", "speech_ducking_enabled"},
}


def canonical_json(value: Any) -> str:
    return json.dumps(value, ensure_ascii=False, separators=(",", ":"), sort_keys=True)


def _exact_fields(value: dict[str, Any], allowed: set[str], code: str) -> None:
    unknown = set(value) - allowed
    if unknown:
        if unknown & TRUSTED_CONTEXT_FIELDS:
            raise PlanValidationError("model_supplied_trusted_identity")
        if unknown & EXECUTABLE_FIELDS:
            raise PlanValidationError("executable_parameter")
        raise PlanValidationError(code, f"Unknown fields: {sorted(unknown)}")


def _bounded_text(value: Any, code: str, maximum: int) -> str:
    if not isinstance(value, str) or not value.strip() or len(value) > maximum:
        raise PlanValidationError(code)
    return value.strip()


def _validate_context(context: dict[str, Any]) -> dict[str, Any]:
    required = {"schema_version", "request_id", "user_id", "workspace_id", "project_id", "video_id", "media_asset_id", "clip_candidate_id", "edit_version_id", "release_snapshot_id"}
    allowed = required | {"guideline_version_id", "generation_run_id", "processing_job_id", "project_defaults_revision", "policy_version_id"}
    _exact_fields(context, allowed, "unknown_context_field")
    if set(context) < required or context.get("schema_version") != "context-envelope.v1":
        raise PlanValidationError("invalid_server_context")
    for key in required - {"schema_version", "request_id", "edit_version_id", "release_snapshot_id"}:
        if not isinstance(context.get(key), int) or context[key] < 1:
            raise PlanValidationError("invalid_server_context")
    for key in allowed - required | {"edit_version_id", "release_snapshot_id"}:
        value = context.get(key)
        if value is not None and (not isinstance(value, int) or value < 1):
            raise PlanValidationError("invalid_server_context")
    _bounded_text(context.get("request_id"), "invalid_server_context", 64)
    return dict(context)


def _validate_action(action: Any, duration_ms: int) -> dict[str, Any]:
    if not isinstance(action, dict):
        raise PlanValidationError("invalid_action")
    _exact_fields(action, ACTION_FIELDS, "unknown_action_field")
    if set(action) != ACTION_FIELDS:
        raise PlanValidationError("missing_action_field")
    action_type = action.get("action_type")
    if action_type not in ACTION_PROPERTIES:
        raise PlanValidationError("unknown_action")
    if action.get("scope") not in {"clip", "interval"}:
        raise PlanValidationError("invalid_scope")
    params = action.get("parameters")
    if not isinstance(params, dict):
        raise PlanValidationError("invalid_parameters")
    _exact_fields(params, PARAMETER_FIELDS[action_type], "unsupported_parameter")
    if set(params) != PARAMETER_FIELDS[action_type]:
        raise PlanValidationError("missing_parameter")
    if action_type == "set_boundaries":
        start, end = params.get("start_ms"), params.get("end_ms")
        if not isinstance(start, int) or not isinstance(end, int) or start < 0 or end <= start or end > duration_ms:
            raise PlanValidationError("invalid_timestamp")
    elif action_type == "set_hook_text":
        params = {"hook_text": _bounded_text(params.get("hook_text"), "invalid_hook", 500)}
    elif action_type == "set_caption_placement":
        if params.get("placement") not in {"auto", "top", "bottom"}:
            raise PlanValidationError("unsupported_parameter")
    elif action_type == "set_reframe_mode":
        if params.get("mode") not in {"auto", "speaker", "face", "object", "manual"}:
            raise PlanValidationError("unsupported_parameter")
    elif action_type == "set_music_mix":
        mix = params.get("mix_percent")
        if not isinstance(mix, (int, float)) or isinstance(mix, bool) or not math.isfinite(mix) or mix < 0 or mix > 100 or not isinstance(params.get("speech_ducking_enabled"), bool):
            raise PlanValidationError("unsupported_parameter")
        params = {"mix_percent": round(float(mix), 2), "speech_ducking_enabled": params["speech_ducking_enabled"]}
    evidence = action.get("evidence")
    if not isinstance(evidence, list) or not 1 <= len(evidence) <= 12:
        raise PlanValidationError("missing_evidence")
    normalized_evidence = []
    for item in evidence:
        if not isinstance(item, dict):
            raise PlanValidationError("invalid_evidence")
        _exact_fields(item, EVIDENCE_FIELDS, "unknown_evidence_field")
        if set(item) != EVIDENCE_FIELDS or item.get("kind") not in {"transcript", "audio", "visual", "candidate", "user_instruction"}:
            raise PlanValidationError("invalid_evidence")
        start, end = item.get("start_ms"), item.get("end_ms")
        if not isinstance(start, int) or not isinstance(end, int) or start < 0 or end <= start or end > duration_ms:
            raise PlanValidationError("invalid_evidence_bounds")
        normalized_evidence.append({"kind": item["kind"], "start_ms": start, "end_ms": end, "reference": _bounded_text(item.get("reference"), "invalid_evidence", 160)})
    return {"action_type": action_type, "scope": action["scope"], "parameters": params,
            "reason": _bounded_text(action.get("reason"), "invalid_action_reason", 1000), "evidence": normalized_evidence}


def validate_proposal(proposal: Any, server_context: dict[str, Any], current_state: dict[str, Any], source_duration_ms: int,
                      *, current_edit_version_id: int | None, locks: list[str], policy: dict[str, Any] | None = None) -> dict[str, Any]:
    """Validate untrusted model output and return a trusted, inspectable plan."""
    if not isinstance(proposal, dict):
        raise PlanValidationError("invalid_plan")
    _exact_fields(proposal, TOP_LEVEL_FIELDS, "unknown_plan_field")
    if set(proposal) != TOP_LEVEL_FIELDS or proposal.get("schema_version") != "edit-plan-proposal.v1":
        raise PlanValidationError("invalid_schema_version")
    context = _validate_context(server_context)
    if context.get("edit_version_id") != current_edit_version_id:
        raise PlanValidationError("stale_edit_version")
    if not isinstance(source_duration_ms, int) or source_duration_ms < 1:
        raise PlanValidationError("invalid_media_bounds")
    actions_raw = proposal.get("actions")
    if not isinstance(actions_raw, list) or not 1 <= len(actions_raw) <= 12:
        raise PlanValidationError("invalid_actions")
    actions = [_validate_action(action, source_duration_ms) for action in actions_raw]
    action_types = [action["action_type"] for action in actions]
    if len(action_types) != len(set(action_types)):
        raise PlanValidationError("incompatible_actions")
    affected = sorted({prop for action in actions for prop in ACTION_PROPERTIES[action["action_type"]]})
    normalized_locks = sorted(set(locks))
    if any(lock not in PROPERTY_GROUPS for lock in normalized_locks):
        raise PlanValidationError("unsupported_lock")
    for lock in normalized_locks:
        if PROPERTY_GROUPS[lock] & set(affected):
            raise PlanValidationError("lock_conflict")
    preserved_groups = proposal.get("preserved_properties")
    if not isinstance(preserved_groups, list) or len(preserved_groups) != len(set(preserved_groups)) or any(item not in PROPERTY_GROUPS for item in preserved_groups):
        raise PlanValidationError("invalid_preserved_properties")
    for group in preserved_groups:
        if PROPERTY_GROUPS[group] & set(affected):
            raise PlanValidationError("preservation_conflict")
    policy = policy or {}
    forbidden = set(policy.get("forbidden_actions", []))
    if forbidden & set(action_types):
        raise PlanValidationError("policy_violation")
    assumptions = proposal.get("assumptions")
    if not isinstance(assumptions, list) or len(assumptions) > 12:
        raise PlanValidationError("invalid_assumptions")
    assumptions = [_bounded_text(item, "invalid_assumption", 500) for item in assumptions]
    if not isinstance(proposal.get("confirmation_required"), bool):
        raise PlanValidationError("invalid_confirmation")
    preview = {
        "changes": [{"action_type": a["action_type"], "scope": a["scope"], "parameters": a["parameters"],
                     "affected_properties": sorted(ACTION_PROPERTIES[a["action_type"]]), "evidence": a["evidence"]} for a in actions],
        "affected_properties": affected,
        "preserved_properties": sorted(preserved_groups),
        "preserved_locks": normalized_locks,
        "assumptions": assumptions,
        "confirmation_required": proposal["confirmation_required"],
    }
    plan = {"schema_version": "edit-plan.v1", "proposal_schema_version": "edit-plan-proposal.v1", "context": context,
            "actions": actions, "affected_properties": affected, "preserved_properties": sorted(preserved_groups),
            "assumptions": assumptions, "reason": _bounded_text(proposal.get("reason"), "invalid_plan_reason", 2000),
            "confirmation_required": proposal["confirmation_required"], "preview": preview}
    plan["plan_checksum"] = sha256(canonical_json(plan).encode("utf-8")).hexdigest()
    return plan


def compile_plan(plan: dict[str, Any], current_state: dict[str, Any]) -> ToolCall:
    if plan.get("schema_version") != "edit-plan.v1" or not isinstance(plan.get("actions"), list):
        raise PlanValidationError("unvalidated_plan")
    state = json.loads(json.dumps(current_state))
    for action in plan["actions"]:
        kind, params = action["action_type"], action["parameters"]
        if kind == "set_boundaries":
            state["source_start_ms"], state["source_end_ms"] = params["start_ms"], params["end_ms"]
        elif kind == "set_hook_text": state["hook_text"] = params["hook_text"]
        elif kind == "set_caption_placement": state["caption_placement"] = params["placement"]
        elif kind == "set_reframe_mode": state["reframe_mode"] = params["mode"]
        elif kind == "set_music_mix":
            state["music_mix_percent"], state["speech_ducking_enabled"] = params["mix_percent"], params["speech_ducking_enabled"]
        else: raise PlanValidationError("unknown_action")
    return ToolCall("edit_history.commit", {"state": state, "expected_parent_edit_version_id": plan["context"]["edit_version_id"],
                                             "affected_properties": plan["affected_properties"], "preserved_properties": plan["preserved_properties"],
                                             "plan_checksum": plan["plan_checksum"]})
