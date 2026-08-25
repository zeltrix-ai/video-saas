from __future__ import annotations

import json
import sys
from pathlib import Path


ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "worker"))
from takeclipps_worker import claim_job, connect  # noqa: E402


connection = connect()
try:
    job = claim_job(connection, only_job_id=int(sys.argv[1]) if len(sys.argv) > 1 else None)
    if not job:
        print(json.dumps({"claimed": False}))
        raise SystemExit(2)
    print(json.dumps({"claimed": True, "job_id": int(job["processing_job_id"]), "attempt": int(job["attempts"])}))
finally:
    connection.close()
