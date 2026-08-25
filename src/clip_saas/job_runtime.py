"""Deterministic F58 job-state policy.

This module is deliberately independent of model output and storage paths.  It
defines the only states, stages, progress values, retry policy and checkpoint
shape that workers and API services may use.
"""

from __future__ import annotations

import json
from typing import Any


class JobRuntimeError(RuntimeError):
    """Raised when a job mutation violates the frozen runtime contract."""


CHECKPOINT_SCHEMA_VERSION = "job-checkpoint.v1"
TERMINAL_STATUSES = frozenset({"succeeded", "failed", "cancelled", "needs_review", "dead_lettered"})
TRANSITIONS = {
    "queued": frozenset({"running", "cancelled"}),
    "running": frozenset({"queued", "succeeded", "failed", "cancelled", "needs_review", "dead_lettered"}),
    "failed": frozenset({"queued"}),
    "needs_review": frozenset({"queued"}),
    "succeeded": frozenset(),
    "cancelled": frozenset(),
    "dead_lettered": frozenset(),
}


def _stage(
    name: str,
    progress: float,
    *,
    retry_safe: bool = True,
    checkpoint: str = "completed_stage",
    timeout_seconds: int = 300,
    cancellation: str = "cooperative",
) -> dict[str, Any]:
    return {
        "stage": name,
        "progress": progress,
        "retry_safe": retry_safe,
        "checkpoint": checkpoint,
        "timeout_seconds": timeout_seconds,
        "cancellation": cancellation,
    }


JOB_POLICIES: dict[str, dict[str, Any]] = {
    "generate": {
        "policy_version": "job-policy.v1",
        "max_attempts": 3,
        "backoff_base_seconds": 5,
        "backoff_cap_seconds": 60,
        "cancellation_mode": "cooperative",
        "resource_limits": {"wall_seconds": 3600, "memory_mb": 8192, "output_bytes": 2_147_483_648},
        "stages": [
            _stage("queued", 0, timeout_seconds=3600),
            _stage("claimed", 0, timeout_seconds=3600),
            _stage("probing", 2, timeout_seconds=120),
            _stage("transcribing", 8, timeout_seconds=1800),
            _stage("structural_analysis", 25, timeout_seconds=600),
            _stage("sampling_frames", 35, timeout_seconds=600),
            _stage("qwen_analysis", 45, timeout_seconds=900),
            _stage("validating_candidates", 55, timeout_seconds=120),
            _stage("ranking", 65, timeout_seconds=120),
            _stage("rendering", 75, timeout_seconds=1800),
            _stage("saving_outputs", 95, timeout_seconds=300),
            _stage("complete", 100, retry_safe=False, cancellation="disabled"),
        ],
    },
    "render": {
        "policy_version": "job-policy.v1",
        "max_attempts": 3,
        "backoff_base_seconds": 5,
        "backoff_cap_seconds": 60,
        "cancellation_mode": "cooperative",
        "resource_limits": {"wall_seconds": 1800, "memory_mb": 4096, "output_bytes": 1_073_741_824},
        "stages": [
            _stage("queued", 0, timeout_seconds=1800),
            _stage("claimed", 0, timeout_seconds=1800),
            _stage("probing", 2, timeout_seconds=120),
            _stage("audio_analysis", 20, timeout_seconds=600),
            _stage("rendering", 45, timeout_seconds=1200),
            _stage("saving_outputs", 95, timeout_seconds=300),
            _stage("complete", 100, retry_safe=False, cancellation="disabled"),
        ],
    },
    "guideline_extract": {
        "policy_version": "job-policy.v1",
        "max_attempts": 3,
        "backoff_base_seconds": 5,
        "backoff_cap_seconds": 60,
        "cancellation_mode": "cooperative",
        "resource_limits": {"wall_seconds": 300, "memory_mb": 512, "output_bytes": 5_242_880},
        "stages": [
            _stage("queued", 0, timeout_seconds=300),
            _stage("claimed", 0, timeout_seconds=300),
            _stage("extracting_document", 10, timeout_seconds=300),
            _stage("saving_outputs", 90, timeout_seconds=60),
            _stage("complete", 100, retry_safe=False, cancellation="disabled"),
        ],
    },
    "specialist_pipeline": {
        "policy_version": "job-policy.v1",
        "max_attempts": 3,
        "backoff_base_seconds": 5,
        "backoff_cap_seconds": 60,
        "cancellation_mode": "cooperative",
        "resource_limits": {"wall_seconds": 3600, "memory_mb": 8192, "output_bytes": 2_147_483_648},
        "stages": [
            _stage("queued", 0, timeout_seconds=300), _stage("claimed", 0, timeout_seconds=300),
            _stage("media_probe", 5, timeout_seconds=120), _stage("preprocessing", 10, timeout_seconds=600),
            _stage("transcription", 20, timeout_seconds=1800), _stage("speaker_diarization", 28, timeout_seconds=900),
            _stage("visual_analysis", 36, timeout_seconds=900), _stage("evidence_normalization", 45, timeout_seconds=300),
            _stage("qwen_synthesis", 55, timeout_seconds=900), _stage("candidate_ranking", 65, timeout_seconds=300),
            _stage("structured_edit_planning", 75, timeout_seconds=300), _stage("deterministic_rendering", 85, timeout_seconds=1800),
            _stage("qa_handoff", 95, timeout_seconds=300), _stage("complete", 100, retry_safe=False, cancellation="disabled"),
        ],
    },
    "campaign_rule_extract": {
        "policy_version": "job-policy.v1",
        "max_attempts": 3,
        "backoff_base_seconds": 5,
        "backoff_cap_seconds": 60,
        "cancellation_mode": "cooperative",
        "resource_limits": {"wall_seconds": 600, "memory_mb": 1024, "output_bytes": 10_485_760},
        "stages": [
            _stage("queued", 0, timeout_seconds=600),
            _stage("claimed", 0, timeout_seconds=600),
            _stage("context_freeze", 5, timeout_seconds=60),
            _stage("anchor_index", 15, timeout_seconds=120),
            _stage("qwen_rule_synthesis", 40, timeout_seconds=480),
            _stage("proposal_validation", 70, timeout_seconds=120),
            _stage("conflict_linking", 80, timeout_seconds=60),
            _stage("proposal_persistence", 95, timeout_seconds=120),
            _stage("complete", 100, retry_safe=False, cancellation="disabled"),
        ],
    },
}


def policy_for(job_type: str, stage: str | None = None) -> dict[str, Any]:
    try:
        policy = JOB_POLICIES[job_type]
    except KeyError as exc:
        raise JobRuntimeError(f"unsupported job type: {job_type}") from exc
    if stage is None:
        return policy
    for item in policy["stages"]:
        if item["stage"] == stage:
            return item
    raise JobRuntimeError(f"stage {stage!r} is not allowed for {job_type}")


def validate_transition(current: str, target: str) -> None:
    if current not in TRANSITIONS or target not in TRANSITIONS[current]:
        raise JobRuntimeError(f"job transition {current}->{target} is not allowed")


def validate_progress(current: float, target: float) -> float:
    current_value, target_value = float(current), float(target)
    if target_value < current_value or target_value < 0 or target_value > 100:
        raise JobRuntimeError("job progress must be monotonic and between 0 and 100")
    return target_value


def backoff_seconds(attempt: int, base_seconds: int = 5, cap_seconds: int = 60) -> int:
    if attempt < 1 or base_seconds < 1 or cap_seconds < base_seconds:
        raise JobRuntimeError("invalid retry policy")
    return min(cap_seconds, base_seconds * (2 ** (attempt - 1)))


def build_checkpoint(completed_stage: str, data: dict[str, Any] | None = None) -> dict[str, Any]:
    payload = {
        "schema_version": CHECKPOINT_SCHEMA_VERSION,
        "completed_stage": completed_stage,
        "data": data or {},
    }
    try:
        encoded = json.dumps(payload, sort_keys=True, separators=(",", ":"), allow_nan=False)
    except (TypeError, ValueError) as exc:
        raise JobRuntimeError("checkpoint must be strict JSON data") from exc
    if len(encoded.encode("utf-8")) > 65_536:
        raise JobRuntimeError("checkpoint exceeds 64 KiB")
    return payload


def recovery_route(*, status: str, attempt: int, max_attempts: int, retry_safe: bool, cancel_requested: bool) -> str:
    if status in TERMINAL_STATUSES:
        return status
    if cancel_requested:
        return "cancelled"
    if retry_safe and attempt < max_attempts:
        return "retry_wait"
    if retry_safe:
        return "dead_lettered"
    return "needs_review"
