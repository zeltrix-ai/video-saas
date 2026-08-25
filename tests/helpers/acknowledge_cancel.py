from __future__ import annotations

import json
import sys
from pathlib import Path


ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "worker"))
from takeclipps_worker import JobCancelled, advance_job, connect  # noqa: E402


job_id = int(sys.argv[1])
connection = connect()
try:
    with connection.cursor() as cursor:
        cursor.execute(
            "SELECT j.processing_job_id,j.project_id,j.video_id,j.guideline_version_id,j.lease_token,j.stage_key,t.type_key "
            "FROM processing_jobs j JOIN job_types t ON t.job_type_id=j.job_type_id WHERE j.processing_job_id=%s",
            (job_id,),
        )
        job = cursor.fetchone()
    if not job or not job.get("lease_token"):
        raise SystemExit("active job lease not found")
    try:
        advance_job(connection, job, "extracting_document" if job["type_key"] == "guideline_extract" else "probing")
    except JobCancelled:
        print(json.dumps({"job_id": job_id, "cancelled": True}))
        raise SystemExit(0)
    raise SystemExit("cancellation was not acknowledged")
finally:
    connection.close()
