# takeclipps web foundation

The mobile-first client is immediately previewable from `public/index.html`. It uses local demo state until the PHP/MySQL API is connected.

## XAMPP setup on E drive

1. Install XAMPP under an E-drive directory such as `E:\xampp`.
2. In phpMyAdmin, import `database/schema.sql`, then `database/seed.sql` from the project root.
3. Create an Apache virtual host whose document root is `E:\Clip SAAS\web\public`, or add a junction from XAMPP `htdocs` to that directory.
4. Configure these environment variables for non-default credentials: `CLIP_DB_HOST`, `CLIP_DB_PORT`, `CLIP_DB_NAME`, `CLIP_DB_USER`, `CLIP_DB_PASSWORD`.
5. Open `/api/health.php`. A configured database returns `{"status":"ok","database":"connected"}`.

Do not expose a passwordless MySQL root account outside local development. Production must add real session authentication, CSRF protection for cookie-authenticated writes, encrypted secret management, an object store, and a background job queue.

## Application boundaries

- The browser demo intentionally does not upload media anywhere.
- The service worker caches only the public app shell; it excludes `/api/` and `/uploads/`.
- API responses are validated and use prepared PDO statements.
- Feedback starts personalization. It does not enter a shared dataset until the consent, provenance, validation, and dataset gates documented in `docs/PRODUCT_SCHEMA_3NF.md` are satisfied.
