# Caption spec (720×1280 canvas)

Captions are PNGs made with `scripts/cap.py` and overlaid by `assemble.py`. This avoids needing ffmpeg drawtext or libass, which many builds lack. Each PNG is full width with 20px of top padding, so the overlay `y` is the text top minus 20.

## Styles

| Style | Look | Use for | Typical size |
|---|---|---|---|
| `classic` | White text, soft dark outline (2px blur), no box. This is IG/TikTok "Classic". | Hook, step captions | 48–54 hook/steps, 54 for short exclamations ("that's it??🤯") |
| `box` | Black text on a white rounded box per line | Result, payoff, CTA | 42–46 |
| `dark` | White text on a black rounded box | Small sub-CTA under a box caption ("free to start 👇") | 28–32 |

- **Font:** Helvetica Neue Medium on macOS, then Poppins Bold, then DejaVu Bold as fallbacks. Override with `UGLY_AD_FONT=/path/font.ttf`. For emoji, override with `UGLY_AD_EMOJI_FONT`.
- **Lines:** split on `|`, at most 3 lines, line height 1.22× the size.
- **Width:** `assemble.py` shrinks the size in 2px steps until the text fits the horizontal safe zone. Spanish is usually 10–20% longer, so it shrinks on its own. Use `size_by_lang` to pin a size per language.

**Over white or light app UI, never use `classic`.** White text disappears there. Use `box` for every caption that sits on a light screen recording, and keep `classic` for faces and dark footage.

## Safe zone (Meta Reels/Stories)
- Keep the top 14% (y < 180) and the bottom 35% (y > 832) clear. That is where the profile row, the caption and the CTA button sit.
- Keep about 6% clear on each side (x 43–677).
- `assemble.py` warns when a caption falls outside the safe zone. Fix each warning unless it is a deliberate choice.

## Placement playbook
- **Hook:** `y≈170`, in the headroom above the face. That's why still prompts ask for "empty space above her head".
- **Step captions:** `y≈500–760`, placed so they don't cover the UI element the step is about. Put the caption over an unimportant region next to the button or field.
- **Payoff/CTA over a face:** `y≈170–330`, above the forehead. Check that the box doesn't cover the eyes.
- **Checking placement:** placement is visual work. After a draft render, open the `_sheet.jpg`, look at the caption over every beat, then adjust `y` and re-render. Caption-only changes re-render fast because segments are cached.

## Copy rules
- 2–5 words per step, written as imperatives: "go to X", "paste this link", "hit Connect👇".
- Stick 1–2 emoji to the last word: 😭😭 for the hook, ✅ for done, 👇 for a click or CTA, 🤯 for a reveal, 🔥 for a result, 💀 for self-deprecating jokes.
- Mixed or lowercase casing is fine. Use "??" and "lol". Small typos are allowed but optional.
