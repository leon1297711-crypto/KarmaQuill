# -*- coding: utf-8 -*-
"""Karma & Quill v4.0 data integrity guard.
Checks immutable game/real data hashes + counts against docs/v4/24h/data_baseline.json.
Exit code 0 = OK, 1 = FAIL.
"""
import hashlib
import json
import os
import sys
from collections import Counter

ROOT = r"D:\KarmaQuill-godot"
BASE = os.path.join(ROOT, "docs", "v4", "24h", "data_baseline.json")


def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def main():
    errors = []
    warnings = []
    if not os.path.exists(BASE):
        print("[data] FAIL: baseline missing:", BASE)
        return 1
    base = json.load(open(BASE, encoding="utf-8"))

    # 1) immutable files: exact hash + size
    for rel, meta in base.get("immutable", {}).items():
        p = os.path.join(ROOT, rel)
        if not os.path.exists(p):
            errors.append(f"missing immutable file: {rel}")
            continue
        size = os.path.getsize(p)
        digest = sha256(p)
        if size != meta["size"] or digest != meta["sha256"]:
            errors.append(f"immutable changed: {rel} (size {size} vs {meta['size']})")

    # 2) counts
    try:
        g = json.load(open(os.path.join(ROOT, "data", "game_data.json"), encoding="utf-8"))
        r = json.load(open(os.path.join(ROOT, "data", "real_data.json"), encoding="utf-8"))
        c = json.load(open(os.path.join(ROOT, "data", "crpg_data.json"), encoding="utf-8"))
    except Exception as e:  # noqa
        print("[data] FAIL: cannot parse data JSON:", e)
        return 1
    src = Counter(i.get("source") for i in r.get("items", []))
    actual = {
        "subs": len(g.get("subs", {})),
        "posts": len(g.get("posts", [])),
        "campaign": len(g.get("campaign", [])),
        "threads_per_stage": [len(x.get("threads", [])) for x in g.get("campaign", [])],
        "questions_total": sum(len(x.get("threads", [])) for x in g.get("campaign", [])),
        "task_pool": len(g.get("task_pool", [])),
        "badges": len(g.get("badges", [])),
        "tutorial_steps": len(g.get("tutorial", {}).get("steps", [])),
        "upgrade_pool_keys": len(g.get("UPGRADE_POOL", {})),
        "real_items": len(r.get("items", [])),
        "real_reddit": src.get("Reddit", 0),
        "real_bluesky": src.get("Bluesky", 0),
        "crpg_npcs": len(c.get("npcs", [])),
        "crpg_pickups": len(c.get("world", {}).get("pickups", [])),
        "crpg_tutorial_steps": len(c.get("tutorial", {}).get("steps", [])),
    }
    for k, expected in base.get("counts", {}).items():
        got = actual.get(k)
        if got != expected:
            errors.append(f"count mismatch: {k} expected={expected} got={got}")

    # 3) protected user save: warn only if hash differs (user may have played), never delete/overwrite
    for rel, meta in base.get("protected", {}).items():
        p = os.path.join(ROOT, rel)
        if not os.path.exists(p):
            errors.append(f"missing protected save: {rel}")
            continue
        if sha256(p) != meta["sha256"]:
            warnings.append(f"protected save hash changed (user played?): {rel}")

    # 4) v3.1 backup must exist
    bk = os.path.join(ROOT, "backup", "v3.1_before_v4", "build", "KarmaQuill.exe")
    if not os.path.exists(bk):
        errors.append("missing v3.1 backup exe: backup/v3.1_before_v4/build/KarmaQuill.exe")

    for w in warnings:
        print("[data] WARN:", w)
    if errors:
        for e in errors:
            print("[data] FAIL:", e)
        return 1
    print(
        "[data] OK: game_data sha=%s posts=%d campaign=%d q=%d badges=%d | real=%d (Reddit %d / Bluesky %d) | crpg npcs=%d pickups=%d"
        % (
            base["immutable"]["data/game_data.json"]["sha256"][:12],
            actual["posts"], actual["campaign"], actual["questions_total"], actual["badges"],
            actual["real_items"], actual["real_reddit"], actual["real_bluesky"],
            actual["crpg_npcs"], actual["crpg_pickups"],
        )
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())