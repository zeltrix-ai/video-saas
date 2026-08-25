# Subtitle alignment regression report

## Failure

The previous burned-in captions summarized the narration instead of transcribing it. Spoken phrases were omitted, so the subtitles appeared to skip or mismatch the audio.

## Corrected cue map

| Output time | Exact caption |
| --- | --- |
| 00:00.00–00:04.60 | That leaves us with a profit of $80.35. |
| 00:04.60–00:07.96 | After factoring in the $50 I paid the Grace Brothers, |
| 00:07.96–00:12.24 | and the $1 Shopify fee after our three-day trial ran out, |
| 00:12.24–00:16.56 | our total cost came to $90.50. |
| 00:16.56–00:18.82 | This was all done with minimal effort, |
| 00:18.82–00:21.74 | using AI tools and a budget of just $1 |
| 00:21.74–00:24.90 | to set everything up, and $50 for marketing. |
| 00:24.90–00:27.10 | Now, imagine scaling this. |

## Verification

- All eight speech segments have a matching caption: PASS.
- Cue boundaries are contiguous from 00:00.00 through 00:27.10: PASS.
- Captions use at most two intentional lines: PASS.
- Mobile-safe horizontal and bottom margins are applied: PASS.
- Midpoint contact sheet inspected for all eight cues: PASS.
- Full and mobile MP4 files decode completely: PASS.
- Both streams begin at 0.000 seconds and the file duration is 27.120 seconds: PASS.

