# Evidence checksum supersession

During the independent F05 dependency reverification on 2026-08-24, the
existing F36/F38 T3 and technical-T4 commands were executed again against the
current source. Those commands write to their historical default output paths,
so two accepted artifacts changed while retaining the same passing behavior.
The original `CHECKSUMS.sha256` remains the historical lock and is not edited.

Current verified hashes are recorded in `CHECKSUMS.v2.sha256` and referenced by
the append-only `qa/feature-evidence/feature-evidence-index.v8.json`. The T3 run
still passes 20/20; the technical T4 run still passes 8/8 and still uses the
declared deterministic synthesis adapter. No real-Qwen quality or Evaluated
status is claimed for F38.
