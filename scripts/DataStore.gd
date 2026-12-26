extends Node
## Global data store (autoload). Loads extracted JSON once; keeps all 20,274 posts.

var game: Dictionary = {}
var real: Dictionary = {}
var real_items: Array = []
var real_meta: Dictionary = {}
var subs: Dictionary = {}
var crpg: Dictionary = {}
var rpg_content: Dictionary = {}
var sub_order: Array = ["askhistorians", "neutralpolitics", "amitheasshole", "explainlikeimfive", "historymemes"]
var load_error: String = ""

func _ready() -> void:
	load_all()

func load_all() -> void:
	var gp := "res://data/game_data.json"
	if not FileAccess.file_exists(gp):
		load_error = "Missing " + gp
		push_error(load_error)
		return
	var gt := FileAccess.get_file_as_string(gp)
	var gj = JSON.parse_string(gt)
	if typeof(gj) != TYPE_DICTIONARY:
		load_error = "Invalid game_data.json"
		push_error(load_error)
		return
	game = gj
	subs = game.get("subs", {})
	var rp := "res://data/real_data.json"
	if FileAccess.file_exists(rp):
		var rt := FileAccess.get_file_as_string(rp)
		var rj = JSON.parse_string(rt)
		if typeof(rj) == TYPE_DICTIONARY:
			real = rj
			real_items = real.get("items", [])
			real_meta = real.get("meta", {})
		else:
			load_error = "Invalid real_data.json"
			push_error(load_error)
	var cp := "res://data/crpg_data.json"
	if FileAccess.file_exists(cp):
		var ct := FileAccess.get_file_as_string(cp)
		var cj = JSON.parse_string(ct)
		if typeof(cj) == TYPE_DICTIONARY:
			crpg = cj
		else:
			load_error = "Invalid crpg_data.json"
			push_error(load_error)
	var rcp := "res://data/rpg_content.json"
	if FileAccess.file_exists(rcp):
		var rct := FileAccess.get_file_as_string(rcp)
		var rcj = JSON.parse_string(rct)
		if typeof(rcj) == TYPE_DICTIONARY:
			rpg_content = rcj
		else:
			load_error = "Invalid rpg_content.json"
			push_error(load_error)

# ---------------------------------------------------------------- v4 RPG content (R09: voices + dialog lines)
func rpg_voices() -> Dictionary:
	return rpg_content.get("voices", {})

func rpg_voice(vid: String) -> Dictionary:
	return rpg_voices().get(vid, {})

## Lines for the inner-voice column during a scholar dialogue: state = available/active/locked/ready/claimed.
func rpg_dialog_voices(npc_id: String, state: String) -> Array:
	var dlg: Dictionary = rpg_content.get("dialog", {})
	var per: Dictionary = dlg.get(npc_id, {})
	if per.has(state) and per[state] is Array:
		return per[state]
	if per.has("available") and per["available"] is Array:
		return per["available"]
	return []

func crpg_npcs() -> Array:
	return crpg.get("npcs", [])

func crpg_world() -> Dictionary:
	return crpg.get("world", {})

func crpg_rewards() -> Dictionary:
	return crpg.get("rewards", {})

func crpg_hud() -> Dictionary:
	return crpg.get("hud", {})

func crpg_tutorial() -> Dictionary:
	return crpg.get("tutorial", {})

func crpg_npc_by_stage(stage_id: String) -> Dictionary:
	for n in crpg_npcs():
		if str(n.get("stage", "")) == stage_id:
			return n
	return {}

func crpg_npc(id: String) -> Dictionary:
	for n in crpg_npcs():
		if str(n.get("id", "")) == id:
			return n
	return {}

func config() -> Dictionary:
	return game.get("config", {})

func posts() -> Array:
	return game.get("posts", [])

func task_pool() -> Array:
	return game.get("task_pool", [])

func badges() -> Array:
	return game.get("badges", [])

func campaign() -> Array:
	return game.get("campaign", [])

func tutorial() -> Dictionary:
	return game.get("tutorial", {})

func authors() -> Dictionary:
	return game.get("authors", {})

func anad_ref() -> Dictionary:
	return game.get("ANAD_REF", {})

func upgrade_pool() -> Dictionary:
	return game.get("UPGRADE_POOL", {})

func get_post(id: String) -> Dictionary:
	for p in posts():
		if str(p.get("id", "")) == id:
			return p
	return {}

func get_task(id: String) -> Dictionary:
	for t in task_pool():
		if str(t.get("id", "")) == id:
			return t
	return {}

func get_badge(id: String) -> Dictionary:
	for b in badges():
		if str(b.get("id", "")) == id:
			return b
	return {}

func get_sub(id: String) -> Dictionary:
	return subs.get(id, {})

func get_stage(id: String) -> Dictionary:
	for s in campaign():
		if str(s.get("id", "")) == id:
			return s
	return {}

func real_source_list() -> Array:
	var out := []
	for k in ["All", "Reddit", "Bluesky"]:
		out.append(k)
	return out

func topic_order() -> Array:
	var meta: Dictionary = real_meta
	return meta.get("topicOrder", [])

func avatar_path(key: String) -> String:
	var avatars: Dictionary = game.get("assets", {}).get("avatars", {})
	return "res://" + str(avatars.get(key, "assets/avatars/user_op.png"))