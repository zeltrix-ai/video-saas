from __future__ import annotations

import importlib.util
import json
import sys
from pathlib import Path


root = Path(__file__).resolve().parents[1]
module_path = root / "worker" / "takeclipps_worker.py"
spec = importlib.util.spec_from_file_location("takeclipps_worker_live", module_path)
worker = importlib.util.module_from_spec(spec)
sys.modules[spec.name] = worker
assert spec.loader is not None
spec.loader.exec_module(worker)

connection = worker.connect()
try:
    project_id = int(sys.argv[1] if len(sys.argv) > 1 else 3)
    source = worker.source_for_job(connection, project_id)
    metadata = worker.ffprobe(source["path"])
    transcript = worker.load_existing_transcript(connection, project_id)
    if not transcript:
        raise SystemExit("Project has no reusable transcript.")
    _, segments = transcript
    frames = worker.sample_frames(source["path"], metadata["duration_ms"], worker.data_root() / "work" / f"qwen-smoke-{project_id}")
    config = {
        "candidate_count": 1,
        "target_platform": "YouTube Shorts",
        "objective": "Promote the full video",
        "min_duration_ms": 15000,
        "max_duration_ms": 45000,
        "niche": "Detect automatically",
    }
    raw = worker.qwen_candidates(segments, frames, metadata["duration_ms"], config)
    validated = worker.validate_candidates(raw, segments, metadata["duration_ms"], config)
    print(json.dumps({"raw": raw, "validated": [item.__dict__ for item in validated]}, ensure_ascii=False, indent=2))
    if not validated:
        raise SystemExit(2)
finally:
    connection.close()
