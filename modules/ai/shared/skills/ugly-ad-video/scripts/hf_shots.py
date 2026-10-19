#!/usr/bin/env python3
"""Idempotent Higgsfield runner for the AI-character shots of an ugly ad.

usage:
  hf_shots.py SHOTS.json cost                     # read-only credit estimate (no spend)
  hf_shots.py SHOTS.json stills  [--only ID ...]  # cheap anchor stills  -> gen/<id>_still.png + gen/stills.jpg
  hf_shots.py SHOTS.json animate [--only ID ...]  # image-to-video        -> gen/<id>.mp4 + gen/<id>_sheet.jpg
  hf_shots.py SHOTS.json redo ID still|video      # forget a stage so the next run regenerates it
  hf_shots.py SHOTS.json status

State lives in <dir of SHOTS.json>/gen/state.json. Finished stages are never re-run (no double spend).
Every generate call SPENDS CREDITS: run `cost` first and get the user's go-ahead.
See templates/shots.example.json for the schema.
"""
import argparse
import json
import os
import re
import subprocess
import sys
import urllib.request
from concurrent.futures import ThreadPoolExecutor


def flags(params):
    out = []
    for k, v in (params or {}).items():
        if isinstance(v, bool):
            v = "true" if v else "false"
        out += [f"--{k}", str(v)]
    return out


def run(cmd):
    p = subprocess.run(cmd, capture_output=True, text=True)
    if p.returncode != 0:
        raise RuntimeError(f"{' '.join(cmd[:4])}...: {p.stderr.strip() or p.stdout.strip()}")
    return p.stdout


def gen(model, prompt, params, media):
    cmd = ["higgsfield", "generate", "create", model, "--prompt", prompt] + flags(params)
    for role, val in (media or {}).items():
        cmd += [f"--{role.replace('_', '-')}", val]
    cmd += ["--wait", "--wait-timeout", "20m", "--json"]
    out = run(cmd)
    job = json.loads(out[out.index("["):])[0]
    if job.get("status") != "completed" or not job.get("result_url"):
        raise RuntimeError(f"job {job.get('id')} status={job.get('status')}")
    return job


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("shots")
    ap.add_argument("cmd", choices=["cost", "stills", "animate", "redo", "status"])
    ap.add_argument("args", nargs="*")
    ap.add_argument("--only", nargs="*")
    a = ap.parse_args()

    spec = json.load(open(a.shots))
    root = os.path.dirname(os.path.abspath(a.shots))
    gdir = os.path.join(root, spec.get("gen_dir", "gen"))
    os.makedirs(gdir, exist_ok=True)
    sp = os.path.join(gdir, "state.json")
    state = json.load(open(sp)) if os.path.exists(sp) else {}
    save = lambda: json.dump(state, open(sp, "w"), indent=2)  # noqa: E731

    ch = spec.get("character", {})
    still_model = spec.get("still_model", "text2image_soul_v2")
    video_model = spec.get("video_model", "seedance_2_0")
    shots = [s for s in spec["shots"] if not a.only or s["id"] in a.only]

    def still_model_of(s):
        return s.get("still_model", still_model)

    def ref(v):
        """"@<shot_id>" -> that shot's still job id (chain an edit off another shot's still)."""
        if isinstance(v, str) and v.startswith("@"):
            st = state.get(v[1:], {})
            if not st.get("still_job"):
                raise RuntimeError(f"{v}: referenced still not generated yet")
            return st["still_job"]
        return v

    def still_args(s):
        c = {**ch, **s.get("character", {})}
        model = still_model_of(s)
        params = {"aspect_ratio": spec.get("aspect_ratio", "9:16"), **spec.get("still_params", {}), **s.get("still_params", {})}
        media = {k: ref(v) for k, v in {**spec.get("still_media", {}), **s.get("still_media", {})}.items()}
        if c.get("soul_id") and model.startswith("text2image_soul"):
            params["soul-id"] = c["soul_id"]
        if c.get("reference_image") and "image" not in media:
            media["image"] = c["reference_image"]
        prompt = s["still_prompt"] if not c.get("look") else f"{s['still_prompt']}, {c['look']}"
        return prompt, params, media

    def video_args(s):
        params = {"aspect_ratio": spec.get("aspect_ratio", "9:16"), **spec.get("video_params", {}), **s.get("video_params", {})}
        st = state.get(s["id"], {})
        start = s.get("start_image") or st.get("still_job") or st.get("still_path")
        if not start:
            raise RuntimeError(f"{s['id']}: no still yet; run `stills` first or set start_image")
        return s["motion_prompt"], params, {"start_image": start}

    if a.cmd == "status":
        print(json.dumps(state, indent=2))
        return

    if a.cmd == "redo":
        sid, stage = a.args
        st = state.get(sid, {})
        keys = ["still_job", "still_path", "still_url"] if stage == "still" else []
        keys += ["video_job", "video_path", "video_url"]  # a new still invalidates the video too
        for k in keys:
            st.pop(k, None)
        save()
        print(f"{sid}: cleared {keys}")
        return

    if a.cmd == "cost":
        total = 0.0
        for s in shots:
            jobs = [] if s.get("start_image") else [(still_model_of(s), {**spec.get("still_params", {}), **s.get("still_params", {})})]
            jobs.append((video_model, {"aspect_ratio": spec.get("aspect_ratio", "9:16"),
                                       **spec.get("video_params", {}), **s.get("video_params", {})}))
            for model, params in jobs:
                params = {k: v for k, v in params.items() if k != "soul-id"}
                out = run(["higgsfield", "generate", "cost", model, "--prompt", "x"] + flags(params))
                m = re.search(r"([\d.]+)\s*credits", out)
                c = float(m.group(1)) if m else 0
                total += c
                print(f"{s['id']:<12} {model:<22} {c:>7.2f} cr")
        print(f"{'TOTAL':<35} {total:>7.2f} cr  (budget ~2x for retries)")
        print(run(["higgsfield", "account", "status"]).strip())
        return

    def do(s):
        st = state.setdefault(s["id"], {})
        try:
            if a.cmd == "stills":
                if s.get("start_image") or st.get("still_path"):
                    return f"{s['id']}: still skip (exists)"
                job = gen(still_model_of(s), *still_args(s))
                path = os.path.join(gdir, f"{s['id']}_still.png")
                urllib.request.urlretrieve(job["result_url"], path)
                st.update(still_job=job["id"], still_path=path, still_url=job["result_url"])
                return f"{s['id']}: still -> {path}"
            if st.get("video_path"):
                return f"{s['id']}: video skip (exists)"
            job = gen(video_model, *video_args(s))
            path = os.path.join(gdir, f"{s['id']}.mp4")
            urllib.request.urlretrieve(job["result_url"], path)
            st.update(video_job=job["id"], video_path=path, video_url=job["result_url"])
            subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", path, "-vf", "fps=3,scale=180:-1,tile=6x2",
                            "-frames:v", "1", os.path.join(gdir, f"{s['id']}_sheet.jpg")])
            return f"{s['id']}: video -> {path} (review {s['id']}_sheet.jpg)"
        except Exception as e:  # keep other shots going
            return f"{s['id']}: FAILED {e}"

    # shots whose still_media references another shot ("@id") run in a second wave
    results = []
    dep = lambda s: a.cmd == "stills" and any(str(v).startswith("@") for v in s.get("still_media", {}).values())  # noqa: E731
    for wave in ([s for s in shots if not dep(s)], [s for s in shots if dep(s)]):
        with ThreadPoolExecutor(max_workers=4) as ex:
            for line in ex.map(do, wave):
                print(line)
                results.append(line)
        save()

    if a.cmd == "stills":
        paths = [state[s["id"]]["still_path"] for s in spec["shots"] if state.get(s["id"], {}).get("still_path")]
        if paths:
            ins = sum([["-i", p] for p in paths], [])
            fc = "".join(f"[{i}]scale=360:640:force_original_aspect_ratio=increase,crop=360:640[p{i}];" for i in range(len(paths)))
            fc += "".join(f"[p{i}]" for i in range(len(paths))) + (f"hstack={len(paths)}" if len(paths) > 1 else "null")
            subprocess.run(["ffmpeg", "-v", "error", "-y", *ins, "-filter_complex", fc, os.path.join(gdir, "stills.jpg")])
            print(f"review: {os.path.join(gdir, 'stills.jpg')}")
    if any("FAILED" in r for r in results):
        print("some shots FAILED: an 'nsfw' status is usually a false positive on skin/pose; tweak the still "
              "(more clothing, tighter framing) or the motion prompt, `redo <id> still`, and rerun", file=sys.stderr)
        sys.exit(1)


if __name__ == "__main__":
    main()
