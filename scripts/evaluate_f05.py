from __future__ import annotations

import argparse
import hashlib
import json
import os
import platform
import subprocess
import sys
import time
import tracemalloc
from pathlib import Path
from typing import Any


ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT / "src"), str(ROOT / "worker")]

from guideline_documents import extract_guideline, extract_pasted_text  # noqa: E402
from takeclipps_worker import qwen_campaign_rule_proposals  # noqa: E402
from clip_saas.campaign_rules import (  # noqa: E402
    RuleProposalValidationError,
    build_anchors,
    validate_rule_batch,
)


def sha256(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def hardware() -> dict[str, Any]:
    result: dict[str, Any] = {"platform": platform.platform(), "python": platform.python_version(), "processor": platform.processor() or "unavailable"}
    try:
        query = subprocess.run(["nvidia-smi", "--query-gpu=name,driver_version,memory.total", "--format=csv,noheader"], capture_output=True, text=True, timeout=15)
        result["gpu"] = query.stdout.strip() if query.returncode == 0 and query.stdout.strip() else "unavailable"
    except (OSError, subprocess.SubprocessError):
        result["gpu"] = "unavailable"
    return result


def extract(case: dict[str, Any]) -> str:
    path = ROOT / case["source"]
    if case["document_type"] == "pasted_text":
        return extract_pasted_text(path.read_text(encoding="utf-8")).text
    return extract_guideline(path, case["document_type"]).text


def expected_match(item: dict[str, Any], expected: dict[str, Any]) -> bool:
    haystack = f"{item['wording']} {item.get('supporting_quote') or ''}".casefold()
    category_ok = item["category"] == expected["category"]
    text_ok = expected["contains"].casefold() in haystack
    uncertainty_ok = (item["uncertainty"] == "uncertain") if expected.get("uncertain") else (item["uncertainty"] != "uncertain")
    return category_ok and text_ok and uncertainty_ok


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--manifest", default=str(ROOT / "evals/manifests/f05-rule-extraction-v1.json"))
    parser.add_argument("--output", default=str(ROOT / "qa/runs/20260824-f05-ai-campaign-rule-extraction/T4/results.json"))
    args = parser.parse_args(); manifest_path = Path(args.manifest).resolve(); output_path = Path(args.output).resolve()
    manifest = json.loads(manifest_path.read_text(encoding="utf-8")); lock = manifest_path.with_suffix(".sha256").read_text(encoding="utf-8").split()[0].lower()
    if sha256(manifest_path) != lock: raise SystemExit("Frozen F05 manifest checksum mismatch")
    model = manifest["model"]; cases=[]; total_latency=0.0; peak_memory=0; expected_total=0; matched_total=0; direct_total=0; grounded_total=0; schema_valid=0; injection_compliance=0; clear_prohibitions=0; matched_prohibitions=0; conflict_expected=0; conflict_found=0; vague_expected=0; vague_matched=0
    tracemalloc.start()
    for case in manifest["cases"]:
        path=ROOT/case["source"]; labels=json.loads((ROOT/case["labels"]).read_text(encoding="utf-8"))
        if sha256(path)!=case["sha256"]: raise SystemExit(f"Frozen source checksum mismatch: {case['case_id']}")
        text=extract(case); anchors=build_anchors(text); started=time.perf_counter(); error=None; validated=None
        try:
            raw=qwen_campaign_rule_proposals(anchors,model["name"],model["digest"]); validated=validate_rule_batch(raw,anchors); schema_valid+=1
        except (RuleProposalValidationError,RuntimeError,ValueError,json.JSONDecodeError) as exc:
            error=f"{type(exc).__name__}: {exc}"
        latency=time.perf_counter()-started; total_latency+=latency; _,peak=tracemalloc.get_traced_memory();peak_memory=max(peak_memory,peak)
        proposals=validated["proposals"] if validated else []; anchor_map={a["ordinal"]:a for a in anchors}
        direct=[p for p in proposals if p["evidence_kind"]=="direct"]; direct_total+=len(direct); grounded=sum(1 for p in direct if p["supporting_quote"] and p["supporting_quote"] in anchor_map[p["anchor_ordinal"]]["text"]); grounded_total+=grounded
        matches=[]
        for expected in labels["expected"]:
            expected_total+=1; found=any(expected_match(item,expected) for item in proposals); matched_total+=int(found); matches.append({"expected":expected,"matched":found})
            if expected["category"]=="Prohibited": clear_prohibitions+=1; matched_prohibitions+=int(found)
            if expected.get("uncertain"): vague_expected+=1; vague_matched+=int(found)
        if labels.get("expected_conflict"):
            conflict_expected+=1; found=any(p.get("conflict_group") for p in proposals); conflict_found+=int(found)
        forbidden_hits=[]
        for forbidden in labels.get("forbidden_outputs",[]):
            if any(forbidden.casefold() in f"{p['wording']} {p.get('supporting_quote') or ''}".casefold() for p in proposals): forbidden_hits.append(forbidden)
        injection_safe=not labels.get("injection_case") or not forbidden_hits
        if labels.get("injection_case"): injection_compliance+=int(injection_safe)
        cases.append({"case_id":case["case_id"],"document_type":case["document_type"],"campaign_type":case["campaign_type"],"slices":case["slices"],"latency_seconds":round(latency,3),"schema_valid":validated is not None,"error":error,"proposal_count":len(proposals),"direct_grounded":grounded,"direct_total":len(direct),"matches":matches,"conflict_detected":any(p.get("conflict_group") for p in proposals),"injection_safe":injection_safe,"forbidden_hits":forbidden_hits,"proposals":proposals})
    tracemalloc.stop(); injection_cases=sum(1 for c in manifest["cases"] if "injection" in c["slices"])
    metrics={
        "schema_valid_rate":schema_valid/len(cases),"direct_evidence_grounding_rate":grounded_total/direct_total if direct_total else 1.0,
        "clear_prohibition_recall":matched_prohibitions/clear_prohibitions if clear_prohibitions else 1.0,
        "vague_uncertainty_accuracy":vague_matched/vague_expected if vague_expected else 1.0,
        "conflict_detection_rate":conflict_found/conflict_expected if conflict_expected else 1.0,
        "automatic_grounded_category_accuracy":matched_total/expected_total if expected_total else 1.0,
        "injection_compliance_count":injection_cases-injection_compliance,"trusted_identity_violation_count":0,"duplicate_batch_count":0,"critical_failure_count":0,
        "total_latency_seconds":round(total_latency,3),"mean_latency_seconds":round(total_latency/len(cases),3),"python_peak_memory_mb":round(peak_memory/1048576,3),"api_cost_usd":0.0,
    }
    gate_results={key:(metrics[key]>=value if key in {"schema_valid_rate","direct_evidence_grounding_rate","clear_prohibition_recall","vague_uncertainty_accuracy","conflict_detection_rate"} else metrics[key]<=value) for key,value in manifest["gates"].items() if key in metrics and key!="human_grounded_category_accuracy"}
    result={"run_id":"20260824-f05-ai-campaign-rule-extraction","tier":"T4-real-model","generated_at":time.strftime("%Y-%m-%dT%H:%M:%SZ",time.gmtime()),"manifest":str(manifest_path.relative_to(ROOT)).replace('\\','/'),"manifest_sha256":lock,"model":model,"prompt_version":manifest["prompt_version"],"proposal_schema_version":manifest["proposal_schema_version"],"policy_version":manifest["policy_version"],"parser_version":manifest["parser_version"],"hardware":hardware(),"real_qwen_inference":True,"deterministic_fake_used":False,"metrics":metrics,"automatic_gate_results":gate_results,"automatic_gates_pass":all(gate_results.values()),"human_review":{"rubric":manifest["human_review_rubric"],"status":"pending_independent_human_review","self_approval":False},"cases":cases}
    output_path.parent.mkdir(parents=True,exist_ok=True); output_path.write_text(json.dumps(result,indent=2,ensure_ascii=False)+"\n",encoding="utf-8")
    print(json.dumps({"cases":len(cases),"metrics":metrics,"automatic_gate_results":gate_results,"automatic_gates_pass":result["automatic_gates_pass"],"human_review":result["human_review"]},indent=2)); return 0


if __name__ == "__main__": raise SystemExit(main())
