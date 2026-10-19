# timeline.json schema (`scripts/assemble.py`)

Paths are relative to the timeline file. Keys starting with `_` are ignored, so use them for comments. The worked example is `templates/timeline.example.json`.

```jsonc
{
  "canvas": {"w": 720, "h": 1280, "fps": 30},     // default; 1080x1920 also works (scale caption sizes ×1.5)
  "langs": ["en", "es"],                           // one MP4 per language; captions pick text[lang]
  "output": "out/{slug}_{lang}.mp4",               // {lang} is substituted
  "build_dir": "build",                            // segment cache + caption PNGs
  "safe_zone": {"x": [43, 677], "y": [180, 832]},  // optional; defaults to 6% sides / 14% top / 35% bottom
  "segments": [ /* played in order, hard cuts */ ],
  "captions": [ /* overlays */ ],
  "audio": { /* optional */ }
}
```

## Segments
Each segment is normalized to the canvas and cached by a hash of its spec and the source mtime. Editing captions doesn't re-render segments.

| Key | Meaning |
|---|---|
| `id` | Unique name. Captions and SFX attach to it. |
| `src` | A video, or an image (`.png/.jpg/.webp`). |
| `in`, `out` | Source seconds. Omit `out` to run to the end. |
| `duration` | Image segments only (default 2). |
| `speed` | 1.5–2.6 speeds up typing or waiting. The output length is (out-in)/speed. |
| `crop` | `[w, x, y]` keeps the canvas aspect (h = w·16/9), or `[w, h, x, y]`. Applied before scaling to fill. Use it to zoom into the active UI so it reads on a phone. |
| `phone_look` | `true` or `{"tilt_deg": -3, "scale": 0.86, "y_offset": 20}`. The clip becomes a tilted card over a dark blurred copy, so it looks filmed. |
| `freeze` | Seconds to hold the last frame (for an end card over a face). |
| `freeze_darken` | Brightness drop during the freeze (0.12 is typical), so a CTA box pops. |
| `fit` | `true` or `{"y": 170, "scale": 0.8, "darken": 0.3}`. For **landscape/desktop recordings**: the crop is placed full-width (×scale) at `y` over a dark blurred fill of itself, instead of being cropped to 9:16. Use it when a 9:16 crop would cut a dialog or push the key button into the bottom unsafe zone (keep the button above y≈830). |
| `zoom` | A static punch-in factor, e.g. 1.08. |
| `grain` | Noise strength (6–8) to match AI or clean footage to phone footage. |
| `type: "swipe"` | A montage with `clips: [{src,in,out}...]`, `transition` (s, 0.15) and `transition_type` (an xfade name, default `slideup`). It looks like scrolling a feed. Combine it with `phone_look`. |

**Recording cuts:** make one segment per step beat (`step1..stepN`) from the same `src`, so each step gets its own caption by `seg`. To find good ranges, use `prep_refs.sh` frames and `scenes.txt`. Skip any range that shows PII.

## Captions
| Key | Meaning |
|---|---|
| `seg` | Attach to a segment. It shows for the segment's span by default. |
| `from`, `to` | Offsets in seconds from the segment start. A negative `to` counts from the segment end. Example: `{"seg":"payoff","to":4}` for the live part, `{"seg":"payoff","from":4}` for the freeze. |
| `until_seg` | Extend the caption to the end of another segment (one caption spanning several beats). |
| `start`, `end` | Absolute seconds, used instead of `seg`. |
| `y` | PNG top (the text top is y+20). See `caption-spec.md` for placement. |
| `style` | `classic` / `box` / `dark`. |
| `size`, `size_by_lang` | Font px. It shrinks on its own to fit the horizontal safe zone. |
| `text` | A string, or `{"en": "...", "es": "..."}` with lines split by `|`. If a language is missing, the caption is skipped for that language. |

**Stickers / tap rings:** a caption entry with `"image": "inputs/stickers/tap.png", "x": .., "y": ..` (no `text`) overlays that PNG at x,y for the caption's time span. Use a white ring on the clicked button when the capture has no cursor (show it for the last ~0.35s before the click lands).

**Frame-sequence captures** (Playwright/brag style: `NNNN.jpg` plus a list of ms timestamps): rebuild a real-time CFR clip by picking, for each 1/30s output frame, the last captured frame at or before it. Write a concat list with `duration 0.0333333` per entry. The concat demuxer's own per-file durations drift badly with sub-frame gaps.

## Audio
```jsonc
"audio": {
  "music": "inputs/music.m4a",   // null => silent stereo track (user adds cleared music at upload)
  "music_start": 0, "music_gain": 1.0, "fade_out": 0.5,
  "sfx": [{"src": "inputs/sfx/pop.wav", "seg": "step4", "offset": 2.1, "gain": 0.4},
          {"src": "inputs/sfx/whoosh.wav", "at": 3.4}],
  "loudnorm": true                // -14 LUFS / -1 dBTP when anything is mixed
}
```

## CLI
- `assemble.py timeline.json`: all languages, with a contact sheet for each output (`*_sheet.jpg`).
- `--lang en`: one language only.
- `--draft`: crf 28 for fast iteration. Re-render without it for the final.
- `--no-sheet`: skip the contact sheet.
