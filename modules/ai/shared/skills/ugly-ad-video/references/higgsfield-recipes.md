# Higgsfield recipes for ugly-ad character shots

Install the higgsfield CLI and run `higgsfield account status`. If the session has expired, ask the user to run `! higgsfield auth login`. For deeper model docs, load the `higgsfield-generate` skill. For training a new face, load `higgsfield-soul-id`.

## Pipeline: still first, then animate
1. **Anchor stills** (`hf_shots.py stills`): one still per shot, all from the same identity.
   - The still sets face, wardrobe, room, light and framing.
   - The video model only adds motion.
   - Cheap, so iterate here, not on video.
2. **Review** `gen/stills.jpg`: same face? headroom for the caption? phone-selfie look? no text, logos or phones in frame?
3. **Animate** (`hf_shots.py animate`) image-to-video with `start_image` = the still job id.
4. **Review** `gen/<id>_sheet.jpg`. Hands, glasses and teeth are where artifacts appear. Redo one shot with `hf_shots.py shots.json redo <id> video`, then run `animate --only <id>`.

## Identity options (pick one)
| Option | When | How |
|---|---|---|
| Existing Soul | The account has a fitting character | Run `higgsfield soul-id list`, then set `character.soul_id`. Still model `text2image_soul_v2`, about 0.12 cr per still. |
| Train a Soul | You want a recurring brand persona | Use the `higgsfield-soul-id` skill (costs credits, takes time). |
| Reference image | One good face image, no Soul | Set `character.reference_image` and `still_model: nano_banana_pro` (about 2 cr). Pass the first still as the reference for the later stills. |
| Marketing Studio preset avatar | Talking-presenter UGC with native audio | Run `higgsfield marketing-studio avatars list`. It is less controllable and pricier per second. Only use it if the brief needs speech. |

**No Soul, multiple characters in one `shots.json` (proven):**
- Generate the hook still with `text2image_soul_v2` and no soul (general Soul look, 0.12 cr).
- Make the payoff still an **edit of the hook still**: per-shot `"still_model": "nano_banana_pro"`, `"still_params": {"resolution": "2k"}`, `"still_media": {"image": "@<hook_id>"}` (about 2 cr). The `@id` refs resolve to that shot's still job, and these shots run in a second wave.
- Per-shot `still_params` override global ones. Don't put Soul-only params like `quality` globally when some shots use Nano Banana.
- Make sure the hook still **shows the face**. If the face is hidden (looking down), the edit invents a different person.

Known Souls on this account (verify they still exist with `soul-id list`): `Luna_Influencer` `581fe201-c2ca-4eb3-8a6b-b745f59ac2c1`, a female selfie creator; `Kimi_HackerGeek` `0d1ff4ed-40c7-4e9b-8570-c14e132b9c68`, a dev/geek.

## Video models (verified 2026-10; re-check prices with `hf_shots.py ... cost`)
| Model | Use | Key params | ~Cost |
|---|---|---|---|
| `seedance_2_0` | Default. Best motion and identity. | `--aspect_ratio 9:16` (the default is 16:9, always pass it), `--duration 4..15`, `--resolution 480p/720p/1080p`, `--genre comedy`, `--generate_audio false` (does not lower the cost), `--start-image` | 720p: 4s = 18, 5s = 22.5, 8s = 36 |
| `kling3_0` | Cheaper, simple single-plane motion | `--aspect_ratio 9:16 --duration 4 --mode pro --sound off --start-image` | pro: 4s = 10, 8s = 20 |
| `kling3_0_turbo` | Cheapest decent option | `start_image` only | 5s = 7.5 |
| `veo3_1` | Durations 4/6/8 only | `--variant veo-3-1-fast` | fast 4s = 16 |
| `seedance_2_0` + `--audio voice.mp3` | Lip-synced talking line (only if a great voice exists) | needs a start image | as above |

Avoid `seedance_2_0 --mode fast` and `seedance_2_0_mini`. Their cost lookups returned "Not found".

## Prompt patterns
- **Still prompt:** state the subject, setting, light, camera and negatives. Template: `iPhone front-camera selfie, {who} at {where}, {expression/pose}, plain {wall}, soft window daylight from {side}, slightly overexposed, natural skin texture, light phone grain, off-center framing with empty space above head, slight selfie tilt, amateur UGC photo, no text, no logos`
  - Put shared wardrobe and look in `character.look`. It is appended to every still prompt.
- **Motion prompt:** describe only the motion; do not re-describe the person. Template: `handheld front-camera selfie video, {beat 1}, then {beat 2}, then {hold}, subtle natural phone wobble, no talking, single continuous shot, no camera cut`

Proven beats:
- Hook: glasses off, then the arm bitten, then a dazed stare off-camera. Headphones yanked down, then a hand over the mouth. A slow lean toward the camera into "wait what" eyes. A double take at something off-screen.
- Payoff: a smug half-smile, then an eyebrow raise, then pointing at the camera. Leaning back with hands behind the head. A "chef's kiss".
- Never: holding a phone or monitor toward the camera with readable content, or text in frame.

## Failure modes seen in practice
- **`status "nsfw"` on harmless shots** (a woman in a hoodie with bare legs on a bed): a false positive. Regenerate the still with more clothing and tighter framing (chest up, "legs not visible") and a tamer gesture, then `redo <id> still` and rerun. Don't retry the same still.
- **Limb and sock fusion, extra fingers, warped glasses:** check the full-res frames, not just the sheet. Prefer a free fix: a `crop` punch-in that frames the person waist-up (e.g. `[540, 180, 0]` on 720×1280) removes leg artifacts and makes the face bigger. Only regenerate if the artifact is on the face or hands.
- **Motion that ends badly** (a mug pushed into the lens, a hand covering the face): trim `out` earlier, and for the end-card freeze jump-cut to a clean earlier frame with a tiny segment (`in: 1.5, out: 1.54, freeze: 2.4`).
- **Prompt for no bare legs, tighter framing and no socks when seated.** AI legs are the most common artifact.

## Budget
A typical ad has 2–3 shots: about 0.4 cr for stills plus 36–54 cr for Seedance at 720p 4s. Plan for about 2x that for retries. **Always show the `cost` output and get the user's go-ahead before `stills` or `animate`.** Both spend credits. `cost`, `status`, `model get`, `soul-id list` and `marketing-studio * list` are free.
