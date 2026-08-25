"""Typed F38 specialist-pipeline contracts and deterministic orchestration."""

from __future__ import annotations

from collections import OrderedDict
from dataclasses import asdict, dataclass, replace
from hashlib import sha256
import json
from typing import Any, Callable, MutableMapping


class PipelineBlocked(RuntimeError):
    def __init__(self, stage_key: str, failure_code: str):
        super().__init__(f"{stage_key}: {failure_code}")
        self.stage_key = stage_key
        self.failure_code = failure_code


@dataclass(frozen=True)
class StageContract:
    stage_key: str
    sequence_no: int
    input_schema_version: str
    output_schema_version: str
    component_key: str
    component_version: str
    model_revision: str | None
    prompt_version: str | None
    timeout_seconds: int
    retry_safe: bool
    retry_policy: str
    attempt_limit: int
    cancellation_behavior: str
    checkpoint_schema_version: str
    resource_profile: dict[str, Any]
    cache_version: str
    required: bool
    failure_policy: str


def _contract(key: str, seq: int, component: str, version: str, *, required: bool = True,
              failure: str = "block", model: str | None = None, prompt: str | None = None,
              timeout: int = 600, memory: int = 2048, output: int = 64 * 1024 * 1024) -> StageContract:
    return StageContract(key, seq, f"{key}-input.v1", f"{key}-output.v1", component, version, model, prompt,
                         timeout, True, "bounded_backoff", 3, "cooperative", "pipeline-checkpoint.v1",
                         {"profile_key": "gpu-medium" if model else "cpu-medium", "max_memory_mb": memory, "max_output_bytes": output},
                         "specialist-cache.v1", required, failure)


def contracts(component_overrides: dict[str, Any] | None = None) -> "OrderedDict[str, StageContract]":
    registry = OrderedDict((item.stage_key, item) for item in [
        _contract("media_probe", 1, "ffprobe", "ffprobe.application-configured.v1", timeout=120),
        _contract("preprocessing", 2, "media-preprocessor", "media-preprocessor.v1"),
        _contract("transcription", 3, "faster-whisper", "faster-whisper.small-en", model="small.en", timeout=1800, memory=8192),
        _contract("speaker_diarization", 4, "speaker-diarizer", "speaker-diarizer.optional.v1", required=False, failure="continue_unavailable", model="declared-at-runtime"),
        _contract("visual_analysis", 5, "opencv-visual-analyzer", "opencv-visual.v1", required=False, failure="continue_partial"),
        _contract("evidence_normalization", 6, "evidence-normalizer", "evidence-normalizer.v1"),
        _contract("qwen_synthesis", 7, "qwen-adapter", "qwen3-vl:2b-instruct", model="qwen3-vl:2b-instruct", prompt="candidate-discovery.v1", timeout=900, memory=8192),
        _contract("candidate_ranking", 8, "cliprank", "cliprank-rules.v1"),
        _contract("structured_edit_planning", 9, "edit-plan-engine", "edit-plan.v1"),
        _contract("deterministic_rendering", 10, "ffmpeg-renderer", "ffmpeg.application-configured.v1", timeout=1800, output=2 * 1024 * 1024 * 1024),
        _contract("qa_handoff", 11, "clipguard-handoff", "clipguard-handoff.v1"),
    ])
    # qwen_synthesis.v2 stores the validated adapter envelope needed by
    # downstream ranking. The cache contract changed deliberately so an older
    # metadata-only entry can never masquerade as reusable synthesis output.
    registry["qwen_synthesis"] = replace(
        registry["qwen_synthesis"],
        output_schema_version="qwen_synthesis-output.v2",
        cache_version="specialist-cache.v2",
    )
    if component_overrides:
        key = component_overrides.get("stage_key", "transcription")
        if key in registry and component_overrides.get("component_version"):
            registry[key] = replace(registry[key], component_version=str(component_overrides["component_version"]))
    return registry


def canonical_json(value: Any) -> str:
    return json.dumps(value, ensure_ascii=False, separators=(",", ":"), sort_keys=True)


def exact_cache_key(context: dict[str, Any], contract: StageContract, inputs: dict[str, Any]) -> str:
    release_identity = context.get("release_manifest_checksum") or context.get("release_snapshot_id")
    identity = {"workspace_id": context.get("workspace_id"), "project_id": context.get("project_id"),
                "video_id": context.get("video_id"), "media_asset_id": context.get("media_asset_id"),
                "source_checksum": context.get("source_checksum"), "release_identity": release_identity,
                "policy_version": context.get("policy_version"), "contract": asdict(contract), "inputs": inputs}
    return sha256(canonical_json(identity).encode("utf-8")).hexdigest()


def _default_adapter(stage_key: str, inputs: dict[str, Any], context: dict[str, Any]) -> dict[str, Any]:
    """Deterministic fixture adapter; production worker uses real stage adapters."""
    return {"adapter": "deterministic-fixture.v1", "stage_key": stage_key,
            "input_digest": sha256(canonical_json(inputs).encode()).hexdigest(),
            "facts": [{"kind": stage_key, "status": "available", "source": "synthetic_fixture"}]}


class SpecialistPipeline:
    def __init__(self, *, adapters: dict[str, Callable[[dict[str, Any], dict[str, Any]], dict[str, Any]]] | None = None,
                 failures: dict[str, str] | None = None, cache: MutableMapping[str, dict[str, Any]] | None = None,
                 component_overrides: dict[str, Any] | None = None):
        self.registry = contracts(component_overrides)
        self.adapters = adapters or {}
        self.failures = failures or {}
        self.cache = cache if cache is not None else {}

    def run(self, context: dict[str, Any]) -> dict[str, Any]:
        required = {"workspace_id", "project_id", "video_id", "media_asset_id", "source_checksum", "duration_ms", "release_snapshot_id", "policy_version"}
        allowed = required | {"release_manifest_checksum"}
        if not required.issubset(context) or not set(context).issubset(allowed) or any(context.get(key) in (None, "") for key in required):
            raise PipelineBlocked("context", "invalid_exact_context")
        stages: OrderedDict[str, dict[str, Any]] = OrderedDict()
        cache_source = dict(context)
        if context.get("release_manifest_checksum"):
            cache_source.pop("release_snapshot_id", None)
        accumulated: dict[str, Any] = {"source": cache_source, "evidence": {}}
        partial = False
        for key, contract in self.registry.items():
            input_hash = sha256(canonical_json(accumulated).encode()).hexdigest()
            cache_key = exact_cache_key(context, contract, {"input_hash": input_hash})
            if cache_key in self.cache:
                prior = json.loads(json.dumps(self.cache[cache_key]))
                prior["status"] = "cached"
                prior["cache_source_context"] = prior["context"]
                prior["context"] = dict(context)
                stages[key] = prior
                accumulated["evidence"][key] = prior["output"]
                partial |= prior["evidence_status"] != "complete"
                continue
            if key in self.failures:
                output = self._failure_output(context, contract, input_hash, cache_key, self.failures[key])
                stages[key] = output
                partial = True
                accumulated["evidence"][key] = {"status": "unavailable", "failure_code": self.failures[key]}
                if contract.required or contract.failure_policy == "block":
                    raise PipelineBlocked(key, self.failures[key])
                continue
            adapter = self.adapters.get(key, lambda inputs, ctx, stage=key: _default_adapter(stage, inputs, ctx))
            payload = adapter(json.loads(json.dumps(accumulated)), dict(context))
            if not isinstance(payload, dict):
                raise PipelineBlocked(key, "invalid_stage_output")
            output = {"schema_version": "specialist-stage-output.v1", "stage_key": key, "status": "succeeded",
                      "evidence_status": "complete", "context": dict(context), "input_hash": input_hash, "cache_key": cache_key,
                      "component": {"component_key": contract.component_key, "component_version": contract.component_version,
                                    "model_revision": contract.model_revision, "prompt_version": contract.prompt_version,
                                    "input_schema_version": contract.input_schema_version, "output_schema_version": contract.output_schema_version},
                      "output": payload, "failure": None}
            self.cache[cache_key] = json.loads(json.dumps(output))
            stages[key] = output
            accumulated["evidence"][key] = payload
        return {"schema_version": "specialist-pipeline-result.v1", "definition_version": "specialist-pipeline.v1",
                "status": "succeeded_partial" if partial else "succeeded", "context": dict(context), "stages": stages,
                "evidence_status": "partial" if partial else "complete"}

    @staticmethod
    def _failure_output(context: dict[str, Any], contract: StageContract, input_hash: str, cache_key: str, code: str) -> dict[str, Any]:
        return {"schema_version": "specialist-stage-output.v1", "stage_key": contract.stage_key, "status": "failed",
                "evidence_status": "unavailable", "context": dict(context), "input_hash": input_hash, "cache_key": cache_key,
                "component": {"component_key": contract.component_key, "component_version": contract.component_version,
                              "model_revision": contract.model_revision, "prompt_version": contract.prompt_version,
                              "input_schema_version": contract.input_schema_version, "output_schema_version": contract.output_schema_version},
                "output": None, "failure": {"code": code, "retry_safe": contract.retry_safe,
                                             "policy": contract.failure_policy, "required": contract.required}}
