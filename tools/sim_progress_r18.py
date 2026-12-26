#!/usr/bin/env python3
"""R18 progression pacing simulator for Karma & Quill (read-only).

Models a full 20-question playthrough (5 gates x 4 questions) straight from
data/rpg_rules.json + data/crpg_data.json, and checks the XP curve, level pacing,
badge XP (+25 each) and stage-claim XP (+25) against rpg_rules.xp_rules.pacing.

Usage:
  python tools/sim_progress_r18.py            # three scenarios + pacing check
  python tools/sim_progress_r18.py --detail   # also per-question trace for steady
  python tools/sim_progress_r18.py --stage-mastery  # pre-R18 model: +30 mastery once per stage only
"""
import argparse
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RULES = json.loads((ROOT / "data/rpg_rules.json").read_text(encoding="utf-8"))
CRPG = json.loads((ROOT / "data/crpg_data.json").read_text(encoding="utf-8"))
GAME = json.loads((ROOT / "data/game_data.json").read_text(encoding="utf-8"))

XP_RULES = RULES["xp_rules"]
SRC = XP_RULES["sources"]
BASE = int(XP_RULES["base"])
STEP = int(XP_RULES["step"])
MAX_LEVEL = int(XP_RULES.get("max_level", 20))


def xp_to_next(level: int) -> int:
    return BASE + (level - 1) * STEP


def total_xp_to_level(level: int) -> int:
    return sum(xp_to_next(i) for i in range(1, level))


def level_for_xp(xp: int) -> int:
    lvl = 1
    while lvl < MAX_LEVEL and xp >= total_xp_to_level(lvl + 1):
        lvl += 1
    return lvl


def level_for_karma_idx(karma: int) -> int:
    levels = RULES.get("legacy_levels", [0, 80, 220, 450, 800, 1300, 2000, 3000, 4500, 6500, 9000])
    idx = 0
    for i, need in enumerate(levels):
        if karma >= int(need):
            idx = i
    return idx


def grader_karma(score: int, warnings: int = 0) -> int:
    karma = 2 + int(round(score / 6.0))
    if score >= 85:
        karma += 4
    if warnings > 0:
        karma = max(1, karma - 2)
    return karma


def submission_xp(score: int, first_attempt: bool, first_mastery: bool) -> int:
    if first_attempt:
        xp = int(SRC["first_submit"]["base"]) + score // int(SRC["first_submit"]["score_divisor"])
    else:
        xp = int(SRC["retry_submit"]["bonus"])
    if first_mastery and score >= int(SRC["first_mastered"]["threshold"]):
        xp += int(SRC["first_mastered"]["bonus"])
    return xp


# badge definitions mirror data/game_data.json order; conditions mirror Game._badge_conditions()
BADGES = [b["id"] for b in GAME["badges"]]
BADGE_XP = int(SRC["new_badge"]["xp"])
CLAIM_XP = int(SRC.get("case_closed", {}).get("xp", CRPG.get("rewards", {}).get("quest_xp", 25)))

# Per-stage world actions: meet NPC +5, pickup page +5, NPC check (white 10 / red 20) + clue 8,
# spot check white 10 + clue 8, thread clue +8. Stage 4 (HistoryMemes) has the only red NPC check.
STAGE_WORLD_XP = [5 + 5 + 10 + 8 + 10 + 8 + 8] * 4 + [5 + 5 + 20 + 8 + 10 + 8 + 8]

# (first-attempt score, retry score or None) per question, 4 questions per stage.
SCENARIOS = {
    "casual": ("休闲首写（仅首写 78-82，不刷 85）", [(78, None), (80, None), (82, None), (80, None)] * 5),
    "steady": ("稳健精修（每门前两题补到 85+）", [(80, 88), (83, 88), (86, None), (88, None)] * 5),
    "thorough": ("全首写 88（一稿过，全掌握）", [(88, None)] * 4 * 5),
}


def simulate(key: str, stage_mastery: bool = False) -> dict:
    _, pattern = SCENARIOS[key]
    xp = 0
    karma = 0
    badges = []
    stages = [{"best": 0, "mastered": False, "claimed": False} for _ in range(5)]
    dominated_questions = 0
    distinct_questions = 0
    trace = []
    milestones = {}

    def eval_badges(question_no: int) -> list:
        nonlocal badges
        stats_submissions = distinct_questions  # one per question is enough for >=1
        cards = min(15, distinct_questions * 2)
        day = (question_no - 1) // 2 + 1
        streak = min(3, day)
        lv_idx = level_for_karma_idx(karma)
        cond = {
            "first_reply": stats_submissions >= 1,
            "historian": stages[0]["mastered"],
            "diplomat": stages[1]["mastered"],  # simulated player has 0 tone warnings
            "judge": stages[2]["mastered"],
            "explainer": stages[3]["mastered"],
            "meme_archivist": stages[4]["mastered"],
            "wordsmith": cards >= 15,
            "streak3": streak >= 3,
            "karma100": karma >= 100,
            "explorer": sum(1 for s in stages if s["mastered"]) >= 5,
            "polymath": sum(1 for s in stages if s["best"] >= 80) >= 3,
            "level5": lv_idx >= 5,
        }
        new = []
        for bid in BADGES:
            if cond.get(bid, False) and bid not in badges:
                badges.append(bid)
                new.append(bid)
        return new

    def add_xp(amount: int, event: str, q_no: int, extra: str = "") -> None:
        nonlocal xp
        xp += amount
        if q_no in (5, 10, 15, 20) and extra == "milestone":
            milestones[q_no] = {"xp": xp, "level": level_for_xp(xp), "karma": karma, "badges": len(badges)}
        trace.append({"q": q_no, "event": event, "xp": amount, "total": xp, "level": level_for_xp(xp), "karma": karma, "badges": len(badges)})

    for qi, (first_score, retry_score) in enumerate(pattern):
        q_no = qi + 1
        stage = qi // 4
        q_in_stage = qi % 4
        if q_in_stage == 0:
            # Enter gate: NPC, page, checks, clues before the gate's first submission.
            add_xp(STAGE_WORLD_XP[stage], f"S{stage} 入场（学者猫/书页/检定/线索）", 0)

        distinct_questions += 1
        was_stage = stages[stage]["mastered"]
        was_question = qi < dominated_questions
        gain = submission_xp(first_score, True, (first_score >= 85) and not (was_stage if stage_mastery else was_question))
        if first_score >= 85 and not (was_stage if stage_mastery else was_question):
            dominated_questions += 1
        stages[stage]["best"] = max(stages[stage]["best"], first_score)
        if first_score >= 85:
            stages[stage]["mastered"] = True
        karma += grader_karma(first_score)
        add_xp(gain, f"Q{q_no} 首写 {first_score}", q_no)
        new_b = eval_badges(q_no)
        if new_b:
            add_xp(len(new_b) * BADGE_XP, "新徽章 " + ",".join(new_b), 0)

        if retry_score is not None:
            was_stage = stages[stage]["mastered"]
            was_question = qi < dominated_questions
            first_mastery = retry_score >= 85 and not (was_stage if stage_mastery else was_question)
            gain2 = submission_xp(retry_score, False, first_mastery)
            if first_mastery:
                dominated_questions += 1
            stages[stage]["best"] = max(stages[stage]["best"], retry_score)
            if retry_score >= 85:
                stages[stage]["mastered"] = True
            karma += grader_karma(retry_score)
            add_xp(gain2, f"Q{q_no} 补写 {retry_score}", q_no)
            new_b = eval_badges(q_no)
            if new_b:
                add_xp(len(new_b) * BADGE_XP, "新徽章 " + ",".join(new_b), 0)

        if q_in_stage == 3 and stages[stage]["mastered"] and not stages[stage]["claimed"]:
            stages[stage]["claimed"] = True
            karma += 15
            add_xp(CLAIM_XP, f"S{stage} 结案领奖", 0)
            new_b = eval_badges(q_no)
            if new_b:
                add_xp(len(new_b) * BADGE_XP, "新徽章 " + ",".join(new_b), 0)

        # milestone snapshot after the question (and its claim) is fully resolved
        if q_no in (5, 10, 15, 20):
            milestones[q_no] = {"xp": xp, "level": level_for_xp(xp), "karma": karma, "badges": len(badges)}
            trace.append({"q": q_no, "event": f"—— Q{q_no} 里程碑 ——", "xp": 0, "total": xp, "level": level_for_xp(xp), "karma": karma, "badges": len(badges)})

    final_level = level_for_xp(xp)
    return {
        "key": key, "name": SCENARIOS[key][0], "xp": xp, "level": final_level,
        "to_next": total_xp_to_level(min(MAX_LEVEL, final_level + 1)) - xp if final_level < MAX_LEVEL else 0,
        "karma": karma, "legacy_level": level_for_karma_idx(karma),
        "badges": list(badges), "badge_count": len(badges), "milestones": milestones,
        "questions_mastered": dominated_questions, "trace": trace,
        "curve": {lvl: total_xp_to_level(lvl) for lvl in range(2, 13)},
    }


def check_pacing(result: dict) -> tuple[bool, list[str]]:
    cfg = XP_RULES.get("pacing", {})
    ok = True
    lines = []
    for cp in cfg.get("checkpoints", []):
        q = int(cp["after_question"])
        snap = result["milestones"].get(q)
        if not snap:
            continue
        passed = int(cp["min_level"]) <= snap["level"] <= int(cp["max_level"])
        ok = ok and passed
        lines.append(f"Q{q} Lv.{snap['level']}（目标 Lv.{cp['min_level']}–{cp['max_level']}）{'✓' if passed else '✗'}")
    sc = cfg.get("scenario_final_levels", {}).get(result["key"])
    if sc:
        passed_final = int(sc[0]) <= int(result["level"]) <= int(sc[1])
        ok = ok and passed_final
        lines.append(f"终局 Lv.{result['level']}（{result['key']} 目标 Lv.{sc[0]}–{sc[1]}）{'✓' if passed_final else '✗'}")
    return ok, lines


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--detail", action="store_true", help="print per-question trace for steady")
    ap.add_argument("--stage-mastery", action="store_true", help="pre-R18 model (+30 mastery once per stage only)")
    ap.add_argument("--json", action="store_true")
    args = ap.parse_args()

    results = {k: simulate(k, args.stage_mastery) for k in SCENARIOS}
    pacing_ok_all = True
    if args.json:
        out = {k: {kk: vv for kk, vv in r.items() if kk != "trace"} for k, r in results.items()}
        print(json.dumps(out, ensure_ascii=False, indent=2))
    else:
        print("== Karma & Quill R18 20 题进度模拟 ==")
        print(f"规则版本 {RULES['meta'].get('revision', RULES['meta']['version'])} · 曲线 {XP_RULES['formula']}（Lv2={total_xp_to_level(2)} Lv3={total_xp_to_level(3)} Lv4={total_xp_to_level(4)} Lv5={total_xp_to_level(5)} Lv6={total_xp_to_level(6)} Lv7={total_xp_to_level(7)} Lv8={total_xp_to_level(8)} Lv9={total_xp_to_level(9)} Lv10={total_xp_to_level(10)} Lv11={total_xp_to_level(11)}）")
        print(f"来源：首写 20+score/5（逐题） · 掌握 +{SRC['first_mastered']['bonus']}{'（每阶段一次）' if args.stage_mastery else '（逐题一次）'} · 补写 +{SRC['retry_submit']['bonus']} · 徽章 +{BADGE_XP} · 结案 +{CLAIM_XP} · 世界动作 280")
        print()
        print("场景 | Q5 | Q10 | Q15 | Q20 | 总XP | 徽章 | 掌握题 | 结案 | 校准")
        print("--- | --- | --- | --- | --- | --- | --- | --- | --- | ---")
        for key in ("casual", "steady", "thorough"):
            r = results[key]
            ms = r["milestones"]
            ok, lines = check_pacing(r)
            pacing_ok_all = pacing_ok_all and ok
            claims = sum(1 for t in r["trace"] if "结案领奖" in t["event"])
            print(f"{r['name']} | Lv.{ms[5]['level']} | Lv.{ms[10]['level']} | Lv.{ms[15]['level']} | Lv.{ms[20]['level']} | {r['xp']} | {r['badge_count']}/12 | {r['questions_mastered']}/20 | {claims}/5 | {'PASS' if ok else 'FAIL'}")
            print(f"    └ {' · '.join(lines)}；Karma {r['karma']}（Lv.{r['legacy_level']}）；距下一级 {r['to_next']} XP")
        print()
        print("节奏校准（rpg_rules.xp_rules.pacing）：", "PASS" if pacing_ok_all else "FAIL")

        if args.detail:
            print("\n-- steady 逐题轨迹 --")
            for t in results["steady"]["trace"]:
                print(f"Q{t['q']:>2} {t['event']:<34} +{t['xp']:>3} → {t['total']:>4} XP  Lv.{t['level']}  Karma {t['karma']:>3}  徽章 {t['badges']:>2}")
    return 0 if (pacing_ok_all or args.stage_mastery) else 1


if __name__ == "__main__":
    sys.exit(main())