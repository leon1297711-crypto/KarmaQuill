extends RefCounted
class_name KQGrader
## Local, offline rubric grader — GDScript rewrite of the v1.5 local grading loop.

const SPELLING := {
	"recieve": "receive", "seperate": "separate", "definately": "definitely", "definetly": "definitely",
	"goverment": "government", "enviroment": "environment", "occured": "occurred", "occurance": "occurrence",
	"untill": "until", "becuase": "because", "becasue": "because", "thier": "their", "teh": "the",
	"alot": "a lot", "dont": "don't", "cant": "can't", "wont": "won't", "doesnt": "doesn't", "isnt": "isn't",
	"wasnt": "wasn't", "didnt": "didn't", "couldnt": "couldn't", "shouldnt": "shouldn't", "wouldnt": "wouldn't",
	"begining": "beginning", "beleive": "believe", "calender": "calendar", "embarass": "embarrass",
	"neccessary": "necessary", "noticable": "noticeable", "publically": "publicly", "reccomend": "recommend",
	"tommorow": "tomorrow", "wierd": "weird", "acheive": "achieve", "arguement": "argument", "concious": "conscious"
}

const INSULTS := ["idiot", "moron", "stupid", "shut up", "loser", "clown", "scumbag", "braindead", "delusional", "pathetic", "traitor", "sheeple", "disgusting", "fool"]
const LONG_WORDS_AVOID := ["utilize", "utilise", "methodology", "paradigm", "subsequently", "notwithstanding", "leverage", "aforementioned", "pursuant"]

static func grade(sub_id: String, mode: String, text: String, ctx: Dictionary) -> Dictionary:
	var raw_text: String = text.strip_edges()
	var lower: String = raw_text.to_lower()
	var words: int = word_count(raw_text)
	var sentences: Array = split_sentences(raw_text)
	var n_sent: int = maxi(1, sentences.size())
	var avg_sent: float = float(words) / float(n_sent)
	var sub: Dictionary = DataStore.get_sub(sub_id)
	var rubric: String = str(sub.get("rubric", "general"))
	var keywords: Array = ctx.get("keywords", [])
	if keywords.is_empty():
		keywords = sub.get("focus", [])
	var warnings: Array = []
	var checks: Array = []
	var issues: Array = []

	# ---------- generic checks ----------
	var length_frac: float = clampf(float(words) / 100.0, 0.0, 1.0)
	checks.append({"label": "Length", "zh": "Length", "frac": length_frac, "note": ("%d words — reaches the 100-word goal." % words) if words >= 100 else ("%d words — add about %d more to reach 100+." % [words, 100 - words])})
	if words < 100:
		issues.append({"type": "rubric", "excerpt": "Word goal: %d / 100" % words, "suggestion": "Expand your answer by another %d words with one more concrete detail or example." % (100 - words), "explanation": "Stage goal is 100+ words; 100–130 words is the sweet spot."})

	var dev_frac: float = clampf(float(sentences.size()) / 5.0, 0.15, 1.0)
	checks.append({"label": "Development", "zh": "Development", "frac": dev_frac, "note": "%d sentences — aim for at least 5 developed sentences." % sentences.size()})
	var paras: int = 0
	for chunk in raw_text.split("\n"):
		if chunk.strip_edges() != "":
			paras += 1
	var transitions: int = count_matches(lower, ["however", "because", "therefore", "for example", "first", "finally", "according to", "on the other hand", "as a result", "in addition"])
	var struct_frac: float = clampf((float(paras) * 0.45) + (float(mini(transitions, 3)) / 3.0) * 0.55, 0.15, 1.0)
	checks.append({"label": "Structure", "zh": "Structure", "frac": struct_frac, "note": "%d paragraph(s), %d linking phrase(s) — use paragraphs and connectives." % [paras, transitions]})
	if paras < 2 and words >= 60:
		issues.append({"type": "structure", "excerpt": "Single long paragraph", "suggestion": "Split into 2–3 paragraphs: claim, evidence, then why it matters.", "explanation": "Paragraphs make the layers of your argument clearer."})

	var unique_ratio: float = vocab_ratio(raw_text)
	var vocab_frac: float = clampf((unique_ratio - 0.24) / 0.22, 0.2, 1.0) if words > 10 else 0.2
	checks.append({"label": "Word choice", "zh": "Word choice", "frac": vocab_frac, "note": "Vocabulary variety %.0f%% — vary repeated words." % (unique_ratio * 100.0)})

	# mechanics: spelling + capitalisation + ending punctuation + long sentence
	var spell_hits: Array = []
	for wrong in SPELLING.keys():
		if _word_in(lower, str(wrong)):
			spell_hits.append(wrong)
	for wh in spell_hits:
		issues.append({"type": "spelling", "excerpt": str(wh), "suggestion": str(SPELLING[wh]), "explanation": "Spelling: %s → %s" % [wh, SPELLING[wh]]})
	var mech_frac: float = 1.0 - minf(float(spell_hits.size()) * 0.25, 0.75)
	if raw_text != "" and not _starts_upper(raw_text):
		mech_frac -= 0.15
		issues.append({"type": "punctuation", "excerpt": raw_text.substr(0, mini(36, raw_text.length())), "suggestion": "Start with a capital letter.", "explanation": "Start the reply with a capital letter."})
	if raw_text != "" and not _ends_punct(raw_text):
		mech_frac -= 0.15
		issues.append({"type": "punctuation", "excerpt": raw_text.right(36), "suggestion": "End the reply with a full stop (or ? / !).", "explanation": "End the reply with punctuation."})
	var long_hit: String = ""
	for s in sentences:
		if word_count(str(s)) > 38:
			long_hit = str(s)
			break
	if long_hit != "":
		mech_frac -= 0.15
		issues.append({"type": "structure", "excerpt": _clip(long_hit, 80), "suggestion": "Split this sentence in two — it runs past 38 words.", "explanation": "Split the long sentence in two — it reads more clearly."})
	mech_frac = clampf(mech_frac, 0.1, 1.0)
	checks.append({"label": "Mechanics", "zh": "Mechanics", "frac": mech_frac, "note": "%d spelling hit(s); %s" % [spell_hits.size(), "capitals and ending punctuation look clean." if spell_hits.is_empty() and mech_frac >= 0.95 else "check the flagged fixes below."]})

	# ---------- rubric-specific checks ----------
	var rubric_checks: Array = []
	match rubric:
		"history":
			var dates: int = count_regex(lower, r"\b(1[0-9]{3}|[1-9][0-9]{2}|[0-9]{1,2}th|century|centuries|bc|bce|ad|ce)\b")
			rubric_checks.append(_chk("Dates & period terms", "Dates & period", clampf(float(dates) / 2.0, 0.0, 1.0), "%d period/date marker(s)." % dates))
			var causal: int = count_matches(lower, ["because", "as a result", "therefore", "led to", "due to", "driven by", "caused", "so that", "since"])
			rubric_checks.append(_chk("Causal links", "Causal links", clampf(float(causal) / 2.0, 0.0, 1.0), "%d causal link(s) — explain why, not just what." % causal))
			var src: int = count_matches(lower, ["according to", "source", "evidence", "record", "chronicle", "court rolls", "archive", "historian", "further reading", "primary account", "documents"])
			rubric_checks.append(_chk("Evidence / source-style ending", "Evidence & sources", clampf(float(src) / 2.0, 0.0, 1.0), "%d evidence/source marker(s)." % src))
			var kw_hits: int = keyword_hits(lower, keywords)
			rubric_checks.append(_chk("Question focus", "Question focus", clampf(float(kw_hits) / 3.0, 0.0, 1.0), "%d topic keyword(s) from the thread." % kw_hits))
			var avoid_n: int = count_matches(lower, ["nowadays", "today's society", "back in the day", "everyone knows", "obviously"])
			rubric_checks.append(_chk("No presentism", "No presentism", 1.0 if avoid_n == 0 else 0.4, "No presentism flags." if avoid_n == 0 else "%d modern-judgement phrase(s) found." % avoid_n))
		"politics":
			var concede: int = count_matches(lower, ["admittedly", "however", "on the other hand", "critics argue", "supporters", "opponents", "there is a case", "granted"])
			rubric_checks.append(_chk("Concession & balance", "Concession & balance", clampf(float(concede) / 2.0, 0.0, 1.0), "%d balancing/concession phrase(s)." % concede))
			var evidence: int = count_regex(lower, r"\b\d+(?:\.\d+)?\s?(%|percent|million|billion|years|studies|states|countries)") + count_matches(lower, ["evidence", "data", "study", "research", "source", "for example"])
			rubric_checks.append(_chk("Evidence for claims", "Evidence for claims", clampf(float(evidence) / 2.0, 0.0, 1.0), "%d evidence marker(s)." % evidence))
			var cond: int = count_matches(lower, [" if ", "unless", "were ", "would ", "could "])
			rubric_checks.append(_chk("Conditional reasoning", "Conditional reasoning", clampf(float(cond) / 2.0, 0.0, 1.0), "%d conditional phrase(s)." % cond))
			var kw_hits: int = keyword_hits(lower, keywords)
			rubric_checks.append(_chk("Policy focus", "Policy focus", clampf(float(kw_hits) / 3.0, 0.0, 1.0), "%d topic keyword(s)." % kw_hits))
			var bad_tone: int = count_insults(lower)
			rubric_checks.append(_chk("Civil tone", "Civil tone", 1.0 if bad_tone == 0 else 0.2, "Civil tone — no personal attacks." if bad_tone == 0 else "%d insulting phrase(s) — remove them." % bad_tone))
			if bad_tone > 0:
				warnings.append("tone")
		"aita":
			var verdict_ok: int = count_regex(lower, r"\b(nta|yta|esh|nah)\b")
			rubric_checks.append(_chk("Clear verdict", "Clear verdict", 1.0 if verdict_ok > 0 else 0.15, "Verdict named (NTA/YTA/ESH/NAH)." if verdict_ok > 0 else "Name a verdict: NTA / YTA / ESH / NAH."))
			var timec: int = count_matches(lower, ["then", "later", "that night", "the next", "after", "when", "so i", "a few", "eventually", "the following"])
			rubric_checks.append(_chk("Timeline connectives", "Timeline", clampf(float(timec) / 3.0, 0.0, 1.0), "%d time connective(s)." % timec))
			var pastc: int = count_regex(lower, r"\b(was|were|had|did|said|told|went|got|felt|asked|called|refused|decided)\b")
			rubric_checks.append(_chk("Past-tense storytelling", "Past-tense story", clampf(float(pastc) / 4.0, 0.0, 1.0), "%d past-tense verb(s)." % pastc))
			var empath: int = count_matches(lower, ["feel", "felt", "understand", "boundary", "respect", "fair", "hurt", "upset", "apologize", "perspective"])
			rubric_checks.append(_chk("Empathy & boundaries", "Empathy & boundaries", clampf(float(empath) / 2.0, 0.0, 1.0), "%d empathy/boundary phrase(s)." % empath))
			var kw_hits: int = keyword_hits(lower, keywords)
			rubric_checks.append(_chk("Conflict detail", "Conflict detail", clampf(float(kw_hits) / 3.0, 0.0, 1.0), "%d detail keyword(s)." % kw_hits))
		"eli5":
			var short_ok: float = 1.0 if avg_sent <= 18.0 else clampf(1.0 - (avg_sent - 18.0) / 20.0, 0.2, 0.95)
			rubric_checks.append(_chk("Short sentences", "Short sentences", short_ok, "Average %.1f words/sentence — keep it under 18." % avg_sent))
			var analogy: int = count_matches(lower, ["imagine", "like ", "think of", "picture", "similar to", "as if", "it's basically"])
			rubric_checks.append(_chk("Everyday analogy", "Everyday analogy", clampf(float(analogy) / 1.0, 0.0, 1.0), "Analogy found." if analogy > 0 else "Add an analogy: Imagine… / Think of it like…"))
			var jargon: int = count_matches(lower, LONG_WORDS_AVOID)
			rubric_checks.append(_chk("Plain language", "Plain language", 1.0 if jargon == 0 else 0.35, "Jargon-free." if jargon == 0 else "%d jargon word(s) — swap for plain words." % jargon))
			var seq: int = count_matches(lower, ["first", "next", "then", "finally", "step", "start with", "after that"])
			rubric_checks.append(_chk("Clear sequence", "Clear sequence", clampf(float(seq) / 2.0, 0.0, 1.0), "%d sequence marker(s)." % seq))
			var recap: int = count_matches(lower, ["in short", "basically", "that's why", "so ", "the point is", "remember", "means that"])
			rubric_checks.append(_chk("One-line recap", "One-line recap", clampf(float(recap) / 2.0, 0.0, 1.0), "%d recap phrase(s)." % recap))
		"meme":
			var title_len: int = raw_text.length()
			var is_title: bool = mode.to_lower().contains("title") or mode.to_lower().contains("caption")
			var len_frac: float = 1.0 if (not is_title or title_len <= 90) else clampf(1.0 - float(title_len - 90) / 120.0, 0.15, 0.9)
			rubric_checks.append(_chk("Short & punchy", "Short & punchy", len_frac, "%d characters%s." % [title_len, " — under the 90-char title limit." if title_len <= 90 else " — trim toward 90 characters."]))
			var hook: int = count_matches(lower, ["when ", "pov", "nobody", "vs", "me when", ":", "hello", "bonjour"])
			rubric_checks.append(_chk("Internet-natural hook", "Internet hook", clampf(float(hook) / 1.0, 0.0, 1.0), "Hook pattern found." if hook > 0 else "Try When / POV / Nobody / vs."))
			var history_hook: int = count_regex(lower, r"\b(1[0-9]{3}|[1-9][0-9]{2}|rome|roman|napoleon|voltaire|bastille|tax|empire|war|king|border)\b") + keyword_hits(lower, keywords)
			rubric_checks.append(_chk("Real history hook", "Real history hook", clampf(float(history_hook) / 2.0, 0.0, 1.0), "%d history anchor(s)." % history_hook))
			var punch: int = 1 if sentences.size() <= 3 else clampf(3.0 / float(sentences.size()), 0.25, 1.0)
			rubric_checks.append(_chk("Punchline economy", "Punchline economy", punch, "%d sentence(s)." % sentences.size()))
			var bad_tone: int = count_insults(lower) + count_matches(lower, ["hate", "slur", "kill", "worthless", "cringe"])
			rubric_checks.append(_chk("Dark, not cruel", "Dark, not cruel", 1.0 if bad_tone == 0 else 0.2, "Tone stays playful." if bad_tone == 0 else "%d edge/insult phrase(s)." % bad_tone))
			if bad_tone > 0:
				warnings.append("tone")
		_:
			var thesis: int = count_matches(lower, ["i argue", "i think", "in my view", "the answer", "i believe", "should", "must"])
			rubric_checks.append(_chk("Clear position", "Clear position", clampf(float(thesis) / 1.0, 0.0, 1.0), "Position stated." if thesis > 0 else "State your position in the first sentence."))
			var reason: int = count_matches(lower, ["because", "since", "so that", "as a result", "therefore", "which means"])
			rubric_checks.append(_chk("Reasons", "Reasons", clampf(float(reason) / 2.0, 0.0, 1.0), "%d reason marker(s)." % reason))
			var example: int = count_matches(lower, ["for example", "for instance", "such as", "take ", "imagine"])
			rubric_checks.append(_chk("Examples", "Examples", clampf(float(example) / 1.0, 0.0, 1.0), "Example found." if example > 0 else "Add one concrete example."))
			var closing: int = count_matches(lower, ["in short", "to sum", "ultimately", "in the end", "so ", "therefore", "overall"])
			rubric_checks.append(_chk("Closing", "Closing", clampf(float(closing) / 1.0, 0.0, 1.0), "Closing found." if closing > 0 else "End with a one-line takeaway."))
			var kw_hits: int = keyword_hits(lower, keywords)
			rubric_checks.append(_chk("Thread focus", "Thread focus", clampf(float(kw_hits) / 3.0, 0.0, 1.0), "%d topic keyword(s)." % kw_hits))

	for rc in rubric_checks:
		checks.append(rc)
		if float(rc["frac"]) < 0.5:
			issues.append({"type": "rubric", "excerpt": str(rc["label"]), "suggestion": str(rc["note"]), "explanation": "Grading point missed: " + str(rc["label"]) + "."})

	# warn about jargon / avoid words for every rubric
	var sub_avoid: Array = sub.get("avoid", [])
	for av in sub_avoid:
		var avs := str(av).to_lower()
		if avs.length() >= 4 and lower.find(avs) >= 0 and not _has_issue_excerpt(issues, str(av)):
			if rubric != "politics" and rubric != "meme":
				issues.append({"type": "vocab", "excerpt": str(av), "suggestion": "Avoid “%s” — try a more precise, natural alternative." % str(av), "explanation": "This expression is not natural in this community."})
	if count_matches(lower, ["very ", "really ", "a lot of"]) >= 3:
		issues.append({"type": "vocab", "excerpt": "very / really / a lot of", "suggestion": "Replace vague intensifiers with a precise verb or detail.", "explanation": "Cut very/really; reach for a more specific description."})
	var words_seen: Dictionary = {}
	for w in regex_all(raw_text.to_lower(), r"[a-z][a-z'\-]+"):
		words_seen[w] = int(words_seen.get(w, 0)) + 1
	for w in words_seen.keys():
		if int(words_seen[w]) >= 5 and not w in ["the", "and", "that", "this", "with", "have", "for", "not", "are", "was", "were", "but"]:
			issues.append({"type": "vocab", "excerpt": str(w), "suggestion": "“%s” appears %d times — vary it or cut one." % [str(w), int(words_seen[w])], "explanation": "The same word repeats too often."})
			break

	# ---------- score ----------
	var total: float = 0.0
	for c in checks:
		total += float(c["frac"])
	var avg: float = total / float(maxi(1, checks.size()))
	var score_f: float = clampf(round(avg * 100.0), 8.0, 99.0)
	var score: int = int(score_f)
	# low word count cap so a tiny answer cannot score high
	if words < 25:
		score = mini(score, 25)
	elif words < 60:
		score = mini(score, 62)

	var strengths: Array = []
	for c in checks:
		if float(c["frac"]) >= 0.72:
			strengths.append("%s: %s" % [str(c["label"]), str(c["note"])])
	if strengths.is_empty():
		strengths.append("You put a draft on the page — now build it out with one concrete detail and one reason.")

	var upgrades: Array = pick_upgrades(rubric, lower, 3)
	var revision: String = revise_text(raw_text)
	var grade_label: String = "Needs a revision"
	if score >= 90:
		grade_label = "Front-page worthy"
	elif score >= 80:
		grade_label = "Strong reply"
	elif score >= 70:
		grade_label = "Solid reply"
	elif score < 55:
		grade_label = "Rough draft"

	var karma: int = 2 + int(round(float(score) / 6.0))
	if score >= 85:
		karma += 4
	if words >= 100:
		karma += 1
	if not warnings.is_empty():
		karma = maxi(1, karma - 2)
	var xp: int = 10 + int(round(float(score) * 0.6))
	var coins: int = 2 + int(score / 25.0)
	return {
		"score": score,
		"grade_label": grade_label,
		"word_count": words,
		"sentence_count": sentences.size(),
		"avg_sentence": snappedf(avg_sent, 0.1),
		"checks": checks,
		"rubric_checks": rubric_checks,
		"strengths": strengths,
		"issues": issues,
		"upgrades": upgrades,
		"revision": revision,
		"karma": karma,
		"xp": xp,
		"coins": coins,
		"rubric": rubric,
		"warnings": warnings,
		"modWarning": not warnings.is_empty()
	}

# ---------------- helpers ----------------
static func _chk(label: String, zh: String, frac: float, note: String) -> Dictionary:
	return {"label": label, "zh": zh, "frac": clampf(frac, 0.0, 1.0), "note": note}

static func word_count(text: String) -> int:
	return regex_all(text, r"[A-Za-z0-9'’\-]+").size()

static func split_sentences(text: String) -> Array:
	var out: Array = []
	var parts: Array = regex_all(text, r"[^.!?\n]+[.!?]?")
	for p in parts:
		var s: String = str(p).strip_edges()
		if s != "":
			out.append(s)
	if out.is_empty() and text.strip_edges() != "":
		out.append(text.strip_edges())
	return out

static func regex_all(text: String, pattern: String) -> Array:
	var out: Array = []
	var rx := RegEx.new()
	if rx.compile(pattern) != OK:
		return out
	var pos: int = 0
	while pos < text.length():
		var m: RegExMatch = rx.search(text, pos)
		if m == null:
			break
		out.append(m.get_string())
		var new_pos: int = m.get_end()
		if new_pos <= pos:
			new_pos = pos + 1
		pos = new_pos
	return out

static func count_regex(text: String, pattern: String) -> int:
	return regex_all(text, pattern).size()

static func count_matches(lower: String, needles: Array) -> int:
	var n: int = 0
	for k in needles:
		if lower.find(str(k)) >= 0:
			n += 1
	return n

static func count_insults(lower: String) -> int:
	var n: int = 0
	for k in INSULTS:
		if _word_in(lower, str(k)):
			n += 1
	return n

static func keyword_hits(lower: String, keywords: Array) -> int:
	var n: int = 0
	for k in keywords:
		var ks: String = str(k).to_lower()
		if ks.length() >= 3 and lower.find(ks) >= 0:
			n += 1
	return n

static func _word_in(lower: String, word: String) -> bool:
	var rx := RegEx.new()
	if rx.compile(r"\b" + word + r"\b") != OK:
		return false
	return rx.search(lower) != null

static func _starts_upper(text: String) -> bool:
	for i in range(mini(12, text.length())):
		var c: String = text.substr(i, 1)
		if c.to_lower() != c.to_upper():
			return c == c.to_upper()
	return true

static func _ends_punct(text: String) -> bool:
	var t: String = text.rstrip(" \t\r\n\"”’')")
	if t == "":
		return false
	var c: String = t.right(1)
	return c in [".", "!", "?", "…", "\"", "”", ")", "'"]

static func vocab_ratio(text: String) -> float:
	var arr: Array = regex_all(text.to_lower(), r"[a-z][a-z'\-]+")
	if arr.is_empty():
		return 0.0
	var uniq: Dictionary = {}
	for a in arr:
		uniq[a] = true
	return float(uniq.size()) / float(arr.size())

static func _clip(text: String, max_len: int) -> String:
	if text.length() <= max_len:
		return text
	return text.substr(0, max_len - 1) + "…"

static func _has_issue_excerpt(issues: Array, ex: String) -> bool:
	var e: String = ex.to_lower()
	for it in issues:
		if str(it.get("excerpt", "")).to_lower().find(e) >= 0:
			return true
	return false

static func pick_upgrades(rubric: String, lower: String, count: int) -> Array:
	var pool: Dictionary = DataStore.upgrade_pool()
	var arr: Array = pool.get(rubric, pool.get("general", []))
	var picked: Array = []
	for it in arr:
		var ph: String = str(it.get("phrase", ""))
		if ph == "":
			continue
		if lower.find(ph.to_lower().replace("…", "")) >= 0:
			continue
		picked.append(it)
		if picked.size() >= count:
			break
	if picked.size() < count:
		for it in pool.get("general", []):
			if picked.size() >= count:
				break
			if not picked.has(it):
				picked.append(it)
	return picked

static func revise_text(text: String) -> String:
	var out: String = text.strip_edges()
	if out == "":
		return ""
	for wrong in SPELLING.keys():
		var rx := RegEx.new()
		if rx.compile(r"(?i)\b" + str(wrong) + r"\b") == OK:
			out = rx.sub(out, str(SPELLING[wrong]), true)
	if out != "" and not _starts_upper(out):
		out = out.substr(0, 1).to_upper() + out.substr(1)
	if out != "" and not _ends_punct(out):
		out += "."
	return out

static func anad_percentile(kind: String, value: float) -> float:
	var ref: Dictionary = DataStore.anad_ref()
	var arr: Array = ref.get(kind, [])
	if arr.is_empty():
		return 0.0
	var below: int = 0
	for x in arr:
		if value >= float(x):
			below += 1
	return clampf(float(below) / float(arr.size()) * 100.0, 1.0, 99.0)