---
name: ugly-ad-video
description: 'Produce a short (~20s, 9:16) "ugly" lo-fi Instagram/TikTok/Reels ad for any product. It follows the native-looking UGC format: an AI-generated selfie character with a "why did nobody tell me…😭😭" hook, the user''s own screen recording or product footage cut down with ffmpeg into captioned step beats, a real result shot, then a smug payoff with a soft CTA. Higgsfield generates the consistent AI character shots. A declarative timeline renders every language variant (EN/ES…). Use when the user asks for an "ugly ad", "lo-fi ad", "UGC-style ad", "anuncio feo", "native-looking Reels ad", "nobody told me ad", "AI UGC ad" or "ad like these examples", or wants to turn a product demo or recording into a scroll-stopping social ad with an AI character. NOT for polished motion-graphics launch videos (use brag / hyperframes).'
argument-hint: "[product url or name] [recording(s)] [reference ad(s)] [--lang en,es] [--length 20]"
---

# Ugly Ad Video

Produces finished, upload-ready ugly ads (MP4 per language, silent by default) plus every source needed to re-render variants. **The output contract is in "Deliverable" at the end. Always deliver in that shape.**

Scripts live in `~/.agents/skills/ugly-ad-video/scripts/` (`$K` below). Read references on demand:
- `references/trend-playbook.md`: what the format is, structure, hook formulas, do/don't, legal. **Read before concepting.**
- `references/caption-spec.md`: caption styles, safe zone, placement, copy rules.
- `references/higgsfield-recipes.md`: identity options, models, prompt patterns, costs.
- `references/timeline-schema.md`: everything `assemble.py` understands.
- `templates/`: `brief.md`, `shots.example.json`, `timeline.example.json` (a full worked example, the Reelify ad).

## Inputs

| Input | Required | Notes |
|---|---|---|
| Product | yes | URL and/or repo path, and what it does. Research it yourself. Don't make the user explain. |
| Proof footage | yes | A screen recording of the product in use (ideally filmed with a phone, the dream asset) and/or product clips or screenshots. Any length; it gets cut to 7–11s. |
| Reference ads | optional | Example ugly ads whose vibe or hook to copy. Watch them frame by frame. |
| Result footage | optional | What the product outputs (generated videos, a dashboard, a before/after). Shows the payoff. Look in the repo or landing assets too. |
| Audience / hook idea | optional | If missing, propose 3–4 angles. If given, still offer variants. |
| Languages | optional | Default to the user's language. EN+ES costs nothing extra. |
| Length | optional | Default about 20s (match the reference ads if given). |
| Character | optional | A Soul id, a face image, or a description. Default: pick a fitting existing Soul. |
| Music / SFX | optional | Default is a silent track. The user adds a cleared song at upload, because licensed IG songs can't run in paid ads. |
| Credit budget | optional | Always estimate and get approval before spending. |

Ask only for what's missing **and** blocking (usually just the proof footage), in one `AskUserQuestion`. Infer everything else.

## Workspace

Create `<ad_dir>` next to the user's assets (e.g. `<repo>/docs/ads/<slug>/`), or `./ads/<slug>/`:
```
inputs/   symlinks to recordings, reference ads, result clips, music
refs/     prep_refs.sh output (frames, sheets, scenes, transcripts)
gen/      hf_shots.py output (stills, AI clips, state.json)
build/    assemble cache (segments, caption PNGs)
out/      final MP4s + contact sheets
brief.md  shots.json  timeline.json
```
Symlink large inputs instead of copying them. Never modify the user's originals.

## Phase 0: Bootstrap (free)
```bash
which ffmpeg ffprobe python3 higgsfield && python3 -c "import PIL" && higgsfield account status
```
- Missing Pillow: `python3 -m pip install --user pillow`, or use a venv.
- Missing higgsfield: `curl -fsSL https://raw.githubusercontent.com/higgsfield-ai/cli/main/install.sh | sh`.
- Expired auth: ask the user to run `! higgsfield auth login`.
- Note the credit balance.

## Phase 1: Understand (free; parallelize with subagents/workflow when available)
```bash
$K/prep_refs.sh <ad_dir>/refs inputs/*.mp4 inputs/*.MOV   # frames, sheets, scene cuts, audio
python3 $K/transcribe.py <ad_dir>/refs                     # whisper; self-bootstraps a venv
```
Run these as independent tasks:
1. **Reference ads:** read every sheet and frame. Build a second-by-second table of shot, framing, exact caption text, position and style. Note the hook mechanics in the first 3s, where the product appears, and how it ends. Music-only audio usually transcribes as garbage; treat that as "no speech".
2. **Recording log:** timestamped beats (what is clicked or typed, what appears), the **wow moment**, dead time to speed up, and **PII ranges** to avoid (emails, keys, account names, private tabs). Propose step beats of 0.8–2.5s each, totalling 7–11s, with `in/out/speed/crop`. Probe-render a frame at each candidate crop to check legibility.
3. **Product:** the value prop in plain words, audience, CTA domain, verified offer (free tier?), any result assets in the repo or landing page.
4. **Trend refresh** (optional, if the playbook may be stale): a quick web check of current hook formats.

## Phase 2: Concepts → GATE 1
- Write 3–4 concepts from different angles (audience × hook). Use the formulas in `trend-playbook.md`.
- Score each concept 1–10 on hook, trend fit, clarity and feasibility, through three lenses: a performance media buyer, a skeptical Gen-Z scroller, and a producer who knows the real footage.
- Merge the best ideas into the top 1–2 and write `brief.md` from `templates/brief.md`.
- **Ask the user** (one `AskUserQuestion`): which concept, which languages, music (silent or their file), and optionally the character.

## Phase 3: Character shots → GATE 2 (spends credits)
1. Write `shots.json` (see `templates/shots.example.json`):
   - Usually 2 shots, hook and payoff. Add a 3rd only if it earns its place.
   - Prompt rules are in `higgsfield-recipes.md`: headroom for captions, nothing readable in frame, no phones.
2. `python3 $K/hf_shots.py shots.json cost`. Show the total and balance, then **get explicit approval**.
3. `python3 $K/hf_shots.py shots.json stills`, then look at `gen/stills.jpg`. Check the face matches across shots, the selfie look and the headroom. Redo any bad still with `redo <id> still`.
4. **Animatic (free, recommended; it caught the caption-on-white-UI and dialog-fade issues before any video spend):** point each AI segment's `src` at `gen/<id>_still.png` with a `duration` and render with `--draft`. This confirms pacing and caption placement before video credits are spent.
5. `python3 $K/hf_shots.py shots.json animate`, then look at every `gen/<id>_sheet.jpg`. Check the hands, glasses and teeth, and that the first second has the micro-action. Redo bad shots with `redo <id> video` and `animate --only <id>`.

## Phase 4: Assemble
Write `timeline.json`, starting from `templates/timeline.example.json`:
- **Segments:** the hook (AI, ~3.4s), then step1..N (recording beats, each with `crop`/`speed`), then the result (`swipe` montage or `phone_look` clip, ~2.5s), then the payoff (AI 4s plus a `freeze` of ~2.4s with `freeze_darken`).
- **Captions:**
  - The hook is `classic` at y≈170 from frame 0.
  - Each step gets a `classic` caption of 2–5 words, placed so it doesn't cover the UI it describes.
  - The result and payoff use `box` at y≈200.
  - The CTA goes in the freeze: `box`, plus a `dark` sub-line.
  - Every caption carries all languages.
```bash
python3 $K/assemble.py timeline.json --draft     # iterate: fix every WARN, eyeball out/*_sheet.jpg
python3 $K/assemble.py timeline.json             # final, all languages
```

### QA checklist (look at the sheets; don't assume)
- Hook text is visible on frame 0, and the micro-action lands in the first ~1s.
- No caption covers a face's eyes, the clicked button, the pasted URL or the result. There are zero safe-zone WARNs.
- Every step is legible at phone size. No PII is visible anywhere.
- No AI artifacts (hands, glasses, extra fingers), and no AI-generated screens.
- Total length is within ±2s of the target. Hard cuts only, except the swipe montage.
- Each language version was actually inspected (Spanish runs longer; check the auto-shrink).
- Claims match the landing page (free tier and similar). The character is not a named customer.

## Phase 5: Deliver
Copy `out/*.mp4` to wherever the user keeps ads, plus a `source/` folder (gen clips, stills, `shots.json`, `timeline.json`, `brief.md`). Optionally offer one of these (both cost credits, so ask first):
- Higgsfield Virality Predictor: `higgsfield generate create brain_activity --video out/<file>.mp4 --wait`
- The runner-up concept as an A/B test

## Deliverable (always this shape)
1. **One line:** paths to the final MP4s (one per language), length, resolution, audio status, credits spent and remaining.
2. **The "How it plays" table:** time, shot, caption per language. This is the storyboard the user reviews.
3. **Production choices:** why this concept won (scores), identity used, PII ranges skipped, caption styling.
4. **Before you run it:** music licensing, AI disclosure label, brand-name review risk with a fallback wording, anything visually imperfect you noticed (e.g. a bookmark bar), file size.
5. **Variants and re-render:** hook variants and how to swap them (edit `timeline.json`, then run `assemble.py`, no credits). Where the plan and sources live. Next options (Virality Predictor, runner-up concept).

## Gotchas
- **`higgsfield generate cost` needs `--prompt`:** the script passes a dummy one. Seedance defaults to 16:9, so always pass `9:16`.
- **ffmpeg without drawtext/libass is common:** that's why captions are PNG overlays. Don't switch to drawtext.
- **AI clips are often 24fps:** trims snap to frames (3.4s becomes 3.43s). `assemble.py` measures the real durations, so caption timing stays right.
- **zsh doesn't word-split `$VAR` flags:** run multi-flag shell snippets through `bash script.sh`.
- **whisper on music-only audio:** it hallucinates ("Thanks for watching", lyrics, glyph soup).
- **Cut beats:** fewer, legible beats beat many tiny ones. Crop to the UI region that matters, and speed up waits, not clicks.
- **Existing product footage first:** before asking for a recording, look for earlier captures in the repo (brag/hyperframes `work/cap/*` frame sequences with timing logs, landing-page media, mobile screenshots). Mobile screenshots (e.g. 1170×2532) make great phone-native swipe montages.
- **Desktop (landscape) recordings:** cut into tight 9:16 crops per beat, and use `fit` for wide dialogs. Add a tap-ring sticker when there's no cursor.
- **Captions on light UI** must be `box`, never `classic`.
- **Always look at full-res frames of the AI clips** for limb, sock and finger artifacts. Users notice them. Fix with a crop before regenerating.
- **Large outputs:** grain inflates file size (about 28MB for 20s). That's fine for Meta. Lower `grain` if it needs to be smaller.
