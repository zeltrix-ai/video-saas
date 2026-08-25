# Frozen F40 input manifest

The immutable input is `evals/manifests/f40-multi-niche-v1.json`, SHA-256
`1A192BD91895D12F591A436708EEEE636F705B6D7585C05413F42B5EAA459E4E`.

It references six generated MP4 files and six label files by SHA-256, a frozen
empty training registry, and a deterministic FFmpeg 9.0 recipe. Coverage spans
gaming, podcast, education, commentary, product, and unclear/no-good content;
English, Bengali, Spanish, and no-language; three split groups; 0/1/2 speakers;
16:9, 1:1, and 9:16; clean, mixed, noisy, and silent audio; short through
10-minute long-form durations; and varied visual difficulty.

No input may be changed during the F40 implementation comparison. A changed
input requires a new manifest version and lock hash.
