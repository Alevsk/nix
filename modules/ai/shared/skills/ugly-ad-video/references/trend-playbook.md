# Ugly-ad playbook (research distilled, 2024–2026)

"Ugly ads" are lo-fi ads that look native to the feed: front-camera selfie, burned-in text, a screen filmed with a phone, hard cuts, no logo intro. They work because the message lands before the viewer files it as an ad. **Ugly means native, not illegible.** The hook and the value proposition still have to be crisp.

Evidence (vendor numbers, so read them as directional):
- Pattern Brands found the ugly variant wins in 3 of 4 tests.
- UGC-style creative gets about +31% hook rate and +33% CTR (Benly 2026).
- Lo-fi beats polished 3–5x on CVR/ROAS across 400+ DTC brands (Superads 2026).
- Polish still wins for premium or trust-heavy categories. In that case keep the person rough and the product footage clean.

## Canonical structure (18–24s, 9:16)

| Beat | Time | What | Notes |
|---|---|---|---|
| Hook | 0–3.5s | One continuous selfie shot of one person, plus the hook caption from frame 0 | Physical micro-action in the first second (glasses off, hand to mouth, headphones yanked), then a silent dazed stare off-camera. No talking, so no lip-sync tell. |
| Steps / demo | 3.5–11s | 4–9 beats of 0.6–2.5s from the user's recording | One 2–5 word imperative caption per beat ("paste this link"). Hard cuts. Speed up dead time with `speed`. Crop and zoom so the UI reads on a phone. |
| Result | 11–14s | The thing the product produces, actually shown | A real output (feed, video, dashboard), ideally "filmed" with `phone_look` or a swipe montage. |
| Payoff + CTA | 14–20s | The same character, smug, pointing at the camera, then a freeze-frame with a soft CTA | "literally just search X.com", "free to start 👇", "link in bio". No polished logo end card. |

The reference ad (an IG "Nadie me avisó que Claude ahora hacía videos😭😭" ad) used an 8s hook. Shorten it to about 3.4s when the whole ad must be about 20s.

## Hook formulas (the first 1.5s decides retention)
- **Discovery / outrage:**
  - "why did nobody tell me {I can X}😭😭"
  - "nadie me avisó que {X}😭😭"
  - "wait… why is nobody talking about this"
- **POV:**
  - "POV: you just {did hard thing} in {tiny time}"
  - "POV: your client wanted '{big thing}' and you said 'bet'💀"
- **Discovery, personal:**
  - "I was today years old when I found out {X}"
  - "I was paying {someone} $$$ for {X} 💀"
- **Reply-to-comment:** "Reply to @user: can you explain how this works??"
- **Rules:**
  - Be specific ("in 5 minutes" beats "easily").
  - Write it as a text to a friend. Never "Introducing" or "For a limited time".
  - Keep it to 6–10 words over 2–3 lines, with the emoji stuck to the last word.
  - Always write 3–5 hook variants over the same body. Only the hook PNG changes, so variants are free.

## Visual rules
- **Camera:** front camera, slight tilt, off-center, headroom above the head for the caption.
- **Setting and light:** window daylight, slightly overexposed, a real room (desk, bedroom, car, kitchen).
- **Wardrobe:** casual, little makeup.
- **Screen footage:** a phone filming a monitor (moiré, tilt) is ideal. A clean screen capture gets `phone_look`, `grain` and a crop.
- **Captions:** see `caption-spec.md`. White classic text for the hook and steps, white boxes for the payoff and CTA.
- **Leave in:** small typos, repeated captions and mixed casing are fine. They are part of the look.
- **Don't:**
  - Logo in the first 5s, stock footage, corporate voice, brand palette.
  - More than about 8 words on a screen.
  - Text in the top 14% or bottom 35% of the frame (Meta UI zones).

## Audio
- **Captions:** design for sound-on, but the story must work muted (burned-in captions are mandatory).
- **Music:**
  - Use music only. Robotic TTS is the fastest AI giveaway. Only use a voice if it is great.
  - **Trending or licensed Instagram songs cannot be used in paid Reels ads.** Use Meta Sound Collection, original audio, or a licensed track. The default is to deliver silent and let the user add a cleared track at upload.
- **SFX:** at most 2–3 (a whoosh on the first cut, a pop on the key click). Normalize to -14 LUFS.

## AI character rules (AI UGC)
- **Consistency:** use the same Soul / reference for every shot so the face matches. Make the still first, then animate with image-to-video.
- **Clip length:** generate 4s clips (the cheapest) and trim. Watch the first 1.5s and the hands, glasses and fingers. Regenerate on artifacts.
- **No AI screens:** never have the AI character hold a phone or monitor with readable content. It comes out as gibberish. Show the real product footage instead.
- **Legal and policy:**
  - The character is a generic "person discovering it". Never a named customer with fabricated results (an FTC fake-endorsement risk).
  - Meta auto-labels AI content (C2PA). Disclosing is the safe default.
  - Naming third-party brands in captions (e.g. "Claude") can slow ad review. Offer a generic fallback wording.
- **Privacy:** scrub emails, API keys, account names and bookmarks from the recordings by choosing cut ranges that avoid them, or crop or blur them out.

## Testing
- Ship the main version plus hook variants and language variants (EN/ES cost nothing extra).
- Kill losers within about 48h (under about 1% CTR).
- Optional: score a finished cut with the Higgsfield Virality Predictor (`brain_activity`, which costs credits).

Sources: modernretail.co (ugly ads), favoured.co.uk/ugly-ad-creative-2026, applica.agency, geisheker.com/ugly-ads, motionapp.com (native text overlay, top hooks), inreels.ai, ad-oven (ugly ads with AI), Meta Reels safe-zone guidance.
