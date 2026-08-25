# XAMPP live-pipeline acceptance cases

## Falsifiable hypothesis

If takeclipps is served by the existing `E:\Xamppp` Apache/PHP stack, its MariaDB schema is made portable, and a durable Python worker claims database jobs, then one valid local MP4 upload will move through `queued -> running -> succeeded`, produce database-backed candidates, and expose at least one decodable vertical MP4 without using the frontend's demo candidate fallback.

## Frozen input

- Fixture: `qa/runs/2026-08-23-full-site-test/fixtures/upload-test.mp4`
- The fixture must not be modified during this run.
- SHA-256 is recorded in `environment.json` before implementation.

## Acceptance cases

1. Apache serves `http://127.0.0.1/takeclipps/` and `api/health.php` returns HTTP 200 with database status `ok`.
2. The complete schema and seed import successfully on XAMPP MariaDB 10.4 from a clean `clip_saas` database.
3. An invalid/non-video upload is rejected without creating an asset row.
4. A valid MP4 upload creates a project, media asset, and primary-source relationship owned by the demo workspace.
5. Generation creation returns one job ID; polling observes only allowed state transitions and monotonically non-decreasing progress.
6. The worker treats model output as untrusted data and validates/clamps every candidate timestamp to the probed media duration.
7. The job reaches `succeeded`, at least one candidate is returned from MariaDB, and its preview URL is workspace-authorized.
8. Every completed preview passes `ffprobe`, decodes with FFmpeg, and is 9:16.
9. Re-fetching candidates does not create duplicate rows or new work.
10. Existing web static validation and Python unit/component tests remain green.

## Baseline

- XAMPP was installed but Apache and MariaDB were not running.
- Apache had no takeclipps alias or virtual host.
- `database/schema.sql` used MySQL-8-only `utf8mb4_0900_ai_ci` while XAMPP provides MariaDB 10.4.
- The frontend submitted to a simulated six-candidate result and made no upload/job API request.
- No Python database worker or upload/generation/job/candidate/media API existed.

