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

    # 2b) v4 RPG rules + content (R10)
    rpg_summary = {"attrs": 0, "skills": 0, "clues": 0, "thoughts": 0, "items": 0}
    try:
        rules = json.load(open(os.path.join(ROOT, "data", "rpg_rules.json"), encoding="utf-8"))
        content = json.load(open(os.path.join(ROOT, "data", "rpg_content.json"), encoding="utf-8"))
    except Exception as e:  # noqa
        errors.append(f"cannot parse rpg_rules.json / rpg_content.json: {e}")
        rules, content = {}, {}
    if rules:
        attrs = rules.get("attributes", {})
        skills = rules.get("skills", {})
        diffs = rules.get("difficulties", {})
        rpg_summary["attrs"] = len(attrs)
        rpg_summary["skills"] = len(skills)
        if len(attrs) != 4:
            errors.append(f"rpg_rules attributes expected 4, got {len(attrs)}")
        if len(skills) != 6:
            errors.append(f"rpg_rules skills expected 6, got {len(skills)}")
        for sid, sdef in skills.items():
            aid = sdef.get("attribute", "")
            if aid not in attrs:
                errors.append(f"rpg_rules skill {sid} has unknown attribute {aid!r}")
            elif sid not in attrs[aid].get("skills", []):
                errors.append(f"rpg_rules attribute {aid} does not list skill {sid}")
        if len(diffs) != 5:
            errors.append(f"rpg_rules difficulties expected 5, got {len(diffs)}")
        levels = rules.get("level_rewards", {}).get("levels", {})
        for lv in range(2, 21):
            if str(lv) not in levels:
                errors.append(f"rpg_rules level_rewards.levels missing level {lv}")
        if "thought" not in rules.get("slots", {}) or "stationery" not in rules.get("slots", {}):
            errors.append("rpg_rules slots must define thought + stationery")
    if content:
        stages = ["askhistorians", "neutralpolitics", "amitheasshole", "explainlikeimfive", "historymemes"]
        kinds = {"npc", "spot", "thread"}
        voices = content.get("voices", {})
        if len(voices) != 6:
            errors.append(f"rpg_content voices expected 6, got {len(voices)}")
        for vid, vdef in voices.items():
            if len(vdef.get("lines", [])) < 6:
                errors.append(f"rpg_content voice {vid} needs >= 6 lines")
            if str(vdef.get("attribute", "")) not in rules.get("attributes", {}):
                errors.append(f"rpg_content voice {vid} has unknown attribute {vdef.get('attribute')!r}")
        dialog = content.get("dialog", {})
        if len(dialog) != 5:
            errors.append(f"rpg_content dialog expected 5 NPCs, got {len(dialog)}")
        for npc_id, per in dialog.items():
            for state in ["available", "active", "locked", "ready", "claimed"]:
                lines = per.get(state, [])
                if len(lines) < 2:
                    errors.append(f"rpg_content dialog {npc_id}.{state} needs >= 2 lines")
                for entry in lines:
                    if entry.get("voice") not in voices:
                        errors.append(f"rpg_content dialog {npc_id}.{state} has unknown voice {entry.get('voice')!r}")
        clues = content.get("clues", [])
        rpg_summary["clues"] = len(clues)
        if len(clues) != 15:
            errors.append(f"rpg_content clues expected 15, got {len(clues)}")
        seen_ids = set()
        per_stage = Counter()
        for cl in clues:
            cid = cl.get("id", "")
            if not cid or cid in seen_ids:
                errors.append(f"rpg_content clue id missing/duplicate: {cid!r}")
            seen_ids.add(cid)
            if cl.get("stage") not in stages:
                errors.append(f"rpg_content clue {cid} has unknown stage {cl.get('stage')!r}")
            if cl.get("kind") not in kinds:
                errors.append(f"rpg_content clue {cid} has unknown kind {cl.get('kind')!r}")
            per_stage[(cl.get("stage"), cl.get("kind"))] += 1
            for field in ["title", "text", "voice_line"]:
                if not str(cl.get(field, "")).strip():
                    errors.append(f"rpg_content clue {cid} missing {field}")
            chk = cl.get("check", {})
            if chk.get("skill") not in skills:
                errors.append(f"rpg_content clue {cid} check has unknown skill {chk.get('skill')!r}")
            if chk.get("difficulty") not in diffs:
                errors.append(f"rpg_content clue {cid} check has unknown difficulty {chk.get('difficulty')!r}")
            if chk.get("type") not in ("white", "red"):
                errors.append(f"rpg_content clue {cid} check has bad type {chk.get('type')!r}")
        for st in stages:
            for kd in kinds:
                if per_stage[(st, kd)] != 1:
                    errors.append(f"rpg_content clue grid {st}/{kd} expected 1, got {per_stage[(st, kd)]}")
        thoughts = content.get("thoughts", [])
        rpg_summary["thoughts"] = len(thoughts)
        if len(thoughts) != 8:
            errors.append(f"rpg_content thoughts expected 8, got {len(thoughts)}")
        tids = set()
        for th in thoughts:
            tid = th.get("id", "")
            if not tid or tid in tids:
                errors.append(f"rpg_content thought id missing/duplicate: {tid!r}")
            tids.add(tid)
            if not th.get("effects"):
                errors.append(f"rpg_content thought {tid} has no effects")
            if th.get("unlock", {}).get("type") not in ("level", "badge", "first_clear", "clue_count", "reputation"):
                errors.append(f"rpg_content thought {tid} has bad unlock type")
        items = content.get("shop_items", [])
        rpg_summary["items"] = len(items)
        if len(items) != 12:
            errors.append(f"rpg_content shop_items expected 12, got {len(items)}")
        slot_counts = Counter()
        iids = set()
        slot_order = ["nib", "ink", "paper", "lamp"]
        for it in items:
            iid = it.get("id", "")
            if not iid or iid in iids:
                errors.append(f"rpg_content shop item id missing/duplicate: {iid!r}")
            iids.add(iid)
            slot = it.get("slot", "")
            if slot not in slot_order:
                errors.append(f"rpg_content shop item {iid} has unknown slot {slot!r}")
            slot_counts[slot] += 1
            price = int(it.get("price", 0))
            if price < 30 or price > 120:
                errors.append(f"rpg_content shop item {iid} price {price} out of 30..120")
            if not it.get("effects"):
                errors.append(f"rpg_content shop item {iid} has no effects")
        for slot in slot_order:
            if slot_counts[slot] != 3:
                errors.append(f"rpg_content shop slot {slot} expected 3 items, got {slot_counts[slot]}")
        rep = content.get("reputation", {})
        if sorted(rep.keys()) != sorted(stages):
            errors.append(f"rpg_content reputation keys mismatch: {sorted(rep.keys())}")
        if "default" not in content.get("commentary", {}):
            errors.append("rpg_content commentary needs a default entry")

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
        "[data] OK: game_data sha=%s posts=%d campaign=%d q=%d badges=%d | real=%d (Reddit %d / Bluesky %d) | crpg npcs=%d pickups=%d | rpg attrs=%d skills=%d clues=%d thoughts=%d items=%d"
        % (
            base["immutable"]["data/game_data.json"]["sha256"][:12],
            actual["posts"], actual["campaign"], actual["questions_total"], actual["badges"],
            actual["real_items"], actual["real_reddit"], actual["real_bluesky"],
            actual["crpg_npcs"], actual["crpg_pickups"],
            rpg_summary["attrs"], rpg_summary["skills"], rpg_summary["clues"], rpg_summary["thoughts"], rpg_summary["items"],
        )
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())