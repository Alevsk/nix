#!/usr/bin/env python3
"""Render an ugly-ad caption to a transparent PNG (full canvas width) for ffmpeg overlay.

usage: cap.py OUT.png "line1|line2|line3" STYLE [SIZE] [--width 720]

STYLE:
  classic  white text, soft dark outline, no box   (TikTok/IG "Classic", hook + step captions)
  box      black text on per-line white rounded box (payoff / CTA captions)
  dark     white text on per-line black rounded box (small sub-CTA line)

Lines are split on "|". Emoji are rendered in color. The PNG has 20px top padding:
overlay it at y = (desired text top - 20). Prints the text bbox "x0 y0 x1 y1" so callers can
check the safe zone (default safe x range for 720 wide: 43..677).
Needs Pillow (python3 -m pip install pillow).
"""
import argparse
import os
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

FONT_CANDIDATES = [
    ("/System/Library/Fonts/HelveticaNeue.ttc", 10),  # macOS, Medium (closest to IG Classic)
    (os.path.expanduser("~/Library/Fonts/Poppins-Bold.ttf"), 0),
    ("/usr/share/fonts/truetype/poppins/Poppins-Bold.ttf", 0),
    ("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 0),
]
EMOJI_CANDIDATES = [
    ("/System/Library/Fonts/Apple Color Emoji.ttc", 160),
    ("/usr/share/fonts/truetype/noto/NotoColorEmoji.ttf", 109),
    ("/usr/share/fonts/noto/NotoColorEmoji.ttf", 109),
]
ZW = "‍️"  # zero-width joiner / variation selector


def load(cands, size=None):
    env = os.environ.get("UGLY_AD_FONT" if size else "UGLY_AD_EMOJI_FONT")
    if env:
        cands = [(env, 0 if size else 109)] + list(cands)
    for path, arg in cands:
        if os.path.exists(path):
            return ImageFont.truetype(path, size, index=arg) if size else ImageFont.truetype(path, arg)
    sys.exit(f"no usable font found in {cands}; set UGLY_AD_FONT / UGLY_AD_EMOJI_FONT")


def is_emoji(c):
    return (ord(c) > 0x2100 and c not in "“”’‘…–—¿¡") or c in ZW


def runs(s):
    r = []
    for c in s:
        k = is_emoji(c)
        if r and r[-1][0] == k:
            r[-1][1] += c
        else:
            r.append([k, c])
    return r


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("out")
    ap.add_argument("text")
    ap.add_argument("style", choices=["classic", "box", "dark"])
    ap.add_argument("size", nargs="?", type=int, default=50)
    ap.add_argument("--width", type=int, default=720)
    a = ap.parse_args()
    size, W = a.size, a.width
    F = load(FONT_CANDIDATES, size)
    E = load(EMOJI_CANDIDATES)

    def width(s):
        w = 0
        for k, t in runs(s):
            w += len([c for c in t if c not in ZW]) * size * 1.1 if k else F.getlength(t)
        return int(w)

    def draw_line(img, s, x, y, fill):
        d = ImageDraw.Draw(img)
        for k, t in runs(s):
            if k:
                for c in t:
                    if c in ZW:
                        continue
                    g = Image.new("RGBA", (220, 220))
                    ImageDraw.Draw(g).text((0, 0), c, font=E, embedded_color=True)
                    g = g.crop(g.getbbox() or (0, 0, 1, 1)).resize((int(size * 1.05), int(size * 1.05)), Image.LANCZOS)
                    img.alpha_composite(g, (int(x), int(y + size * 0.02)))
                    x += size * 1.1
            else:
                d.text((x, y), t, font=F, fill=fill)
                x += F.getlength(t)

    lines = a.text.split("|")
    lh = int(size * 1.22)
    img = Image.new("RGBA", (W, lh * len(lines) + 40), (0, 0, 0, 0))
    if a.style == "classic":
        sh = Image.new("RGBA", img.size, (0, 0, 0, 0))
        for i, l in enumerate(lines):
            draw_line(sh, l, (W - width(l)) / 2, 20 + i * lh, (0, 0, 0, 200))
        sh = sh.filter(ImageFilter.GaussianBlur(2))
        for i, l in enumerate(lines):
            draw_line(img, l, (W - width(l)) / 2, 20 + i * lh, "white")
        img = Image.alpha_composite(sh, img)
    else:
        d = ImageDraw.Draw(img)
        padx, pady = int(size * 0.32), int(size * 0.12)
        for i, l in enumerate(lines):
            w = width(l)
            x, y = (W - w) / 2, 20 + i * lh
            d.rounded_rectangle((x - padx, y - pady, x + w + padx, y + size + pady * 1.6),
                                radius=int(size * 0.25), fill="black" if a.style == "dark" else "white")
            draw_line(img, l, x, y, "white" if a.style == "dark" else "black")
    img.save(a.out)
    bb = img.getbbox() or (0, 0, 0, 0)
    print(*bb)


if __name__ == "__main__":
    main()
