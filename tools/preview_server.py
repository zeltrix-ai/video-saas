"""Safe static preview server for takeclipps.

Serves only frontend assets. PHP/API source and hidden files are blocked because
Python's development server cannot execute the PHP backend.
"""

from __future__ import annotations

import argparse
import os
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import unquote, urlsplit


class PreviewHandler(SimpleHTTPRequestHandler):
    server_version = "takeclipps-preview/1.0"

    def _is_blocked(self) -> bool:
        request_path = unquote(urlsplit(self.path).path)
        parts = [part for part in request_path.split("/") if part]
        return (
            request_path.startswith("/api/")
            or request_path.endswith(".php")
            or any(part.startswith(".") for part in parts)
        )

    def do_GET(self) -> None:  # noqa: N802
        if self._is_blocked():
            self.send_error(404)
            return
        super().do_GET()

    def do_HEAD(self) -> None:  # noqa: N802
        if self._is_blocked():
            self.send_error(404)
            return
        super().do_HEAD()

    def end_headers(self) -> None:
        self.send_header("X-Content-Type-Options", "nosniff")
        self.send_header("Referrer-Policy", "strict-origin-when-cross-origin")
        self.send_header("Cache-Control", "no-cache")
        super().end_headers()


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--host", default="0.0.0.0")
    parser.add_argument("--port", type=int, default=4173)
    parser.add_argument(
        "--directory",
        type=Path,
        default=Path(__file__).resolve().parents[1] / "web" / "public",
    )
    args = parser.parse_args()
    os.chdir(args.directory.resolve())
    server = ThreadingHTTPServer((args.host, args.port), PreviewHandler)
    print(f"takeclipps preview: http://{args.host}:{args.port}")
    server.serve_forever()


if __name__ == "__main__":
    main()
