#!/usr/bin/env python3
"""Render an ugly ad from a declarative timeline (one MP4 per language).

usage: assemble.py TIMELINE.json [--lang en] [--draft] [--no-sheet]

All relative paths in the timeline resolve against the timeline's directory.
Segments are normalized one by one (cached by content hash in build/), concatenated,
captions are rendered with cap.py (auto-shrunk to fit the safe zone) and overlaid,
then audio (music bed / SFX / silence) is mixed. Prints the absolute caption timeline
and writes a contact sheet next to every output for visual QA.
Schema: see references/timeline-schema.md and templates/timeline.example.json.
"""
import argparse
import hashlib
import json
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))


def sh(cmd):
    p = subprocess.run(cmd, capture_output=True, text=True)
    if p.returncode != 0:
        sys.exit(f"FAILED: {' '.join(cmd)}\n{p.stderr[-3000:]}")
    return p.stdout


def duration(path):
    return float(sh(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", path]).strip())


class Builder:
    def __init__(self, tl_path, draft):
        self.tl = json.load(open(tl_path))
        self.root = os.path.dirname(os.path.abspath(tl_path))
        c = self.tl.get("canvas", {})
        self.W, self.H, self.FPS = c.get("w", 720), c.get("h", 1280), c.get("fps", 30)
        self.build = self.p(self.tl.get("build_dir", "build"))
        os.makedirs(self.build, exist_ok=True)
        self.crf = "28" if draft else "18"
        sz = self.tl.get("safe_zone", {})
        self.safe_x = sz.get("x", [round(self.W * 0.06), round(self.W * 0.94)])
        self.safe_y = sz.get("y", [round(self.H * 0.14), round(self.H * 0.65)])

    def p(self, path):
        return path if os.path.isabs(path) else os.path.join(self.root, path)

    # ---------- segments ----------
    def fill(self):
        return (f"scale={self.W}:{self.H}:force_original_aspect_ratio=increase,"
                f"crop={self.W}:{self.H},setsar=1,fps={self.FPS}")

    def clip_chain(self, c):
        """trim/speed/crop/scale for one clip -> filter string (input label not included)."""
        f = []
        if c.get("type") != "image":
            a, b = c.get("in", 0), c.get("out")
            f.append(f"trim=start={a}" + (f":end={b}" if b is not None else ""))
            f.append(f"setpts=(PTS-STARTPTS)/{c.get('speed', 1)}")
        cr = c.get("crop")
        if cr:  # [w,x,y] keeps 9:16, or [w,h,x,y]
            w, h, x, y = (cr[0], int(cr[0] * self.H / self.W) // 2 * 2, cr[1], cr[2]) if len(cr) == 3 else cr
            f.append(f"crop={w}:{h}:{x}:{y}")
        if not c.get("fit"):
            f.append(self.fill())
        return ",".join(f)

    def fit_chain(self, i, c):
        """Landscape crop -> full-width card at fit.y over a dark blurred fill of itself (desktop recordings)."""
        ft = c["fit"] if isinstance(c["fit"], dict) else {}
        y = ft.get("y", "(H-h)/2")
        return (f"[{i}:v]{self.clip_chain(c)},split[r{i}a][r{i}b];"
                f"[r{i}a]{self.fill()},boxblur=20:2,eq=brightness=-{ft.get('darken', 0.3)}[r{i}bg];"
                f"[r{i}b]scale={self.W}*{ft.get('scale', 1)}:-2,setsar=1[r{i}fg];"
                f"[r{i}bg][r{i}fg]overlay=(W-w)/2:{y},fps={self.FPS},format=yuv420p[c{i}]")

    def phone_look(self, inp, pl, out):
        """Clean footage -> tilted, shrunk 'filmed on a phone' card over a dark blurred copy of itself."""
        tilt = pl.get("tilt_deg", -3) * 3.14159265 / 180
        sc = pl.get("scale", 0.86)
        fw, fh = int(self.W * sc) // 2 * 2, int(self.H * sc) // 2 * 2
        return (f"[{inp}]split[pa][pb];[pa]boxblur=20:2,eq=brightness=-0.25[pbg];"
                f"[pb]scale={fw}:{fh},format=rgba,rotate={tilt:.4f}:ow=rotw({tilt:.4f}):oh=roth({tilt:.4f}):fillcolor=0x00000000[pfg];"
                f"[pbg][pfg]overlay=(W-w)/2:(H-h)/2+{pl.get('y_offset', 20)}[{out}]")

    def render_segment(self, s):
        key = json.dumps(s, sort_keys=True) + self.crf
        srcs = [c["src"] for c in s.get("clips", [s])]
        for src in srcs:
            key += str(os.path.getmtime(self.p(src)))
        out = os.path.join(self.build, f"seg_{s['id']}_{hashlib.sha1(key.encode()).hexdigest()[:10]}.mp4")
        if os.path.exists(out):
            return out
        ins, fc = [], []
        clips = s["clips"] if s.get("type") == "swipe" else [s]
        for i, c in enumerate(clips):
            if c.get("type") == "image" or c["src"].lower().endswith((".png", ".jpg", ".jpeg", ".webp")):
                c = {**c, "type": "image"}
                ins += ["-loop", "1", "-t", str(c.get("duration", 2)), "-i", self.p(c["src"])]
            else:
                ins += ["-i", self.p(c["src"])]
            if c.get("fit"):
                fc.append(self.fit_chain(i, c))
            else:
                fc.append(f"[{i}:v]{self.clip_chain(c)},format=yuv420p[c{i}]")
        last = "c0"
        if len(clips) > 1:  # swipe montage: slide-up transitions between short clips
            td = s.get("transition", 0.15)
            offs = 0
            for i in range(1, len(clips)):
                offs += self._clip_len(clips[i - 1]) - td
                fc.append(f"[{last}][c{i}]xfade=transition={s.get('transition_type', 'slideup')}:duration={td}:offset={offs:.3f}[x{i}]")
                last = f"x{i}"
        post = []
        if s.get("phone_look"):
            fc.append(self.phone_look(last, s["phone_look"] if isinstance(s["phone_look"], dict) else {}, "pl"))
            last = "pl"
        if s.get("freeze"):
            post.append(f"tpad=stop_mode=clone:stop_duration={s['freeze']}")
            if s.get("freeze_darken"):
                body = self._clip_len(s)
                post.append(f"eq=brightness=-{s['freeze_darken']}:enable='gte(t,{body:.3f})'")
        if s.get("zoom"):  # slow push-in, e.g. {"zoom": 1.08}
            z = s["zoom"]
            post.append(f"scale=iw*{z}:ih*{z},crop={self.W}:{self.H}")
        if s.get("grain"):
            post.append(f"noise=alls={s['grain']}:allf=t")
        post.append(f"fps={self.FPS},format=yuv420p")
        fc.append(f"[{last}]{','.join(post)}[out]")
        sh(["ffmpeg", "-v", "error", "-y", *ins, "-filter_complex", ";".join(fc), "-map", "[out]", "-an",
            "-c:v", "libx264", "-preset", "medium", "-crf", self.crf, "-r", str(self.FPS), out])
        return out

    def _clip_len(self, c):
        if c.get("type") == "image" or c["src"].lower().endswith((".png", ".jpg", ".jpeg", ".webp")):
            return c.get("duration", 2)
        b = c.get("out")
        if b is None:
            b = duration(self.p(c["src"]))
        return (b - c.get("in", 0)) / c.get("speed", 1)

    # ---------- captions ----------
    def caption_png(self, cap, lang, idx):
        text = cap["text"][lang] if isinstance(cap["text"], dict) else cap["text"]
        size = cap.get("size_by_lang", {}).get(lang, cap.get("size", 48))
        d = os.path.join(self.build, "cap", lang)
        os.makedirs(d, exist_ok=True)
        out = os.path.join(d, f"{idx:02d}.png")
        while True:
            bb = list(map(int, sh([sys.executable, os.path.join(HERE, "cap.py"), out, text, cap.get("style", "classic"),
                                   str(size), "--width", str(self.W)]).split()))
            if (bb[0] >= self.safe_x[0] and bb[2] <= self.safe_x[1]) or size <= 24:
                break
            size -= 2  # auto-shrink until it fits the horizontal safe zone
        y = cap.get("y", 170)
        if y + 20 < self.safe_y[0] or y + bb[3] > self.safe_y[1]:
            print(f"  WARN caption {idx} [{lang}] y={y}..{y + bb[3]} outside safe y {self.safe_y}", file=sys.stderr)
        return out, size, text

    # ---------- main ----------
    def run(self, langs, sheet):
        segs = self.tl["segments"]
        files, starts, t = {}, {}, 0.0
        print("segments:")
        for s in segs:
            f = self.render_segment(s)
            d = duration(f)
            files[s["id"]], starts[s["id"]] = (f, d), t
            print(f"  {t:6.2f}-{t + d:6.2f}  {s['id']:<12} {os.path.basename(s.get('src', 'swipe'))}")
            t += d
        total = t
        print(f"total {total:.2f}s")

        for lang in langs:
            caps = []
            for i, c in enumerate(self.tl.get("captions", [])):
                if isinstance(c.get("text"), dict) and lang not in c["text"]:
                    continue
                if "seg" in c:
                    s0, d = starts[c["seg"]], files[c["seg"]][1]
                    a = s0 + c.get("from", 0)
                    to = c.get("to")
                    b = s0 + d if to is None else (s0 + d + to if to < 0 else s0 + to)
                    if c.get("until_seg"):
                        b = starts[c["until_seg"]] + files[c["until_seg"]][1]
                else:
                    a, b = c["start"], c.get("end", total)
                if "image" in c:  # sticker / tap ring: placed at x,y as-is
                    caps.append((a, b, c.get("y", 0), self.p(c["image"]), 0, f"[image {os.path.basename(c['image'])}]", c.get("x", 0)))
                    continue
                png, size, text = self.caption_png(c, lang, i)
                caps.append((a, b, c.get("y", 170), png, size, text, 0))

            out = self.p(self.tl.get("output", "out/ad_{lang}.mp4").format(lang=lang))
            os.makedirs(os.path.dirname(out), exist_ok=True)
            ins = sum([["-i", files[s["id"]][0]] for s in segs], [])
            n = len(segs)
            for _a, _b, _y, png, *_r in caps:
                ins += ["-i", png]
            fc = ["".join(f"[{i}:v]" for i in range(n)) + f"concat=n={n}:v=1:a=0[v0]"]
            last = "v0"
            for j, (a, b, y, _png, _s, _t, x) in enumerate(caps):
                fc.append(f"[{last}][{n + j}:v]overlay={x}:{y}:enable='between(t,{a:.3f},{b - 0.001:.3f})'[v{j + 1}]")
                last = f"v{j + 1}"
            fc.append(f"[{last}]format=yuv420p[vout]")

            au = self.tl.get("audio", {})
            ai = n + len(caps)
            amix = []
            if au.get("music"):
                ins += ["-i", self.p(au["music"])]
                fade = au.get("fade_out", 0.5)
                fc.append(f"[{ai}:a]atrim=start={au.get('music_start', 0)},asetpts=PTS-STARTPTS,atrim=0:{total:.3f},"
                          f"volume={au.get('music_gain', 1.0)},afade=t=out:st={total - fade:.3f}:d={fade}[mus]")
                amix.append("[mus]")
                ai += 1
            for k, x in enumerate(au.get("sfx", [])):
                at = x["at"] if "at" in x else starts[x["seg"]] + x.get("offset", 0)
                ins += ["-i", self.p(x["src"])]
                ms = int(at * 1000)
                fc.append(f"[{ai}:a]adelay={ms}|{ms},volume={x.get('gain', 0.4)}[sfx{k}]")
                amix.append(f"[sfx{k}]")
                ai += 1
            if not amix:
                ins += ["-f", "lavfi", "-t", f"{total:.3f}", "-i", "anullsrc=r=44100:cl=stereo"]
                fc.append(f"[{ai}:a]anull[aout]")
            else:
                norm = ",loudnorm=I=-14:TP=-1:LRA=7" if au.get("loudnorm", True) else ""
                fc.append(f"{''.join(amix)}amix=inputs={len(amix)}:normalize=0:duration=longest,"
                          f"apad,atrim=0:{total:.3f}{norm},aresample=44100[aout]")
            sh(["ffmpeg", "-v", "error", "-y", *ins, "-filter_complex", ";".join(fc), "-map", "[vout]", "-map", "[aout]",
                "-c:v", "libx264", "-crf", "20" if self.crf == "18" else "28", "-pix_fmt", "yuv420p", "-r", str(self.FPS),
                "-c:a", "aac", "-b:a", "160k", "-ar", "44100", "-t", f"{total:.3f}", "-movflags", "+faststart", out])
            print(f"\n[{lang}] {out}  ({total:.2f}s)")
            for a, b, y, _png, size, text, _x in caps:
                print(f"  {a:6.2f}-{b:6.2f}  y={y:<4} {size}px  {text.replace('|', ' / ')}")
            if sheet:
                sp = os.path.splitext(out)[0] + "_sheet.jpg"
                sh([os.path.join(HERE, "sheet.sh"), out, sp])
                print(f"  sheet: {sp}")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("timeline")
    ap.add_argument("--lang", action="append")
    ap.add_argument("--draft", action="store_true", help="fast low-quality render for iteration")
    ap.add_argument("--no-sheet", action="store_true")
    a = ap.parse_args()
    b = Builder(a.timeline, a.draft)
    langs = a.lang or b.tl.get("langs", ["en"])
    b.run(langs, not a.no_sheet)


if __name__ == "__main__":
    main()
