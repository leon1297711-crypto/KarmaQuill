class_name RpgSystem
extends RefCounted
## Karma & Quill v4.0 RPG rules engine (R10).
## Pure static helpers over the save Dictionary so the same code powers headless unit tests,
## dialogue / hotspot 2d6 checks (R11), the character sheet + legacy migration (R12),
## studio inner voices (R13), the thought cabinet (R15) and shop / casebook (R16-R17).
## All numbers come from data/rpg_rules.json + data/rpg_content.json; nothing is hard-coded
## beyond safe fallbacks used when a rules file is unavailable.

const STAGE_ORDER := ["askhistorians", "neutralpolitics", "amitheasshole", "explainlikeimfive", "historymemes"]
const ATTRIBUTE_ORDER_DEFAULT := ["intellect", "psyche", "expression", "composure"]
const SKILL_ORDER_DEFAULT := ["evidence", "logic", "rhetoric", "empathy", "oratory", "composure"]
const SLOT_ORDER_DEFAULT := ["nib", "ink", "paper", "lamp"]
const SKILL_ATTR_DEFAULT := {
	"evidence": "intellect", "logic": "intellect",
	"rhetoric": "psyche", "empathy": "psyche",
	"oratory": "expression", "composure": "composure"
}
const LEGACY_LEVELS_DEFAULT := [0, 80, 220, 450, 800, 1300, 2000, 2900, 4000, 5400, 7000]

# ============================================================ small helpers
static func _as_dict(v) -> Dictionary:
	return v if typeof(v) == TYPE_DICTIONARY else {}

static func _as_array(v) -> Array:
	return v if typeof(v) == TYPE_ARRAY else []

static func _to_int(v, def: int = 0) -> int:
	if typeof(v) == TYPE_INT:
		return int(v)
	if typeof(v) == TYPE_FLOAT:
		return int(v)
	if typeof(v) == TYPE_BOOL:
		return 1 if v else 0
	if typeof(v) == TYPE_STRING and str(v).is_valid_int():
		return int(v)
	return def

static func _content_def(list: Array, id: String) -> Dictionary:
	for e in list:
		if typeof(e) == TYPE_DICTIONARY and str(e.get("id", "")) == id:
			return e
	return {}

static func _attr_order(rules: Dictionary) -> Array:
	var arr: Array = _as_array(rules.get("attribute_order", []))
	return arr if arr.size() > 0 else ATTRIBUTE_ORDER_DEFAULT

static func _skill_order(rules: Dictionary) -> Array:
	var arr: Array = _as_array(rules.get("skill_order", []))
	return arr if arr.size() > 0 else SKILL_ORDER_DEFAULT

static func _slot_order(rules: Dictionary) -> Array:
	var st: Dictionary = _as_dict(_as_dict(rules.get("slots", {})).get("stationery", {}))
	var arr: Array = _as_array(st.get("order", []))
	return arr if arr.size() > 0 else SLOT_ORDER_DEFAULT

static func _skill_attr(skill_id: String, rules: Dictionary) -> String:
	var sdef: Dictionary = _as_dict(_as_dict(_as_dict(rules.get("skills", {})).get(skill_id, {})))
	return str(sdef.get("attribute", SKILL_ATTR_DEFAULT.get(skill_id, "intellect")))

static func _skill_name(skill_id: String, rules: Dictionary) -> String:
	var sdef: Dictionary = _as_dict(_as_dict(_as_dict(rules.get("skills", {})).get(skill_id, {})))
	return str(sdef.get("name", skill_id))

# ============================================================ defaults / repair
static func default_rpg(rules: Dictionary = {}) -> Dictionary:
	var attrs: Dictionary = {}
	var ar: Dictionary = _as_dict(rules.get("attribute_rules", {}))
	for a in _attr_order(rules):
		var ad: Dictionary = _as_dict(_as_dict(rules.get("attributes", {})).get(a, {}))
		attrs[a] = _to_int(ad.get("base", ar.get("base", 1)), 1)
	var skills: Dictionary = {}
	var sr: Dictionary = _as_dict(rules.get("skill_rules", {}))
	for s in _skill_order(rules):
		skills[s] = _to_int(sr.get("base", 2), 2)
	var rep: Dictionary = {}
	for stage in STAGE_ORDER:
		rep[stage] = 0
	var equipped: Dictionary = {}
	for slot in _slot_order(rules):
		equipped[slot] = ""
	return {
		"xp": 0, "level": 1, "skill_points": 0, "attr_points": 0,
		"skill_points_spent": 0, "attr_points_spent": 0,
		"attributes": attrs, "skills": skills,
		"clues": {}, "checks": {},
		"thoughts_equipped": [], "thoughts_unlocked": [],
		"stationery_owned": [], "stationery_equipped": equipped,
		"reputation": rep, "rewards_claimed_level": 1,
		"milestones": [], "reset_count": 0, "migrated_from": ""
	}

## Fill every missing field of save.rpg (backward compatible, never deletes unknown keys).
## Also guarantees save_version >= rules.save_rules.save_version and an int inspiration field.
static func ensure_rpg(save: Dictionary, rules: Dictionary = {}, content: Dictionary = {}) -> Dictionary:
	var defs: Dictionary = default_rpg(rules)
	var rpg: Dictionary
	if typeof(save.get("rpg", null)) == TYPE_DICTIONARY:
		rpg = save["rpg"]
	else:
		rpg = defs.duplicate(true)
		save["rpg"] = rpg
	for k in ["xp", "level", "skill_points", "attr_points", "skill_points_spent", "attr_points_spent", "rewards_claimed_level", "reset_count"]:
		rpg[k] = _to_int(rpg.get(k, defs[k]), int(defs[k]))
	if int(rpg["level"]) < 1:
		rpg["level"] = 1
	if int(rpg["rewards_claimed_level"]) < 1:
		rpg["rewards_claimed_level"] = 1
	for k in ["clues", "checks"]:
		if typeof(rpg.get(k, null)) != TYPE_DICTIONARY:
			rpg[k] = {}
	for k in ["thoughts_equipped", "thoughts_unlocked", "stationery_owned", "milestones"]:
		if typeof(rpg.get(k, null)) != TYPE_ARRAY:
			rpg[k] = []
	rpg["migrated_from"] = str(rpg.get("migrated_from", "")) if rpg.get("migrated_from", null) != null else ""
	for sub in ["attributes", "skills", "reputation", "stationery_equipped"]:
		if typeof(rpg.get(sub, null)) != TYPE_DICTIONARY:
			rpg[sub] = {}
		for key in defs[sub].keys():
			if not rpg[sub].has(key):
				rpg[sub][key] = defs[sub][key]
	for a in rpg["attributes"].keys():
		rpg["attributes"][a] = _to_int(rpg["attributes"][a], 1)
	for s in rpg["skills"].keys():
		rpg["skills"][s] = _to_int(rpg["skills"][s], 2)
	var rep_rules: Dictionary = _as_dict(rules.get("reputation", {}))
	var rep_min: int = _to_int(rep_rules.get("min", 0), 0)
	var rep_max: int = _to_int(rep_rules.get("max", 100), 100)
	for st in rpg["reputation"].keys():
		rpg["reputation"][st] = clampi(_to_int(rpg["reputation"][st], 0), rep_min, rep_max)
	for slot in rpg["stationery_equipped"].keys():
		var v = rpg["stationery_equipped"][slot]
		rpg["stationery_equipped"][slot] = str(v) if v != null else ""
	save["inspiration"] = _to_int(save.get("inspiration", 0), 0)
	save["coins"] = _to_int(save.get("coins", 0), 0)
	save["karma"] = _to_int(save.get("karma", 0), 0)
	var sv: int = _to_int(_as_dict(rules.get("save_rules", {})).get("save_version", 4), 4)
	if _to_int(save.get("save_version", 0), 0) < sv:
		save["save_version"] = sv
	return save

# ============================================================ XP / levels / rewards
static func _xp_base(rules: Dictionary) -> int:
	return _to_int(_as_dict(rules.get("xp_rules", {})).get("base", 80), 80)

static func _xp_step(rules: Dictionary) -> int:
	return _to_int(_as_dict(rules.get("xp_rules", {})).get("step", 40), 40)

static func _max_level(rules: Dictionary) -> int:
	return maxi(2, _to_int(_as_dict(rules.get("xp_rules", {})).get("max_level", 20), 20))

## XP needed to go from `level` to `level + 1`: 80 + (level - 1) * 40.
static func xp_to_next(level: int, rules: Dictionary = {}) -> int:
	var lv: int = maxi(1, int(level))
	return _xp_base(rules) + (lv - 1) * _xp_step(rules)

## Total XP needed to reach `level` from a fresh level-1 character.
static func total_xp_to_level(level: int, rules: Dictionary = {}) -> int:
	var lv: int = maxi(1, int(level))
	var total: int = 0
	for l in range(1, lv):
		total += xp_to_next(l, rules)
	return total

static func level_for_xp(xp: int, rules: Dictionary = {}) -> int:
	var max_l: int = _max_level(rules)
	var lvl: int = 1
	var rem: int = maxi(0, int(xp))
	while lvl < max_l and rem >= xp_to_next(lvl, rules):
		rem -= xp_to_next(lvl, rules)
		lvl += 1
	return lvl

static func xp_progress(save: Dictionary, rules: Dictionary = {}) -> Dictionary:
	ensure_rpg(save, rules)
	var rpg: Dictionary = save["rpg"]
	var xp: int = int(rpg["xp"])
	var max_l: int = _max_level(rules)
	var lvl: int = clampi(level_for_xp(xp, rules), 1, max_l)
	var floor_xp: int = total_xp_to_level(lvl, rules)
	var next_xp: int = total_xp_to_level(lvl + 1, rules) if lvl < max_l else floor_xp
	var need: int = maxi(0, next_xp - floor_xp)
	var into: int = clampi(xp - floor_xp, 0, need) if lvl < max_l else 0
	var frac: float = 1.0 if lvl >= max_l else float(into) / float(maxi(1, need))
	return {
		"level": lvl, "xp": xp, "level_floor_xp": floor_xp, "next_level_xp": next_xp,
		"into_level": into, "need": need, "frac": clampf(frac, 0.0, 1.0),
		"to_next": maxi(0, need - into), "max_level": max_l
	}

static func _level_reward_entry(level: int, rules: Dictionary = {}) -> Dictionary:
	var lr: Dictionary = _as_dict(rules.get("level_rewards", {}))
	var levels: Dictionary = _as_dict(lr.get("levels", {}))
	if levels.has(str(level)):
		return _as_dict(levels[str(level)])
	var e: Dictionary = _as_dict(lr.get("per_level", {"skill_points": 1, "coins": 5, "inspiration": 1})).duplicate(true)
	var every: int = _to_int(lr.get("attr_point_every", _as_dict(rules.get("attribute_rules", {})).get("attr_point_every", 4)), 4)
	if every > 0 and level % every == 0:
		e["attr_points"] = _to_int(e.get("attr_points", 0), 0) + 1
	return e

## Apply each level reward from rewards_claimed_level+1 .. up_to_level exactly once.
static func claim_level_rewards(save: Dictionary, up_to_level: int, rules: Dictionary = {}) -> Array:
	ensure_rpg(save, rules)
	var rpg: Dictionary = save["rpg"]
	var claimed: int = _to_int(rpg.get("rewards_claimed_level", 1), 1)
	var target: int = mini(maxi(1, int(up_to_level)), _max_level(rules))
	var out: Array = []
	if target <= claimed:
		return out
	for lv in range(claimed + 1, target + 1):
		var e: Dictionary = _level_reward_entry(lv, rules)
		var sp: int = _to_int(e.get("skill_points", 0), 0)
		var coins: int = _to_int(e.get("coins", 0), 0)
		var insp: int = _to_int(e.get("inspiration", 0), 0)
		var ap: int = _to_int(e.get("attr_points", 0), 0)
		rpg["skill_points"] = _to_int(rpg.get("skill_points", 0), 0) + sp
		save["coins"] = _to_int(save.get("coins", 0), 0) + coins
		save["inspiration"] = _to_int(save.get("inspiration", 0), 0) + insp
		rpg["attr_points"] = _to_int(rpg.get("attr_points", 0), 0) + ap
		var ms: Array = []
		if e.has("thought_slots"):
			ms.append("%d thought slot(s)" % _to_int(e["thought_slots"], 1))
		if e.has("stationery_slots"):
			ms.append("All four stationery slots open")
		if bool(e.get("quality_hint", false)):
			ms.append("Hint that Epic graphics is available")
		if not ms.is_empty():
			if typeof(rpg.get("milestones", null)) != TYPE_ARRAY:
				rpg["milestones"] = []
			for m in ms:
				var tag: String = "Lv%d · %s" % [lv, str(m)]
				if not rpg["milestones"].has(tag):
					rpg["milestones"].append(tag)
		out.append({
			"level": lv, "skill_points": sp, "coins": coins, "inspiration": insp,
			"attr_points": ap, "milestones": ms, "note": str(e.get("note", ""))
		})
	rpg["rewards_claimed_level"] = target
	return out

## Add raw XP, apply every crossed level reward, refresh thought unlocks. Returns a report dict.
static func add_xp(save: Dictionary, amount: int, rules: Dictionary = {}, content: Dictionary = {}) -> Dictionary:
	ensure_rpg(save, rules, content)
	var rpg: Dictionary = save["rpg"]
	var gained: int = maxi(0, int(amount))
	var old_level: int = maxi(1, _to_int(rpg.get("level", 1), 1))
	rpg["xp"] = maxi(0, _to_int(rpg.get("xp", 0), 0) + gained)
	var target: int = maxi(old_level, level_for_xp(int(rpg["xp"]), rules))
	var levels_gained: int = maxi(0, target - old_level)
	if target > old_level:
		rpg["level"] = target
	var rewards: Array = []
	if _to_int(rpg.get("rewards_claimed_level", 1), 1) < target:
		rewards = claim_level_rewards(save, target, rules)
	var newly: Array = []
	if not content.is_empty():
		newly = refresh_thought_unlocks(save, rules, content)
	return {
		"gained": gained, "xp": int(rpg["xp"]), "old_level": old_level,
		"new_level": int(rpg["level"]), "levels_gained": levels_gained,
		"leveled": levels_gained > 0, "rewards": rewards, "thoughts_unlocked": newly
	}

## Apply XP percentage bonuses (thoughts / stationery) then add XP.
static func award_xp(save: Dictionary, base_xp: int, stage_id: String = "", rules: Dictionary = {}, content: Dictionary = {}) -> Dictionary:
	var base: int = maxi(0, int(base_xp))
	var pct: int = bonus_xp_pct(save, stage_id, rules, content)
	var total: int = int(floor(float(base) * (1.0 + float(pct) / 100.0)))
	var res: Dictionary = add_xp(save, total, rules, content)
	res["base"] = base
	res["bonus_pct"] = pct
	return res

## XP for a studio submission (design 3.7): first 20 + floor(score/5), first 85+ +30, retry +5.
static func xp_for_submission(score: int, first_time: bool, first_mastery: bool, rules: Dictionary = {}) -> int:
	var src: Dictionary = _as_dict(_as_dict(rules.get("xp_rules", {})).get("sources", {}))
	var total: int = 0
	var sc: int = maxi(0, int(score))
	if first_time:
		var fs: Dictionary = _as_dict(src.get("first_submit", {}))
		var div: int = maxi(1, _to_int(fs.get("score_divisor", 5), 5))
		total += _to_int(fs.get("base", 20), 20) + int(floor(float(sc) / float(div)))
	else:
		total += _to_int(_as_dict(src.get("retry_submit", {})).get("bonus", 5), 5)
	if first_mastery:
		var fm: Dictionary = _as_dict(src.get("first_mastered", {}))
		if sc >= _to_int(fm.get("threshold", 85), 85):
			total += _to_int(fm.get("bonus", 30), 30)
	return total

static func award_submission_xp(save: Dictionary, score: int, first_time: bool, first_mastery: bool, stage_id: String = "", rules: Dictionary = {}, content: Dictionary = {}) -> Dictionary:
	var base: int = xp_for_submission(score, first_time, first_mastery, rules)
	return award_xp(save, base, stage_id, rules, content)

# ============================================================ attributes / skills
static func attribute_modifier(attr_value: int, rules: Dictionary = {}) -> int:
	var ar: Dictionary = _as_dict(rules.get("attribute_rules", {}))
	var base_v: int = _to_int(ar.get("modifier_base", ar.get("base", 1)), 1)
	var per: int = _to_int(ar.get("modifier_per_point", 1), 1)
	return (int(attr_value) - base_v) * per

static func skill_cap(rpg: Dictionary, skill_id: String, rules: Dictionary = {}) -> int:
	var sr: Dictionary = _as_dict(rules.get("skill_rules", {}))
	var ar: Dictionary = _as_dict(rules.get("attribute_rules", {}))
	var cap: int = _to_int(sr.get("cap", 6), 6)
	var attr_id: String = _skill_attr(skill_id, rules)
	var val: int = _to_int(_as_dict(rpg.get("attributes", {})).get(attr_id, ar.get("base", 1)), 1)
	if val > _to_int(ar.get("base", 1), 1):
		cap = maxi(cap, _to_int(ar.get("unlock_skill_cap", sr.get("attribute_unlocked_cap", 7)), 7))
	return cap

static func spend_skill_point(save: Dictionary, skill_id: String, rules: Dictionary = {}) -> Dictionary:
	ensure_rpg(save, rules)
	var rpg: Dictionary = save["rpg"]
	var skills: Dictionary = rpg["skills"]
	if not skills.has(skill_id):
		return {"ok": false, "reason": "unknown_skill", "skill": skill_id}
	var cost: int = _to_int(_as_dict(rules.get("skill_rules", {})).get("point_cost", 1), 1)
	var points: int = _to_int(rpg.get("skill_points", 0), 0)
	if points < cost:
		return {"ok": false, "reason": "no_points", "skill": skill_id, "points": points}
	var cur: int = _to_int(skills[skill_id], 2)
	var cap: int = skill_cap(rpg, skill_id, rules)
	if cur >= cap:
		return {"ok": false, "reason": "cap", "skill": skill_id, "value": cur, "cap": cap}
	skills[skill_id] = cur + 1
	rpg["skill_points"] = points - cost
	rpg["skill_points_spent"] = _to_int(rpg.get("skill_points_spent", 0), 0) + cost
	return {"ok": true, "skill": skill_id, "value": int(skills[skill_id]), "cap": cap, "points_left": int(rpg["skill_points"]), "spent": int(rpg["skill_points_spent"])}

static func spend_attr_point(save: Dictionary, attr_id: String, rules: Dictionary = {}) -> Dictionary:
	ensure_rpg(save, rules)
	var rpg: Dictionary = save["rpg"]
	var attrs: Dictionary = rpg["attributes"]
	if not attrs.has(attr_id):
		return {"ok": false, "reason": "unknown_attribute", "attribute": attr_id}
	var points: int = _to_int(rpg.get("attr_points", 0), 0)
	if points < 1:
		return {"ok": false, "reason": "no_points", "attribute": attr_id, "attr_points": points}
	var max_v: int = _to_int(_as_dict(rules.get("attribute_rules", {})).get("max", 3), 3)
	var cur: int = _to_int(attrs[attr_id], 1)
	if cur >= max_v:
		return {"ok": false, "reason": "cap", "attribute": attr_id, "value": cur, "cap": max_v}
	attrs[attr_id] = cur + 1
	rpg["attr_points"] = points - 1
	rpg["attr_points_spent"] = _to_int(rpg.get("attr_points_spent", 0), 0) + 1
	return {"ok": true, "attribute": attr_id, "value": int(attrs[attr_id]), "attr_points_left": int(rpg["attr_points"]), "spent": int(rpg["attr_points_spent"])}

## Spend coins (default 20) to reset all skills to base and refund every spent skill point.
static func reset_skills(save: Dictionary, rules: Dictionary = {}) -> Dictionary:
	ensure_rpg(save, rules)
	var rpg: Dictionary = save["rpg"]
	var cost: int = _to_int(_as_dict(rules.get("skill_rules", {})).get("reset_coins", 20), 20)
	var coins: int = _to_int(save.get("coins", 0), 0)
	if coins < cost:
		return {"ok": false, "reason": "coins", "cost": cost, "coins": coins}
	save["coins"] = coins - cost
	var refund: int = _to_int(rpg.get("skill_points_spent", 0), 0)
	var base: int = _to_int(_as_dict(rules.get("skill_rules", {})).get("base", 2), 2)
	for s in rpg["skills"].keys():
		rpg["skills"][s] = base
	rpg["skill_points"] = _to_int(rpg.get("skill_points", 0), 0) + refund
	rpg["skill_points_spent"] = 0
	rpg["reset_count"] = _to_int(rpg.get("reset_count", 0), 0) + 1
	return {"ok": true, "cost": cost, "refunded": refund, "skill_points": int(rpg["skill_points"]), "coins": int(save["coins"])}

# ============================================================ effects / modifiers
static func _merge_numeric_dict(dst: Dictionary, src: Dictionary) -> void:
	for k in src.keys():
		var v = src[k]
		if typeof(v) == TYPE_DICTIONARY:
			if typeof(dst.get(k, null)) != TYPE_DICTIONARY:
				dst[k] = {}
			_merge_numeric_dict(dst[k], v)
		elif typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT:
			dst[k] = _to_int(dst.get(k, 0), 0) + int(v)
		elif typeof(v) == TYPE_BOOL:
			dst[k] = bool(dst.get(k, false)) or bool(v)
		else:
			dst[k] = v

static func _merge_effects(acc: Dictionary, eff: Dictionary) -> void:
	for k in eff.keys():
		var v = eff[k]
		if typeof(v) == TYPE_DICTIONARY:
			if typeof(acc.get(k, null)) != TYPE_DICTIONARY:
				acc[k] = {}
			_merge_numeric_dict(acc[k], v)
		elif typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT:
			acc[k] = _to_int(acc.get(k, 0), 0) + int(v)
		elif typeof(v) == TYPE_BOOL:
			acc[k] = bool(acc.get(k, false)) or bool(v)
		else:
			acc[k] = v

## Merge all numeric/flag effects from equipped thoughts + equipped stationery.
static func collect_effects(save: Dictionary, rules: Dictionary = {}, content: Dictionary = {}) -> Dictionary:
	var rpg: Dictionary = _as_dict(save.get("rpg", {}))
	var acc: Dictionary = {"sources": []}
	var thoughts_list: Array = _as_array(content.get("thoughts", []))
	for tid in _as_array(rpg.get("thoughts_equipped", [])):
		var td: Dictionary = _content_def(thoughts_list, str(tid))
		if td.is_empty():
			continue
		_merge_effects(acc, _as_dict(td.get("effects", {})))
		acc["sources"].append({"type": "thought", "id": str(tid), "name": str(td.get("name", tid))})
	var items_list: Array = _as_array(content.get("shop_items", []))
	var eq: Dictionary = _as_dict(rpg.get("stationery_equipped", {}))
	for slot in eq.keys():
		var iid: String = str(eq[slot])
		if iid == "":
			continue
		var item: Dictionary = _content_def(items_list, iid)
		if item.is_empty():
			continue
		_merge_effects(acc, _as_dict(item.get("effects", {})))
		acc["sources"].append({"type": "item", "id": iid, "slot": str(slot), "name": str(item.get("name", iid))})
	return acc

static func effect_int(save: Dictionary, key: String, rules: Dictionary = {}, content: Dictionary = {}) -> int:
	var eff: Dictionary = collect_effects(save, rules, content)
	return _to_int(eff.get(key, 0), 0)

static func bonus_xp_pct(save: Dictionary, stage_id: String = "", rules: Dictionary = {}, content: Dictionary = {}) -> int:
	var eff: Dictionary = collect_effects(save, rules, content)
	var pct: int = _to_int(eff.get("xp_bonus_pct", 0), 0)
	var stage_map: Dictionary = _as_dict(eff.get("stage_xp_bonus_pct", {}))
	if stage_id != "" and stage_map.has(stage_id):
		pct += _to_int(stage_map[stage_id], 0)
	return pct

static func bonus_coin_pct(save: Dictionary, rules: Dictionary = {}, content: Dictionary = {}) -> int:
	return effect_int(save, "coin_bonus_pct", rules, content)

static func coin_reward_with_bonus(save: Dictionary, base: int, rules: Dictionary = {}, content: Dictionary = {}) -> int:
	var pct: int = bonus_coin_pct(save, rules, content)
	return int(floor(float(maxi(0, int(base))) * (1.0 + float(pct) / 100.0)))

static func hotspot_radius_pct(save: Dictionary, rules: Dictionary = {}, content: Dictionary = {}) -> int:
	return effect_int(save, "hotspot_radius_pct", rules, content)

static func white_fail_inspiration_bonus(save: Dictionary, rules: Dictionary = {}, content: Dictionary = {}) -> int:
	return effect_int(save, "white_fail_inspiration", rules, content)

static func _skill_bonus_from_effects(eff: Dictionary, skill_id: String, stage_id: String, tags: Array) -> int:
	var v: int = _to_int(_as_dict(eff.get("skill_mods", {})).get(skill_id, 0), 0)
	var by_stage: Dictionary = _as_dict(eff.get("skill_mods_by_stage", {}))
	if stage_id != "" and by_stage.has(stage_id):
		v += _to_int(_as_dict(by_stage[stage_id]).get(skill_id, 0), 0)
	var by_tag: Dictionary = _as_dict(eff.get("skill_mods_by_tag", {}))
	for t in tags:
		if by_tag.has(str(t)):
			v += _to_int(_as_dict(by_tag[str(t)]).get(skill_id, 0), 0)
	return v

## Full modifier breakdown for a skill check: skill base + attribute mod + thoughts + stationery.
static func collect_modifiers(save: Dictionary, skill_id: String, rules: Dictionary = {}, content: Dictionary = {}, ctx: Dictionary = {}) -> Dictionary:
	ensure_rpg(save, rules, content)
	var rpg: Dictionary = save["rpg"]
	var skill_val: int = _to_int(_as_dict(rpg.get("skills", {})).get(skill_id, 2), 2)
	var attr_id: String = _skill_attr(skill_id, rules)
	var attr_val: int = _to_int(_as_dict(rpg.get("attributes", {})).get(attr_id, 1), 1)
	var attr_mod: int = attribute_modifier(attr_val, rules)
	var breakdown: Array = []
	breakdown.append({"source": "skill", "id": skill_id, "label": "%s %d" % [_skill_name(skill_id, rules), skill_val], "value": skill_val})
	if attr_mod != 0:
		breakdown.append({"source": "attribute", "id": attr_id, "label": str(attr_val), "value": attr_mod})
	var bonus: int = 0
	var stage_id: String = str(ctx.get("stage", ""))
	var tags: Array = _as_array(ctx.get("tags", []))
	var thoughts_list: Array = _as_array(content.get("thoughts", []))
	for tid in _as_array(rpg.get("thoughts_equipped", [])):
		var td: Dictionary = _content_def(thoughts_list, str(tid))
		if td.is_empty():
			continue
		var tv: int = _skill_bonus_from_effects(_as_dict(td.get("effects", {})), skill_id, stage_id, tags)
		if tv != 0:
			bonus += tv
			breakdown.append({"source": "thought", "id": str(tid), "label": str(td.get("name", tid)), "value": tv})
	var items_list: Array = _as_array(content.get("shop_items", []))
	var eq: Dictionary = _as_dict(rpg.get("stationery_equipped", {}))
	for slot in eq.keys():
		var iid: String = str(eq[slot])
		if iid == "":
			continue
		var item: Dictionary = _content_def(items_list, iid)
		if item.is_empty():
			continue
		var iv: int = _skill_bonus_from_effects(_as_dict(item.get("effects", {})), skill_id, stage_id, tags)
		if iv != 0:
			bonus += iv
			breakdown.append({"source": "item", "id": iid, "slot": str(slot), "label": str(item.get("name", iid)), "value": iv})
	return {
		"skill": skill_id, "skill_value": skill_val,
		"attribute": attr_id, "attribute_value": attr_val, "attribute_mod": attr_mod,
		"bonus": bonus, "total": skill_val + attr_mod + bonus,
		"breakdown": breakdown, "stage": stage_id
	}

# ============================================================ 2d6 checks
static func _difficulty_value(check: Dictionary, rules: Dictionary = {}) -> Dictionary:
	var d = check.get("difficulty", "medium")
	var diffs: Dictionary = _as_dict(rules.get("difficulties", {"easy": 6, "medium": 8, "hard": 10, "very_hard": 12, "impossible": 14}))
	if typeof(d) == TYPE_INT or typeof(d) == TYPE_FLOAT:
		return {"key": "custom", "value": int(d)}
	var key: String = str(d)
	return {"key": key, "value": _to_int(diffs.get(key, 8), 8)}

static func _check_type(check: Dictionary) -> String:
	var t: String = str(check.get("type", "white"))
	return "red" if t == "red" else "white"

static func _record_key(check: Dictionary, ctx: Dictionary = {}) -> String:
	var base: String = str(ctx.get("record_key", check.get("id", "check")))
	var case_key: String = str(ctx.get("case_key", ""))
	return (case_key + ":" + base) if case_key != "" else base

static func _check_record(save: Dictionary, key: String) -> Dictionary:
	return _as_dict(_as_dict(_as_dict(save.get("rpg", {})).get("checks", {})).get(key, {}))

## "" when allowed; otherwise resolved / once_only / locked / no_retry.
static func check_block_reason(save: Dictionary, check: Dictionary, ctx: Dictionary = {}) -> String:
	var rec: Dictionary = _check_record(save, _record_key(check, ctx))
	if rec.is_empty():
		return ""
	if bool(rec.get("success", false)):
		return "resolved"
	var ctype: String = str(rec.get("type", _check_type(check)))
	if ctype == "red" or bool(ctx.get("once", false)):
		return "once_only"
	if not bool(rec.get("failed", false)):
		return "resolved"
	if bool(rec.get("locked", false)):
		return "locked"
	if ctx.has("allow_retry") and not bool(ctx.get("allow_retry", true)):
		return "no_retry"
	return ""

static func can_attempt_check(save: Dictionary, check: Dictionary, ctx: Dictionary = {}) -> bool:
	return check_block_reason(save, check, ctx) == ""

## Pure preview / deterministic evaluation; mutates nothing.
static func compute_check_result(save: Dictionary, check: Dictionary, rules: Dictionary = {}, content: Dictionary = {}, dice: Array = [], ctx: Dictionary = {}) -> Dictionary:
	ensure_rpg(save, rules, content)
	var d1: int = clampi(_to_int(dice[0], 0), 1, 6) if dice.size() > 0 else randi_range(1, 6)
	var d2: int = clampi(_to_int(dice[1], 0), 1, 6) if dice.size() > 1 else randi_range(1, 6)
	var skill_id: String = str(check.get("skill", "evidence"))
	var mods: Dictionary = collect_modifiers(save, skill_id, rules, content, ctx)
	var diff: Dictionary = _difficulty_value(check, rules)
	var ctype: String = _check_type(check)
	var dice_sum: int = d1 + d2
	var total: int = dice_sum + _to_int(mods.get("total", 0), 0)
	var crit_success: bool = d1 == 6 and d2 == 6
	var crit_fail: bool = d1 == 1 and d2 == 1
	var success: bool = crit_success or (not crit_fail and total >= _to_int(diff.get("value", 8), 8))
	var cr: Dictionary = _as_dict(rules.get("check_rules", {}))
	var type_rules: Dictionary = _as_dict(cr.get(ctype, {}))
	var default_xp: int = 20 if ctype == "red" else 10
	var success_xp: int = _to_int(type_rules.get("xp", default_xp), default_xp)
	return {
		"ok": true, "blocked": false, "skill": skill_id, "type": ctype,
		"dice": [d1, d2], "dice_sum": dice_sum, "modifiers": mods,
		"mod_total": _to_int(mods.get("total", 0), 0), "total": total,
		"difficulty_key": diff["key"], "difficulty": _to_int(diff.get("value", 8), 8),
		"margin": total - _to_int(diff.get("value", 8), 8),
		"success": success, "crit_success": crit_success, "crit_fail": crit_fail,
		"success_xp": success_xp if success else 0,
		"crit_success_inspiration": _to_int(cr.get("crit_success_inspiration", 1), 1) if crit_success else 0,
		"crit_fail_inspiration": _to_int(cr.get("crit_fail_inspiration", 1), 1) if crit_fail else 0,
		"record_key": _record_key(check, ctx)
	}

static func _add_inspiration(save: Dictionary, n: int) -> int:
	if n <= 0:
		return 0
	save["inspiration"] = _to_int(save.get("inspiration", 0), 0) + n
	return n

## Roll (or accept injected dice), record in rpg.checks, grant XP / inspiration / reputation.
static func resolve_check(save: Dictionary, check: Dictionary, rules: Dictionary = {}, content: Dictionary = {}, dice: Array = [], ctx: Dictionary = {}) -> Dictionary:
	ensure_rpg(save, rules, content)
	var block: String = check_block_reason(save, check, ctx)
	if block != "":
		return {
			"ok": false, "blocked": true, "reason": block, "success": false,
			"crit_success": false, "crit_fail": false, "xp_gained": 0, "inspiration_gained": 0,
			"record_key": _record_key(check, ctx)
		}
	var res: Dictionary = compute_check_result(save, check, rules, content, dice, ctx)
	var rpg: Dictionary = save["rpg"]
	var key: String = str(res["record_key"])
	var checks: Dictionary = rpg["checks"]
	var prev: Dictionary = _as_dict(checks.get(key, {}))
	var attempts: int = _to_int(prev.get("attempts", 0), 0) + 1
	var rec: Dictionary = {
		"attempts": attempts,
		"success": bool(res["success"]), "failed": not bool(res["success"]),
		"last_total": int(res["total"]), "last_dice": res["dice"],
		"best_total": maxi(_to_int(prev.get("best_total", -99), -99), int(res["total"])),
		"crit_success": bool(res["crit_success"]), "crit_fail": bool(res["crit_fail"]),
		"type": res["type"], "skill": res["skill"], "difficulty": int(res["difficulty"]),
		"locked": bool(res["success"]) or str(res["type"]) == "red"
	}
	checks[key] = rec
	var xp_gained: int = 0
	var insp_gained: int = 0
	var levelup: Dictionary = {}
	var stage_id: String = str(check.get("stage", ctx.get("stage", "")))
	if bool(res["success"]):
		xp_gained = int(res.get("success_xp", 0))
		if xp_gained > 0:
			var add: Dictionary = award_xp(save, xp_gained, stage_id, rules, content)
			levelup = add
			xp_gained = _to_int(add.get("gained", xp_gained), xp_gained)
	if bool(res["crit_success"]):
		insp_gained += _add_inspiration(save, int(res.get("crit_success_inspiration", 0)))
		if stage_id != "":
			var rr: Dictionary = _as_dict(_as_dict(rules.get("reputation", {})).get("rewards", {}))
			add_reputation(save, stage_id, _to_int(rr.get("crit_success", 3), 3), rules)
	if bool(res["crit_fail"]):
		insp_gained += _add_inspiration(save, int(res.get("crit_fail_inspiration", 0)))
	if not bool(res["success"]) and str(res["type"]) == "white":
		var wfi: int = white_fail_inspiration_bonus(save, rules, content)
		if wfi > 0:
			insp_gained += _add_inspiration(save, wfi)
	if not content.is_empty():
		refresh_thought_unlocks(save, rules, content)
	res["ok"] = true
	res["blocked"] = false
	res["record"] = rec
	res["record_key"] = key
	res["xp_gained"] = xp_gained
	res["inspiration_gained"] = insp_gained
	res["levelup"] = levelup
	res["attempts"] = attempts
	return res

# ============================================================ reputation
static func get_reputation(save: Dictionary, stage_id: String) -> int:
	var rep: Dictionary = _as_dict(_as_dict(_as_dict(save.get("rpg", {})).get("reputation", {})))
	return _to_int(rep.get(stage_id, 0), 0)

static func add_reputation(save: Dictionary, stage_id: String, amount: int, rules: Dictionary = {}) -> int:
	ensure_rpg(save, rules)
	var rep: Dictionary = save["rpg"]["reputation"]
	var rr: Dictionary = _as_dict(rules.get("reputation", {}))
	var lo: int = _to_int(rr.get("min", 0), 0)
	var hi: int = _to_int(rr.get("max", 100), 100)
	var cur: int = _to_int(rep.get(stage_id, 0), 0)
	var nv: int = clampi(cur + int(amount), lo, hi)
	rep[stage_id] = nv
	return nv

static func reputation_tier(value: int, content: Dictionary = {}) -> Dictionary:
	var tiers: Array = _as_array(content.get("reputation_tiers", []))
	var best: Dictionary = {"min": 0, "label": "Curious Stranger"}
	var found: bool = false
	for t in tiers:
		if typeof(t) != TYPE_DICTIONARY:
			continue
		var m: int = _to_int(t.get("min", 0), 0)
		if int(value) >= m and (not found or m >= _to_int(best.get("min", 0), 0)):
			best = t
			found = true
	return best

# ============================================================ clues
static func clue_def(clue_id: String, content: Dictionary = {}) -> Dictionary:
	return _content_def(_as_array(content.get("clues", [])), clue_id)

static func clues_for_stage(stage_id: String, content: Dictionary = {}) -> Array:
	var out: Array = []
	for c in _as_array(content.get("clues", [])):
		if typeof(c) == TYPE_DICTIONARY and str(c.get("stage", "")) == stage_id:
			out.append(c)
	return out

static func has_clue(save: Dictionary, clue_id: String) -> bool:
	var clues: Dictionary = _as_dict(_as_dict(_as_dict(save.get("rpg", {})).get("clues", {})))
	var v = clues.get(clue_id, false)
	if typeof(v) == TYPE_DICTIONARY:
		return bool(v.get("found", true))
	return bool(v)

static func clue_count(save: Dictionary, stage_id: String = "", content: Dictionary = {}) -> int:
	var n: int = 0
	if stage_id == "":
		var clues: Dictionary = _as_dict(_as_dict(save.get("rpg", {})).get("clues", {}))
		for k in clues.keys():
			if has_clue(save, str(k)):
				n += 1
		return n
	for c in _as_array(content.get("clues", [])):
		if typeof(c) == TYPE_DICTIONARY and str(c.get("stage", "")) == stage_id and has_clue(save, str(c.get("id", ""))):
			n += 1
	return n

## Discover a clue once: stores it in rpg.clues, grants clue XP (with bonuses), refreshes thoughts.
static func discover_clue(save: Dictionary, clue_id: String, rules: Dictionary = {}, content: Dictionary = {}) -> Dictionary:
	ensure_rpg(save, rules, content)
	var def: Dictionary = clue_def(clue_id, content)
	if def.is_empty():
		return {"ok": false, "reason": "not_found", "new": false, "clue_id": clue_id, "xp_gained": 0}
	if has_clue(save, clue_id):
		return {"ok": true, "new": false, "clue": def, "clue_id": clue_id, "xp_gained": 0, "levelup": {}, "thoughts_unlocked": []}
	save["rpg"]["clues"][clue_id] = true
	var src: Dictionary = _as_dict(_as_dict(rules.get("xp_rules", {})).get("sources", {}))
	var base: int = _to_int(_as_dict(src.get("clue_discover", {})).get("xp", 8), 8)
	var eff: Dictionary = collect_effects(save, rules, content)
	var pct: int = _to_int(eff.get("xp_bonus_pct", 0), 0) + _to_int(eff.get("clue_xp_bonus_pct", 0), 0)
	# R15: a stage-specific XP thought (meme_echo → HistoryMemes +20%) also applies to that gate's clues.
	var clue_stage: String = str(def.get("stage", ""))
	var stage_xp_map: Dictionary = _as_dict(eff.get("stage_xp_bonus_pct", {}))
	if clue_stage != "" and stage_xp_map.has(clue_stage):
		pct += _to_int(stage_xp_map[clue_stage], 0)
	var total_xp: int = int(floor(float(base) * (1.0 + float(pct) / 100.0)))
	var add: Dictionary = add_xp(save, total_xp, rules, content)
	return {
		"ok": true, "new": true, "clue": def, "clue_id": clue_id,
		"xp_base": base, "bonus_pct": pct, "xp_gained": _to_int(add.get("gained", total_xp), total_xp),
		"levelup": add, "thoughts_unlocked": _as_array(add.get("thoughts_unlocked", []))
	}

static func stage_clue_summary(save: Dictionary, stage_id: String, content: Dictionary = {}) -> Dictionary:
	var defs: Array = clues_for_stage(stage_id, content)
	var total: int = defs.size()
	var found: int = 0
	var ids: Array = []
	var by_kind: Dictionary = {"npc": 0, "spot": 0, "thread": 0}
	for c in defs:
		var cid: String = str(c.get("id", ""))
		ids.append(cid)
		if has_clue(save, cid):
			found += 1
			var k: String = str(c.get("kind", ""))
			if by_kind.has(k):
				by_kind[k] = int(by_kind[k]) + 1
	return {"stage": stage_id, "found": found, "total": total, "complete": total > 0 and found >= total, "ids": ids, "by_kind": by_kind}

# ============================================================ R16 casebook / reputation / level grants
static func normalize_casebook_progress(save: Dictionary) -> void:
	if typeof(save.get("read_posts", null)) != TYPE_ARRAY:
		save["read_posts"] = []
	if typeof(save.get("question_progress", null)) != TYPE_DICTIONARY:
		save["question_progress"] = {}

static func post_is_read(save: Dictionary, post_id: String) -> bool:
	var ids: Array = _as_array(save.get("read_posts", []))
	return ids.has(post_id)

## Mark an original post as read (opened in studio/archive or submitted). Returns true only when newly added.
static func mark_post_read(save: Dictionary, post_id: String) -> bool:
	var pid: String = str(post_id)
	if pid == "":
		return false
	normalize_casebook_progress(save)
	var ids: Array = save["read_posts"]
	if ids.has(pid):
		return false
	ids.append(pid)
	return true

static func question_progress(save: Dictionary, post_id: String) -> Dictionary:
	normalize_casebook_progress(save)
	var pid: String = str(post_id)
	var qp: Dictionary = _as_dict(save.get("question_progress", {}))
	var rec: Dictionary = _as_dict(qp.get(pid, {}))
	var mastered: Array = _as_array(save.get("mastered_questions", []))
	var best: int = _to_int(rec.get("best", 0), 0)
	if mastered.has(pid) and best < 85:
		best = 85
	return {
		"best": best, "attempts": _to_int(rec.get("attempts", 0), 0),
		"last_score": _to_int(rec.get("last_score", 0), 0),
		"mastered": mastered.has(pid), "updated": str(rec.get("updated", ""))
	}

## Record a graded submission for one of the 20 casebook questions.
static func record_question_progress(save: Dictionary, post_id: String, score: int, day: String = "") -> Dictionary:
	normalize_casebook_progress(save)
	var pid: String = str(post_id)
	var qp: Dictionary = _as_dict(save.get("question_progress", {}))
	var rec: Dictionary = _as_dict(qp.get(pid, {}))
	rec["attempts"] = _to_int(rec.get("attempts", 0), 0) + 1
	rec["best"] = maxi(_to_int(rec.get("best", 0), 0), int(score))
	rec["last_score"] = int(score)
	rec["updated"] = str(day)
	qp[pid] = rec
	save["question_progress"] = qp
	mark_post_read(save, pid)
	return rec

## Per-question casebook status. Mastered wins; otherwise the gate reward state wins,
## then read/attempted becomes active, else unread. Locked gates never show active/claimable.
static func question_status(save: Dictionary, stage_unlocked: bool, stage_mastered: bool, stage_claimed: bool, post_id: String) -> String:
	var pid: String = str(post_id)
	if _as_array(save.get("mastered_questions", [])).has(pid):
		return "mastered"
	if not stage_unlocked:
		return "unread"
	if stage_claimed:
		return "claimed"
	if stage_mastered:
		return "ready"
	if post_is_read(save, pid) or _to_int(question_progress(save, pid).get("attempts", 0), 0) > 0:
		return "active"
	return "unread"

static func casebook_status_label(status: String) -> String:
	match status:
		"mastered":
			return "Mastered"
		"active":
			return "In progress"
		"ready":
			return "Reward ready"
		"claimed":
			return "Claimed"
		"locked":
			return "Locked"
	return "Unread"

## Build the full 5 gates x 4 questions casebook view model (pure read-only).
static func casebook_data(save: Dictionary, rules: Dictionary, content: Dictionary, campaign: Array, post_titles: Dictionary = {}) -> Dictionary:
	ensure_rpg(save, rules, content)
	normalize_casebook_progress(save)
	var crpg: Dictionary = _as_dict(save.get("crpg", {}))
	var claimed_map: Dictionary = _as_dict(crpg.get("claimed", {}))
	var stages: Dictionary = _as_dict(save.get("stages", {}))
	var karma: int = _to_int(save.get("karma", 0), 0)
	var mastered_list: Array = _as_array(save.get("mastered_questions", []))
	var gates: Array = []
	var total_read: int = 0
	var total_mastered: int = 0
	var total_clues: int = 0
	var total_clue_cap: int = 0
	var claimable: int = 0
	var claimed_count: int = 0
	var locked_gates: int = 0
	for i in range(campaign.size()):
		if typeof(campaign[i]) != TYPE_DICTIONARY:
			continue
		var st: Dictionary = campaign[i]
		var stage_id: String = str(st.get("id", ""))
		var stage_unlocked: bool = karma >= _to_int(st.get("unlockAt", 0), 0)
		var rec: Dictionary = _as_dict(stages.get(str(i), {}))
		var stage_mastered: bool = bool(rec.get("mastered", false))
		var stage_claimed: bool = bool(claimed_map.get(str(i), false))
		var clues_found: int = clue_count(save, stage_id, content)
		var clue_defs: Array = clues_for_stage(stage_id, content)
		var clues_total: int = clue_defs.size()
		total_clues += clues_found
		total_clue_cap += clues_total
		var rep: int = get_reputation(save, stage_id)
		var tier: Dictionary = reputation_tier(rep, content)
		var threads: Array = _as_array(st.get("threads", []))
		var questions: Array = []
		var read_count: int = 0
		var mastered_count: int = 0
		var attempt_count: int = 0
		for qi in range(threads.size()):
			var pid: String = str(threads[qi])
			var qp: Dictionary = question_progress(save, pid)
			var q_read: bool = post_is_read(save, pid)
			var q_mastered: bool = mastered_list.has(pid)
			var q_status: String = question_status(save, stage_unlocked, stage_mastered, stage_claimed, pid)
			var q_best: int = _to_int(qp.get("best", 0), 0)
			var q_attempts: int = _to_int(qp.get("attempts", 0), 0)
			if q_read:
				read_count += 1
			if q_mastered:
				mastered_count += 1
			attempt_count += q_attempts
			questions.append({
				"idx": qi, "q_no": qi + 1, "post_id": pid,
				"title": str(post_titles.get(pid, pid)),
				"read": q_read, "read_label": "Read" if q_read else "Unread",
				"clues_found": clues_found, "clues_total": clues_total,
				"clues_text": "Clues %d/%d" % [clues_found, clues_total],
				"best": q_best, "best_text": ("Best %d" % q_best) if q_best > 0 else "Best —",
				"attempts": q_attempts, "mastered": q_mastered,
				"status": q_status, "status_label": casebook_status_label(q_status)
			})
		var gate_status: String = "unread"
		if not stage_unlocked:
			gate_status = "locked"
			locked_gates += 1
		elif stage_claimed:
			gate_status = "claimed"
			claimed_count += 1
		elif stage_mastered:
			gate_status = "ready"
			claimable += 1
		elif read_count > 0 or attempt_count > 0 or clues_found > 0:
			gate_status = "active"
		total_read += read_count
		total_mastered += mastered_count
		gates.append({
			"stage_id": stage_id, "idx": i, "name": str(st.get("name", stage_id)),
			"short": str(st.get("short", st.get("name", stage_id))),
			"unlocked": stage_unlocked, "lock_karma": _to_int(st.get("unlockAt", 0), 0),
			"mastered": stage_mastered, "claimed": stage_claimed,
			"clues_found": clues_found, "clues_total": clues_total,
			"clues_text": "Clues %d/%d" % [clues_found, clues_total],
			"clue_complete": clues_total > 0 and clues_found >= clues_total,
			"rep": rep, "rep_tier": str(tier.get("label", "Curious Stranger")),
			"read_count": read_count, "mastered_count": mastered_count, "attempt_count": attempt_count,
			"status": gate_status, "status_label": casebook_status_label(gate_status),
			"questions": questions
		})
	var total_questions: int = 0
	for g in gates:
		total_questions += _as_array(g.get("questions", [])).size()
	return {
		"gates": gates,
		"totals": {
			"questions": total_questions, "read": total_read, "mastered": total_mastered,
			"clues": total_clues, "clue_cap": total_clue_cap,
			"claimable": claimable, "claimed": claimed_count, "locked": locked_gates
		}
	}

# ============================================================ thought cabinet
static func thought_def(thought_id: String, content: Dictionary = {}) -> Dictionary:
	return _content_def(_as_array(content.get("thoughts", [])), thought_id)

static func thought_slots_for_level(level: int, rules: Dictionary = {}) -> int:
	var th: Dictionary = _as_dict(_as_dict(rules.get("slots", {})).get("thought", {}))
	var map: Dictionary = _as_dict(th.get("unlock_by_level", {"1": 1, "2": 2, "4": 3}))
	var out: int = _to_int(th.get("base_slots", 1), 1)
	for k in map.keys():
		if _to_int(k, 1) <= int(level):
			out = maxi(out, _to_int(map[k], 1))
	return maxi(1, out)

static func thought_slots_unlocked(save: Dictionary, rules: Dictionary = {}) -> int:
	ensure_rpg(save, rules)
	return thought_slots_for_level(_to_int(save["rpg"].get("level", 1), 1), rules)

static func thought_unlocked(save: Dictionary, thought_id: String) -> bool:
	return _as_array(_as_dict(save.get("rpg", {})).get("thoughts_unlocked", [])).has(thought_id)

static func thought_equipped(save: Dictionary, thought_id: String) -> bool:
	return _as_array(_as_dict(save.get("rpg", {})).get("thoughts_equipped", [])).has(thought_id)

static func unlock_thought(save: Dictionary, thought_id: String, rules: Dictionary = {}, content: Dictionary = {}) -> bool:
	if thought_def(thought_id, content).is_empty():
		return false
	ensure_rpg(save, rules, content)
	var arr: Array = save["rpg"]["thoughts_unlocked"]
	if arr.has(thought_id):
		return false
	arr.append(thought_id)
	return true

static func equip_thought(save: Dictionary, thought_id: String, rules: Dictionary = {}, content: Dictionary = {}) -> Dictionary:
	ensure_rpg(save, rules, content)
	if thought_def(thought_id, content).is_empty():
		return {"ok": false, "reason": "not_found", "thought": thought_id}
	if not thought_unlocked(save, thought_id):
		return {"ok": false, "reason": "locked", "thought": thought_id}
	var equipped: Array = save["rpg"]["thoughts_equipped"]
	if equipped.has(thought_id):
		return {"ok": true, "already": true, "thought": thought_id, "slots_used": equipped.size(), "slots": thought_slots_unlocked(save, rules)}
	var slots: int = thought_slots_unlocked(save, rules)
	if equipped.size() >= slots:
		return {"ok": false, "reason": "no_slot", "thought": thought_id, "slots": slots, "slots_used": equipped.size()}
	equipped.append(thought_id)
	return {"ok": true, "already": false, "thought": thought_id, "slots_used": equipped.size(), "slots": slots}

static func unequip_thought(save: Dictionary, thought_id: String) -> bool:
	ensure_rpg(save)
	var equipped: Array = save["rpg"]["thoughts_equipped"]
	var idx: int = equipped.find(thought_id)
	if idx < 0:
		return false
	equipped.remove_at(idx)
	return true

static func stage_mastered(save: Dictionary, stage_id: String) -> bool:
	var idx: int = STAGE_ORDER.find(stage_id)
	if idx < 0:
		return false
	var stages: Dictionary = _as_dict(save.get("stages", {}))
	var rec: Dictionary = _as_dict(stages.get(str(idx), {}))
	return bool(rec.get("mastered", false))

static func thought_unlock_condition_met(save: Dictionary, tdef: Dictionary, content: Dictionary = {}) -> bool:
	var cond: Dictionary = _as_dict(tdef.get("unlock", {}))
	var typ: String = str(cond.get("type", "level"))
	var val = cond.get("value", 1)
	var rpg: Dictionary = _as_dict(save.get("rpg", {}))
	if typ == "level":
		return _to_int(rpg.get("level", 1), 1) >= _to_int(val, 1)
	if typ == "badge":
		return _as_array(save.get("badges", [])).has(str(val))
	if typ == "first_clear":
		var target: String = str(val)
		if target == "any":
			for stage in STAGE_ORDER:
				if stage_mastered(save, stage):
					return true
			return false
		return stage_mastered(save, target)
	if typ == "clue_count":
		return clue_count(save, "", content) >= _to_int(val, 0)
	if typ == "reputation":
		var d: Dictionary = _as_dict(val)
		return get_reputation(save, str(d.get("stage", ""))) >= _to_int(d.get("min", 0), 0)
	return false

static func refresh_thought_unlocks(save: Dictionary, rules: Dictionary = {}, content: Dictionary = {}) -> Array:
	ensure_rpg(save, rules, content)
	var newly: Array = []
	for t in _as_array(content.get("thoughts", [])):
		if typeof(t) != TYPE_DICTIONARY:
			continue
		var tid: String = str(t.get("id", ""))
		if tid == "" or thought_unlocked(save, tid):
			continue
		if thought_unlock_condition_met(save, t, content):
			save["rpg"]["thoughts_unlocked"].append(tid)
			newly.append(tid)
	return newly

# ============================================================ stationery / shop
static func shop_item_def(item_id: String, content: Dictionary = {}) -> Dictionary:
	return _content_def(_as_array(content.get("shop_items", [])), item_id)

static func stationery_slots_unlocked(level: int, rules: Dictionary = {}) -> Array:
	var order: Array = _slot_order(rules)
	var st: Dictionary = _as_dict(_as_dict(rules.get("slots", {})).get("stationery", {}))
	var map: Dictionary = _as_dict(st.get("unlock_by_level", {"1": ["nib"], "2": ["nib", "ink"], "3": ["nib", "ink", "paper", "lamp"]}))
	var allowed: Array = []
	for k in map.keys():
		if _to_int(k, 1) <= int(level):
			for slot in _as_array(map[k]):
				if not allowed.has(str(slot)):
					allowed.append(str(slot))
	var out: Array = []
	for slot in order:
		if allowed.has(str(slot)):
			out.append(str(slot))
	return out

static func buy_stationery(save: Dictionary, item_id: String, rules: Dictionary = {}, content: Dictionary = {}) -> Dictionary:
	ensure_rpg(save, rules, content)
	var item: Dictionary = shop_item_def(item_id, content)
	if item.is_empty():
		return {"ok": false, "reason": "not_found", "item_id": item_id}
	var owned: Array = save["rpg"]["stationery_owned"]
	if owned.has(item_id):
		return {"ok": false, "reason": "owned", "item_id": item_id, "item": item}
	var price: int = maxi(0, _to_int(item.get("price", 0), 0))
	var coins: int = _to_int(save.get("coins", 0), 0)
	if coins < price:
		return {"ok": false, "reason": "coins", "item_id": item_id, "price": price, "coins": coins}
	save["coins"] = coins - price
	owned.append(item_id)
	return {"ok": true, "item_id": item_id, "item": item, "price": price, "coins": int(save["coins"])}

static func equip_stationery(save: Dictionary, item_id: String, rules: Dictionary = {}, content: Dictionary = {}) -> Dictionary:
	ensure_rpg(save, rules, content)
	var item: Dictionary = shop_item_def(item_id, content)
	if item.is_empty():
		return {"ok": false, "reason": "not_found", "item_id": item_id}
	if not _as_array(save["rpg"]["stationery_owned"]).has(item_id):
		return {"ok": false, "reason": "not_owned", "item_id": item_id}
	var slot: String = str(item.get("slot", ""))
	var unlocked: Array = stationery_slots_unlocked(_to_int(save["rpg"].get("level", 1), 1), rules)
	if not unlocked.has(slot):
		return {"ok": false, "reason": "slot_locked", "item_id": item_id, "slot": slot, "unlocked": unlocked}
	save["rpg"]["stationery_equipped"][slot] = item_id
	return {"ok": true, "slot": slot, "item_id": item_id, "item": item}

static func unequip_stationery(save: Dictionary, slot: String, rules: Dictionary = {}) -> Dictionary:
	ensure_rpg(save, rules)
	var eq: Dictionary = save["rpg"]["stationery_equipped"]
	if not eq.has(slot):
		return {"ok": false, "reason": "unknown_slot", "slot": slot}
	var prev: String = str(eq.get(slot, ""))
	eq[slot] = ""
	return {"ok": true, "slot": slot, "unequipped": prev}

static func stationery_equipped_item(save: Dictionary, slot: String, content: Dictionary = {}) -> Dictionary:
	var eq: Dictionary = _as_dict(_as_dict(save.get("rpg", {})).get("stationery_equipped", {}))
	var iid: String = str(eq.get(slot, ""))
	return shop_item_def(iid, content) if iid != "" else {}

# ============================================================ R17 stationery / shop UI helpers
static func stationery_slot_labels(rules: Dictionary = {}) -> Dictionary:
	var st: Dictionary = _as_dict(_as_dict(rules.get("slots", {})).get("stationery", {}))
	var labels: Dictionary = _as_dict(st.get("labels", {}))
	var fallback: Dictionary = {"nib": "Nib", "ink": "Ink", "paper": "Paper", "lamp": "Lamp"}
	var out: Dictionary = {}
	for slot in _slot_order(rules):
		var s: String = str(slot)
		out[s] = str(labels.get(s, fallback.get(s, s)))
	return out

static func stationery_slot_unlock_level(slot: String, rules: Dictionary = {}) -> int:
	var st: Dictionary = _as_dict(_as_dict(rules.get("slots", {})).get("stationery", {}))
	var map: Dictionary = _as_dict(st.get("unlock_by_level", {"1": ["nib"], "2": ["nib", "ink"], "3": ["nib", "ink", "paper", "lamp"]}))
	var best: int = 99
	for k in map.keys():
		if _as_array(map[k]).has(slot):
			best = mini(best, maxi(1, _to_int(k, 99)))
	return best if best < 99 else 1

static func stationery_items_for_slot(slot: String, content: Dictionary = {}) -> Array:
	var out: Array = []
	for item in _as_array(content.get("shop_items", [])):
		if typeof(item) == TYPE_DICTIONARY and str(item.get("slot", "")) == slot:
			out.append(item)
	return out

## R17: repair stationery progress (legacy saves without owned/equipped fields, dedupe, invalid equipped refs).
static func normalize_stationery_progress(save: Dictionary, rules: Dictionary = {}, content: Dictionary = {}) -> Dictionary:
	ensure_rpg(save, rules, content)
	var rp: Dictionary = save["rpg"]
	var owned_clean: Array = []
	for v in _as_array(rp.get("stationery_owned", [])):
		var iid: String = str(v).strip_edges()
		if iid != "" and not owned_clean.has(iid):
			owned_clean.append(iid)
	rp["stationery_owned"] = owned_clean
	var eq: Dictionary = _as_dict(rp.get("stationery_equipped", {}))
	for slot in _slot_order(rules):
		if not eq.has(str(slot)):
			eq[str(slot)] = ""
	for slot_k in eq.keys():
		var s: String = str(slot_k)
		var eq_id: String = str(eq.get(slot_k, ""))
		if eq_id == "":
			continue
		if not owned_clean.has(eq_id):
			eq[slot_k] = ""
			continue
		if not content.is_empty():
			var idef: Dictionary = shop_item_def(eq_id, content)
			if idef.is_empty() or str(idef.get("slot", "")) != s:
				eq[slot_k] = ""
	rp["stationery_equipped"] = eq
	return save

## R17: UI state for one shop item (equipped / owned / slot locked / coins low / buyable).
static func stationery_item_state(save: Dictionary, item_id: String, rules: Dictionary = {}, content: Dictionary = {}) -> Dictionary:
	ensure_rpg(save, rules, content)
	var item: Dictionary = shop_item_def(item_id, content)
	if item.is_empty():
		return {"ok": false, "reason": "not_found", "item_id": item_id}
	var rpg: Dictionary = save["rpg"]
	var slot: String = str(item.get("slot", ""))
	var owned: bool = _as_array(rpg.get("stationery_owned", [])).has(item_id)
	var equipped_id: String = str(_as_dict(rpg.get("stationery_equipped", {})).get(slot, ""))
	var equipped: bool = equipped_id == item_id and item_id != ""
	var level: int = _to_int(rpg.get("level", 1), 1)
	var unlocked: bool = stationery_slots_unlocked(level, rules).has(slot)
	var unlock_level: int = stationery_slot_unlock_level(slot, rules)
	var price: int = maxi(0, _to_int(item.get("price", 0), 0))
	var coins: int = _to_int(save.get("coins", 0), 0)
	var affordable: bool = coins >= price
	var state: String = "buyable"
	var state_label: String = "Buy"
	if equipped:
		state = "equipped"
		state_label = "Equipped"
	elif not unlocked:
		state = "slot_locked"
		state_label = "Slot locked"
	elif owned:
		state = "owned"
		state_label = "Owned"
	elif not affordable:
		state = "coins_low"
		state_label = "Not enough coins"
	return {
		"ok": true, "item_id": item_id, "item": item, "slot": slot,
		"slot_name": str(item.get("slot_name", slot)),
		"price": price, "owned": owned, "equipped": equipped,
		"slot_unlocked": unlocked, "unlock_level": unlock_level,
		"affordable": affordable, "coins": coins,
		"state": state, "state_label": state_label,
		"can_buy": (not owned) and unlocked and affordable,
		"can_equip": owned and unlocked and not equipped,
		"can_unequip": equipped,
		"effect_lines": _as_array(item.get("effect_lines", []))
	}

## R17: effects contributed by equipped stationery only (no thoughts).
static func stationery_active_effects(save: Dictionary, rules: Dictionary = {}, content: Dictionary = {}) -> Dictionary:
	var acc: Dictionary = {"sources": []}
	var rpg: Dictionary = _as_dict(save.get("rpg", {}))
	var eq: Dictionary = _as_dict(rpg.get("stationery_equipped", {}))
	var items_list: Array = _as_array(content.get("shop_items", []))
	for slot in eq.keys():
		var iid: String = str(eq[slot])
		if iid == "":
			continue
		var item: Dictionary = _content_def(items_list, iid)
		if item.is_empty():
			continue
		_merge_effects(acc, _as_dict(item.get("effects", {})))
		acc["sources"].append({"id": iid, "slot": str(slot), "name": str(item.get("name", iid))})
	return acc

static func stationery_bonus_summary(save: Dictionary, rules: Dictionary = {}, content: Dictionary = {}) -> Dictionary:
	var eff: Dictionary = stationery_active_effects(save, rules, content)
	var smods: Dictionary = _as_dict(eff.get("skill_mods", {}))
	var out: Dictionary = {
		"xp_bonus_pct": _to_int(eff.get("xp_bonus_pct", 0), 0),
		"coin_bonus_pct": _to_int(eff.get("coin_bonus_pct", 0), 0),
		"clue_xp_bonus_pct": _to_int(eff.get("clue_xp_bonus_pct", 0), 0),
		"hotspot_radius_pct": _to_int(eff.get("hotspot_radius_pct", 0), 0),
		"skill_mods": {}, "lines": []
	}
	var skill_names: Dictionary = {"evidence": "Evidence", "logic": "Logic", "rhetoric": "Rhetoric", "empathy": "Empathy", "oratory": "Oratory", "composure": "Composure"}
	for sid in _skill_order(rules):
		var v: int = _to_int(smods.get(str(sid), 0), 0)
		if v != 0:
			out["skill_mods"][str(sid)] = v
			out["lines"].append("%s checks +%d" % [str(skill_names.get(str(sid), str(sid))), v])
	if int(out["xp_bonus_pct"]) != 0:
		out["lines"].append("XP +%d%%" % int(out["xp_bonus_pct"]))
	if int(out["coin_bonus_pct"]) != 0:
		out["lines"].append("Coin rewards +%d%%" % int(out["coin_bonus_pct"]))
	if int(out["clue_xp_bonus_pct"]) != 0:
		out["lines"].append("Clue XP +%d%%" % int(out["clue_xp_bonus_pct"]))
	if int(out["hotspot_radius_pct"]) != 0:
		out["lines"].append("Hotspot highlight radius +%d%%" % int(out["hotspot_radius_pct"]))
	return out

## R17: full 4-slot summary for the stationery panel (slots + active effects + bonus totals).
static func stationery_summary(save: Dictionary, rules: Dictionary = {}, content: Dictionary = {}) -> Dictionary:
	ensure_rpg(save, rules, content)
	var rpg: Dictionary = save["rpg"]
	var labels: Dictionary = stationery_slot_labels(rules)
	var unlocked: Array = stationery_slots_unlocked(_to_int(rpg.get("level", 1), 1), rules)
	var slots: Array = []
	var active_lines: Array = []
	var eq_count: int = 0
	for slot_v in _slot_order(rules):
		var slot: String = str(slot_v)
		var item: Dictionary = stationery_equipped_item(save, slot, content)
		var item_id: String = str(item.get("id", ""))
		if item_id != "":
			eq_count += 1
		var eff_lines: Array = []
		for ln in _as_array(item.get("effect_lines", [])):
			var lns: String = str(ln)
			if lns != "":
				eff_lines.append(lns)
				if not active_lines.has(lns):
					active_lines.append(lns)
		slots.append({
			"slot": slot, "slot_name": str(labels.get(slot, slot)),
			"unlocked": unlocked.has(slot),
			"unlock_level": stationery_slot_unlock_level(slot, rules),
			"item_id": item_id, "item_name": str(item.get("name", "")),
			"effect_lines": eff_lines, "empty": item_id == ""
		})
	var bonuses: Dictionary = stationery_bonus_summary(save, rules, content)
	var total_items: int = _as_array(content.get("shop_items", [])).size()
	return {
		"level": _to_int(rpg.get("level", 1), 1),
		"slots": slots, "slot_order": _slot_order(rules), "labels": labels,
		"owned_count": _as_array(rpg.get("stationery_owned", [])).size(),
		"total_items": total_items, "equipped_count": eq_count,
		"slot_unlocked_count": unlocked.size(), "active_lines": active_lines,
		"bonuses": bonuses,
		"summary_text": ("  |  ".join(active_lines) if not active_lines.is_empty() else "No stationery equipped · checks, rewards and hints stay as they are.")
	}

static func shop_catalog(save: Dictionary, rules: Dictionary = {}, content: Dictionary = {}) -> Array:
	var out: Array = []
	for item in _as_array(content.get("shop_items", [])):
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var iid: String = str(item.get("id", ""))
		if iid == "":
			continue
		var st: Dictionary = stationery_item_state(save, iid, rules, content)
		if bool(st.get("ok", false)):
			out.append(st)
	return out

## R17: coin reward breakdown with thought + stationery percentages (min +1 for tiny rewards).
static func coin_reward_breakdown(save: Dictionary, base_coins: int, rules: Dictionary = {}, content: Dictionary = {}, ensure_positive_bonus: bool = true) -> Dictionary:
	var base: int = maxi(0, int(base_coins))
	var item_pct: int = _to_int(stationery_active_effects(save, rules, content).get("coin_bonus_pct", 0), 0)
	var total_pct: int = bonus_coin_pct(save, rules, content)
	var thought_pct: int = maxi(0, total_pct - item_pct)
	var total: int = base
	if base > 0 and total_pct > 0:
		total = int(floor(float(base) * (1.0 + float(total_pct) / 100.0) + 0.0001))
		if total <= base and ensure_positive_bonus:
			total = base + 1
	var bonus: int = total - base
	var thought_part: int = 0
	if thought_pct > 0 and base > 0:
		var t_total: int = int(floor(float(base) * (1.0 + float(thought_pct) / 100.0) + 0.0001))
		if t_total <= base and ensure_positive_bonus:
			t_total = base + 1
		thought_part = mini(bonus, maxi(0, t_total - base))
	var item_part: int = maxi(0, bonus - thought_part)
	var note_parts: Array = []
	if thought_part > 0:
		note_parts.append("Thoughts +%d" % thought_part)
	if item_part > 0:
		note_parts.append("Stationery +%d" % item_part)
	var note: String = "" if bonus <= 0 else (" (incl. " + ", ".join(note_parts) + ")" if not note_parts.is_empty() else "")
	return {
		"base": base, "total": total, "bonus": bonus, "pct": total_pct,
		"thought_pct": thought_pct, "item_pct": item_pct,
		"thought_bonus": thought_part, "item_bonus": item_part, "note": note
	}

# ============================================================ R18 badge wall / progression tuning
static func badge_xp_value(rules: Dictionary = {}) -> int:
	var src: Dictionary = _as_dict(_as_dict(rules.get("xp_rules", {})).get("sources", {}))
	return maxi(0, _to_int(_as_dict(src.get("new_badge", {})).get("xp", 25), 25))

static func case_closed_xp_value(rules: Dictionary = {}, fallback: int = 25) -> int:
	var src: Dictionary = _as_dict(_as_dict(rules.get("xp_rules", {})).get("sources", {}))
	return maxi(0, _to_int(_as_dict(src.get("case_closed", {})).get("xp", fallback), fallback))

static func legacy_karma_level_idx(karma: int, rules: Dictionary = {}) -> int:
	var levels: Array = _as_array(rules.get("legacy_levels", []))
	if levels.is_empty():
		levels = LEGACY_LEVELS_DEFAULT
	var idx: int = 0
	for i in range(levels.size()):
		if int(karma) >= _to_int(levels[i], 0):
			idx = i
	return idx

static func badge_hint(id: String) -> String:
	match id:
		"first_reply": return "Submit any reply once"
		"historian": return "Stage 1: 85+"
		"diplomat": return "Stage 2: 85+ with no tone warnings"
		"judge": return "Stage 3: 85+"
		"explainer": return "Stage 4: 85+"
		"meme_archivist": return "Stage 5: 85+"
		"wordsmith": return "Collect 15 word cards"
		"streak3": return "Write 3 days in a row"
		"karma100": return "Reach 100 Karma"
		"explorer": return "85+ in all 5 communities"
		"polymath": return "80+ in 3 communities"
		"level5": return "Reach Lv.5"
	return ""

static func _badge_stage_idx(id: String) -> int:
	match id:
		"historian": return 0
		"diplomat": return 1
		"judge": return 2
		"explainer": return 3
		"meme_archivist": return 4
	return -1

## R18: V4 badge wall data — 12 badge cards with earned state, live progress, hint and a "next badge" pick.
static func badge_wall_data(save: Dictionary, badges: Array, rules: Dictionary = {}) -> Dictionary:
	var rpg: Dictionary = _as_dict(save.get("rpg", {}))
	var won: Array = _as_array(save.get("badges", []))
	var stats: Dictionary = _as_dict(save.get("stats", {}))
	var stages: Dictionary = _as_dict(save.get("stages", {}))
	var submissions: int = _to_int(stats.get("submissions", 0), 0)
	var warnings: int = _to_int(stats.get("warnings", 0), 0)
	var cards: int = _as_dict(save.get("word_cards", {})).size()
	var streak: int = maxi(_to_int(save.get("streak", 0), 0), _to_int(save.get("best_streak", 0), 0))
	var karma: int = _to_int(save.get("karma", 0), 0)
	var legacy_levels: Array = _as_array(rules.get("legacy_levels", []))
	if legacy_levels.is_empty():
		legacy_levels = LEGACY_LEVELS_DEFAULT
	var lv_idx: int = legacy_karma_level_idx(karma, rules)
	var lv5_karma: int = _to_int(legacy_levels[mini(5, legacy_levels.size() - 1)], 1300)
	var mastered: int = 0
	var ge80: int = 0
	for i in range(5):
		var rec0: Dictionary = _as_dict(stages.get(str(i), {}))
		if bool(rec0.get("mastered", false)):
			mastered += 1
		if _to_int(rec0.get("best", 0), 0) >= 80:
			ge80 += 1
	var items: Array = []
	var got_n: int = 0
	var next_idx: int = -1
	var next_frac: float = -1.0
	for bi in range(badges.size()):
		if typeof(badges[bi]) != TYPE_DICTIONARY:
			continue
		var b: Dictionary = badges[bi]
		var id: String = str(b.get("id", ""))
		if id == "":
			continue
		var got: bool = won.has(id)
		if got:
			got_n += 1
		var cur: int = 0
		var tgt: int = 1
		var frac: float = 0.0
		var ptext: String = ""
		var si: int = _badge_stage_idx(id)
		if si >= 0:
			var rec: Dictionary = _as_dict(stages.get(str(si), {}))
			var best: int = _to_int(rec.get("best", 0), 0)
			var smaster: bool = bool(rec.get("mastered", false))
			tgt = 85
			cur = mini(best, 85)
			frac = 1.0 if smaster else clampf(float(best) / 85.0, 0.0, 1.0)
			if got:
				ptext = "Best %d ≥ 85" % best
			elif id == "diplomat" and smaster and warnings > 0:
				frac = minf(frac, 0.86)
				ptext = "85+ reached, but %d tone warning(s) (need 0)" % warnings
			elif best > 0:
				ptext = "Best %d / 85" % best
			else:
				ptext = "No submission yet · goal 85"
		elif id == "first_reply":
			tgt = 1
			cur = mini(submissions, 1)
			frac = 1.0 if (got or cur >= 1) else 0.0
			ptext = ("%d submitted" % submissions) if got else "0 / 1 submitted"
		elif id == "wordsmith":
			tgt = 15
			cur = mini(cards, 15)
			frac = clampf(float(cards) / 15.0, 0.0, 1.0)
			ptext = "Word cards %d / 15" % cards
		elif id == "streak3":
			tgt = 3
			cur = mini(streak, 3)
			frac = clampf(float(streak) / 3.0, 0.0, 1.0)
			ptext = "Writing streak %d / 3 days" % streak
		elif id == "karma100":
			tgt = 100
			cur = mini(karma, 100)
			frac = clampf(float(karma) / 100.0, 0.0, 1.0)
			ptext = "Karma %d / 100" % karma
		elif id == "explorer":
			tgt = 5
			cur = mini(mastered, 5)
			frac = clampf(float(mastered) / 5.0, 0.0, 1.0)
			ptext = "Gates mastered %d / 5" % mastered
		elif id == "polymath":
			tgt = 3
			cur = mini(ge80, 3)
			frac = clampf(float(ge80) / 3.0, 0.0, 1.0)
			ptext = "80+ communities %d / 3" % ge80
		elif id == "level5":
			tgt = lv5_karma
			cur = mini(karma, lv5_karma)
			frac = clampf(float(karma) / float(maxi(1, lv5_karma)), 0.0, 1.0)
			ptext = ("Karma %d · Lv.%d" % [karma, lv_idx]) if got else ("Lv.%d / Lv.5 · Karma %d / %d" % [lv_idx, karma, lv5_karma])
		if got:
			frac = 1.0
			cur = maxi(cur, tgt)
		frac = clampf(frac, 0.0, 1.0)
		var entry: Dictionary = {
			"id": id, "name": str(b.get("name", id)), "desc": str(b.get("desc", "")),
			"got": got, "hint": badge_hint(id), "current": cur, "target": tgt,
			"progress": frac, "progress_text": ptext, "is_next": false
		}
		items.append(entry)
		if not got and frac > next_frac:
			next_frac = frac
			next_idx = items.size() - 1
	var next_entry: Dictionary = {}
	if next_idx >= 0:
		items[next_idx]["is_next"] = true
		next_entry = items[next_idx]
	var total: int = items.size()
	var remaining: int = maxi(0, total - got_n)
	var xp_each: int = badge_xp_value(rules)
	var summary_text: String = "12/12 badges lit · all badge XP credited"
	if remaining > 0:
		summary_text = "%d/%d lit · next \"%s\" · %d to go, +%d XP still to earn" % [got_n, total, str(next_entry.get("name", "")), remaining, remaining * xp_each]
	return {
		"items": items, "earned_count": got_n, "total": total, "remaining": remaining,
		"pct": float(got_n) / float(maxi(1, total)), "xp_per_badge": xp_each,
		"potential_xp": remaining * xp_each, "next": next_entry, "next_id": str(next_entry.get("id", "")),
		"next_name": str(next_entry.get("name", "")), "summary_text": summary_text,
		"level_idx": lv_idx, "lv5_karma": lv5_karma,
		"metrics": {"submissions": submissions, "warnings": warnings, "cards": cards, "streak": streak, "karma": karma, "mastered": mastered, "ge80": ge80}
	}

# ============================================================ legacy save migration
static func level_from_legacy_karma(karma: int, legacy_levels: Array = []) -> int:
	var levels: Array = legacy_levels if legacy_levels.size() > 0 else LEGACY_LEVELS_DEFAULT
	var idx: int = 0
	for i in range(levels.size()):
		if int(karma) >= _to_int(levels[i], 0):
			idx = i
	return idx + 1

## Backward-compatible save migration:
## - never deletes old fields; sets save_version = 4 and fills the rpg block;
## - for v3.1 saves (no rpg / save_version < 4) derives level from Karma + LEVELS, floors rpg.xp,
##   grants each level reward in 2..level once (tracked by rewards_claimed_level) and marks migrated_from;
## - idempotent: running it twice never double-grants coins / inspiration / skill points.
static func migrate_save(save: Dictionary, rules: Dictionary = {}, content: Dictionary = {}, legacy_levels: Array = []) -> Dictionary:
	var pre_rpg = save.get("rpg", null)
	var pre_version: int = _to_int(save.get("save_version", 0), 0)
	var is_legacy: bool = typeof(pre_rpg) != TYPE_DICTIONARY or pre_version < 4
	var old_field_count: int = save.keys().size()
	ensure_rpg(save, rules, content)
	var rpg: Dictionary = save["rpg"]
	var result: Dictionary = {
		"migrated": false, "legacy_level": 0, "level": _to_int(rpg.get("level", 1), 1),
		"rewards": [], "thoughts_unlocked": [], "old_field_count": old_field_count
	}
	if is_legacy:
		var lvls: Array = legacy_levels
		if lvls.is_empty():
			lvls = _as_array(rules.get("legacy_levels", []))
		if lvls.is_empty():
			lvls = LEGACY_LEVELS_DEFAULT
		var legacy_level: int = level_from_legacy_karma(_to_int(save.get("karma", 0), 0), lvls)
		rpg["level"] = maxi(_to_int(rpg.get("level", 1), 1), legacy_level)
		var floor_xp: int = total_xp_to_level(int(rpg["level"]), rules)
		if _to_int(rpg.get("xp", 0), 0) < floor_xp:
			rpg["xp"] = floor_xp
		var claimed: int = _to_int(rpg.get("rewards_claimed_level", 1), 1)
		rpg["rewards_claimed_level"] = mini(claimed, int(rpg["level"]))
		var rewards: Array = claim_level_rewards(save, int(rpg["level"]), rules)
		rpg["migrated_from"] = str(_as_dict(rules.get("save_rules", {})).get("legacy_migrated_from", "v3.1"))
		result["migrated"] = true
		result["legacy_level"] = legacy_level
		result["rewards"] = rewards
		if not content.is_empty():
			result["thoughts_unlocked"] = refresh_thought_unlocks(save, rules, content)
	else:
		var floor2: int = total_xp_to_level(_to_int(rpg.get("level", 1), 1), rules)
		if _to_int(rpg.get("xp", 0), 0) < floor2:
			rpg["xp"] = floor2
		if _to_int(rpg.get("rewards_claimed_level", 1), 1) < _to_int(rpg.get("level", 1), 1):
			result["rewards"] = claim_level_rewards(save, _to_int(rpg.get("level", 1), 1), rules)
		if not content.is_empty():
			result["thoughts_unlocked"] = refresh_thought_unlocks(save, rules, content)
	result["level"] = _to_int(rpg.get("level", 1), 1)
	result["skill_points"] = _to_int(rpg.get("skill_points", 0), 0)
	result["coins"] = _to_int(save.get("coins", 0), 0)
	result["inspiration"] = _to_int(save.get("inspiration", 0), 0)
	result["save_version"] = _to_int(save.get("save_version", 4), 4)
	return result