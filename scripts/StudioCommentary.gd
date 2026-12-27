extends RefCounted
class_name KQStudioCommentary
## R13: live inner-voice commentary for the writing studio.
## Pure logic: reads the existing KQGrader checks + collected clues + rpg_content.commentary pool
## and returns 2-4 short inner-voice remarks. It NEVER changes the grader or the score.

const VOICE_NAMES := {
	"evidence": "Evidence", "logic": "Logic", "rhetoric": "Rhetoric",
	"empathy": "Empathy", "oratory": "Oratory", "composure": "Composure",
}

const TRANSITION_WORDS := [
	"however", "because", "therefore", "for example", "first", "finally",
	"according to", "on the other hand", "as a result", "in addition",
]

# Grader check zh label -> commentary pool key. Voices come from the pool entry itself.
const CHECK_KEYS := {
	# generic checks
	"Length": "word_count",
	"Development": "causal",
	"Structure": "structure",
	"Word choice": "vocab",
	# history
	"Dates & period": "dates",
	"Causal links": "causal",
	"Evidence & sources": "source",
	"Question focus": "empathy",
	"No presentism": "tone",
	# politics
	"Concession & balance": "thesis",
	"Evidence for claims": "source",
	"Conditional reasoning": "causal",
	"Policy focus": "empathy",
	"Civil tone": "tone",
	# aita
	"Clear verdict": "thesis",
	"Timeline": "causal",
	"Past-tense story": "vocab",
	"Empathy & boundaries": "empathy",
	"Conflict detail": "empathy",
	# eli5
	"Short sentences": "long_sentence",
	"Everyday analogy": "analogy",
	"Plain language": "jargon",
	"Clear sequence": "structure",
	"One-line recap": "thesis",
	# meme
	"Short & punchy": "long_sentence",
	"Internet hook": "hook",
	"Real history hook": "dates",
	"Punchline economy": "tone",
	"Dark, not cruel": "tone",
	# general
	"Clear position": "thesis",
	"Reasons": "causal",
	"Examples": "source",
	"Closing": "thesis",
	"Thread focus": "empathy",
}

const TIP_ORDER := [
	"source", "thesis", "causal", "vocab", "structure", "empathy", "analogy", "tone",
]


## Build 2-4 live commentary entries.
## Entry fields: voice, voice_name, text, source ("clue"/"check"/"tip"), issue_key,
## clue_id, clue_title, clue_key (empty for non-clues), clue_kind.
static func build(save: Dictionary, content: Dictionary, stage_id: String, sub_id: String, mode: String, text: String, keywords: Array = [], variant: int = 0) -> Array:
	var pool: Dictionary = {}
	if typeof(content.get("commentary", {})) == TYPE_DICTIONARY:
		pool = content.get("commentary", {})
	var entries: Array = []
	var used_issues: Dictionary = {}
	var used_voices: Dictionary = {}

	# ---- 1) collected clues for this case always come first (one entry per clue)
	for c in _as_array(content.get("clues", [])):
		if typeof(c) != TYPE_DICTIONARY:
			continue
		if str(c.get("stage", "")) != stage_id:
			continue
		var cid: String = str(c.get("id", ""))
		if cid == "" or not RpgSystem.has_clue(save, cid):
			continue
		var chk: Dictionary = c.get("check", {}) if typeof(c.get("check", {})) == TYPE_DICTIONARY else {}
		var voice: String = str(chk.get("skill", "evidence"))
		if not VOICE_NAMES.has(voice):
			voice = "evidence"
		var line: String = str(c.get("voice_line", "")).strip_edges()
		if line == "":
			line = _clip(str(c.get("text", "")), 36)
		if line == "":
			continue
		entries.append({
			"voice": voice, "voice_name": str(VOICE_NAMES[voice]), "text": line,
			"source": "clue", "issue_key": "", "clue_id": cid,
			"clue_title": str(c.get("title", "")), "clue_kind": str(c.get("kind", "")),
			"clue_key": "%s:%d:%s" % [stage_id, variant, cid],
		})
		used_voices[voice] = true
	var clue_count: int = entries.size()
	var trimmed: String = text.strip_edges()
	var words: int = KQGrader.word_count(trimmed)

	# ---- 2) empty draft: onboarding tips from the pool (fill to 3)
	if trimmed == "":
		for key in ["word_count", "thesis", "source"]:
			if entries.size() >= 3:
				break
			var ent0: Dictionary = _pool_entry(pool, str(key), variant)
			if ent0.is_empty():
				continue
			ent0["source"] = "tip"
			ent0["issue_key"] = str(key)
			entries.append(ent0)
		return entries.slice(0, 4)

	# ---- 3) evaluate the draft with the unchanged grader checks
	# R15 thought "Breath of Punctuation": draft structure remarks arrive earlier (same grader checks, no score change).
	var structure_early: bool = RpgSystem.thought_equipped(save, "breath_punctuation")
	var issues: Array = _detect_issues(trimmed, words, sub_id, mode, keywords, structure_early)
	var target: int = 3
	if clue_count >= 1 or issues.size() >= 2:
		target = 4
	if clue_count >= 3:
		target = 4

	# pass 1: avoid voices already used by clues / earlier picks; pass 2: allow duplicates
	for allow_dup in [false, true]:
		for item in issues:
			if entries.size() >= target:
				break
			var key: String = str(item.get("key", ""))
			if key == "" or used_issues.has(key):
				continue
			var ent: Dictionary = _pool_entry(pool, key, variant)
			if ent.is_empty():
				continue
			var vid: String = str(ent.get("voice", "evidence"))
			if not allow_dup and used_voices.has(vid):
				continue
			used_issues[key] = true
			used_voices[vid] = true
			ent["source"] = "check"
			ent["issue_key"] = key
			if structure_early and key == "structure":
				ent["thought_bonus"] = "breath_punctuation"
			entries.append(ent)

	# fill remaining slots with next-step tips (good drafts still get 2-4 remarks)
	for key in TIP_ORDER:
		if entries.size() >= target:
			break
		if used_issues.has(str(key)):
			continue
		var ent2: Dictionary = _pool_entry(pool, str(key), variant + 1)
		if ent2.is_empty():
			continue
		used_issues[str(key)] = true
		ent2["source"] = "tip"
		ent2["issue_key"] = str(key)
		entries.append(ent2)

	while entries.size() > 4:
		entries.pop_back()
	while entries.size() < 2:
		var ent3: Dictionary = _pool_entry(pool, "default", variant)
		if ent3.is_empty():
			break
		ent3["source"] = "tip"
		ent3["issue_key"] = "default"
		entries.append(ent3)
	return entries


## Collect failed/weak Grader checks and direct text signals into priority-sorted issue keys.
static func _detect_issues(text: String, words: int, sub_id: String, mode: String, keywords: Array, structure_early: bool = false) -> Array:
	var cand: Dictionary = {}
	var lower: String = text.to_lower()
	var paras: int = 0
	for chunk in text.split("\n"):
		if chunk.strip_edges() != "":
			paras += 1
	var transitions: int = KQGrader.count_matches(lower, TRANSITION_WORDS)

	if words < 100:
		_consider(cand, "word_count", 0 if words < 20 else (1 if words < 60 else 2))
	if structure_early:
		if words >= 8 and paras < 2:
			_consider(cand, "structure", 0 if words >= 12 else 1)
	elif words >= 25 and paras < 2:
		_consider(cand, "structure", 1 if words >= 50 else 2)
	if words >= 20 and transitions == 0:
		_consider(cand, "causal", 2)
	elif words >= 45 and transitions == 1:
		_consider(cand, "causal", 3)

	# ALL CAPS / shouting -> composure
	var letters: int = 0
	var uppers: int = 0
	for i in range(text.length()):
		var ch: String = text.substr(i, 1)
		if ch >= "A" and ch <= "Z":
			letters += 1
			uppers += 1
		elif ch >= "a" and ch <= "z":
			letters += 1
	if letters >= 12 and float(uppers) / float(letters) >= 0.65:
		_consider(cand, "tone", 0)

	# overly long sentence -> composure
	for s in KQGrader.split_sentences(text):
		if KQGrader.word_count(str(s)) > 38:
			_consider(cand, "long_sentence", 2)
			break

	# unchanged grader checks
	var ctx: Dictionary = {"keywords": keywords, "title": "", "mode": mode}
	var res: Dictionary = KQGrader.grade(sub_id, mode, text, ctx)
	for c in _as_array(res.get("checks", [])):
		if typeof(c) != TYPE_DICTIONARY:
			continue
		var frac: float = float(c.get("frac", 1.0))
		if frac >= 0.58:
			continue
		var zh: String = str(c.get("zh", c.get("label", "")))
		if not CHECK_KEYS.has(zh):
			continue
		_consider(cand, str(CHECK_KEYS[zh]), 1 if frac < 0.35 else 2)
	if _as_array(res.get("warnings", [])).has("tone"):
		_consider(cand, "tone", 0)

	var out: Array = []
	for k in cand.keys():
		out.append({"key": str(k), "priority": int(cand[k])})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var pa: int = int(a.get("priority", 9))
		var pb: int = int(b.get("priority", 9))
		if pa != pb:
			return pa < pb
		return str(a.get("key", "")) < str(b.get("key", ""))
	)
	return out


static func _consider(cand: Dictionary, key: String, priority: int) -> void:
	if key == "":
		return
	if not cand.has(key) or priority < int(cand[key]):
		cand[key] = priority


static func _pool_entry(pool: Dictionary, key: String, variant: int) -> Dictionary:
	var raw = pool.get(key, null)
	if typeof(raw) != TYPE_DICTIONARY:
		raw = pool.get("default", {})
	if typeof(raw) != TYPE_DICTIONARY:
		return {}
	var lines: Array = _as_array(raw.get("lines", []))
	if lines.is_empty() and key != "default":
		var fallback = pool.get("default", {})
		if typeof(fallback) == TYPE_DICTIONARY:
			raw = fallback
			lines = _as_array(raw.get("lines", []))
	if lines.is_empty():
		return {}
	var idx: int = absi(hash(key + "|" + str(variant))) % lines.size()
	var vid: String = str(raw.get("voice", "evidence"))
	if not VOICE_NAMES.has(vid):
		vid = "evidence"
	return {
		"voice": vid, "voice_name": str(VOICE_NAMES[vid]),
		"text": str(lines[idx]), "source": "tip", "issue_key": key,
		"clue_id": "", "clue_title": "", "clue_key": "", "clue_kind": "",
	}


static func _as_array(v) -> Array:
	return v if typeof(v) == TYPE_ARRAY else []


static func _clip(text: String, max_len: int) -> String:
	var t: String = text.strip_edges()
	if t.length() <= max_len:
		return t
	return t.substr(0, max_len - 1) + "…"