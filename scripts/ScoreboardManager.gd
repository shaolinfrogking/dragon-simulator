class_name ScoreboardManager
extends RefCounted

const SAVE_PATH := "user://scoreboard_v9.cfg"
const LS_KEY := "dragon_sim_v9_scores"
const LEGACY_LS_KEY := "dragon_sim_v7_scores"
const MAX_ENTRIES := 5

const CITY_ORDER := ["london", "newyork", "tokyo", "dubai", "reykjavik"]

const CITY_LABELS := {
	"london": "LONDON",
	"newyork": "NEW YORK",
	"tokyo": "TOKYO",
	"dubai": "DUBAI",
	"reykjavik": "REYKJAVIK",
}

const STAGE_PASSWORDS := {
	"IRONFALL": { "zone_id": "newyork", "stage": 1, "city": "NEW YORK", "flame_id": "hellfire" },
	"STEELBAY": { "zone_id": "tokyo", "stage": 2, "city": "TOKYO", "flame_id": "elder" },
	"NEONASH": { "zone_id": "dubai", "stage": 3, "city": "DUBAI", "flame_id": "solar" },
	"SUNSPIRE": { "zone_id": "reykjavik", "stage": 4, "city": "REYKJAVIK", "flame_id": "aurora" },
}

const UNLOCK_PASSWORD_BY_BEATEN := {
	"london": { "code": "IRONFALL", "next_city": "NEW YORK" },
	"newyork": { "code": "STEELBAY", "next_city": "TOKYO" },
	"tokyo": { "code": "NEONASH", "next_city": "DUBAI" },
	"dubai": { "code": "SUNSPIRE", "next_city": "REYKJAVIK" },
}

const PAR_TIMES := {
	"london": { "gold": 105.0, "silver": 150.0, "bronze": 210.0 },
	"newyork": { "gold": 115.0, "silver": 165.0, "bronze": 225.0 },
	"tokyo": { "gold": 110.0, "silver": 160.0, "bronze": 220.0 },
	"dubai": { "gold": 115.0, "silver": 165.0, "bronze": 225.0 },
	"reykjavik": { "gold": 110.0, "silver": 160.0, "bronze": 220.0 },
}

const FLAME_SKINS := [
	{
		"id": "classic",
		"name": "DRAGON FIRE",
		"req": 0,
		"core": Color(1.0, 0.86, 0.42),
		"mid": Color(0.98, 0.36, 0.04),
		"tip": Color(0.48, 0.07, 0.01),
	},
	{
		"id": "hellfire",
		"name": "BLUE HELLFIRE",
		"req": 1,
		"core": Color(0.84, 0.96, 1.0),
		"mid": Color(0.16, 0.62, 1.0),
		"tip": Color(0.06, 0.14, 0.52),
	},
	{
		"id": "elder",
		"name": "ELDER VIOLET",
		"req": 2,
		"core": Color(1.0, 0.82, 1.0),
		"mid": Color(0.76, 0.24, 0.98),
		"tip": Color(0.28, 0.04, 0.44),
	},
	{
		"id": "solar",
		"name": "SOLAR GOLD",
		"req": 3,
		"core": Color(1.0, 0.98, 0.78),
		"mid": Color(1.0, 0.76, 0.14),
		"tip": Color(0.72, 0.32, 0.02),
	},
	{
		"id": "aurora",
		"name": "AURORA FLAME",
		"req": 4,
		"core": Color(0.80, 1.0, 0.94),
		"mid": Color(0.14, 0.92, 0.62),
		"tip": Color(0.06, 0.28, 0.48),
	},
]

var _scores: Dictionary = { "london": [], "newyork": [], "tokyo": [], "dubai": [], "reykjavik": [] }
var _best_score: Dictionary = { "london": 0, "newyork": 0, "tokyo": 0, "dubai": 0, "reykjavik": 0 }
var _best_stars: Dictionary = { "london": 0, "newyork": 0, "tokyo": 0, "dubai": 0, "reykjavik": 0 }
var _best_combo: Dictionary = { "london": 0, "newyork": 0, "tokyo": 0, "dubai": 0, "reykjavik": 0 }
var selected_flame: String = "classic"
var password_stage_unlocked: int = 0

func _init() -> void:
	load_scores()

static func format_time(sec: float) -> String:
	var clamped := maxf(0.0, sec)
	var total_tenths := int(floor(clamped * 10.0))
	var tenths := total_tenths % 10
	var total_secs := total_tenths / 10
	var mins := total_secs / 60
	var secs := total_secs % 60
	return "%02d:%02d.%d" % [mins, secs, tenths]

static func get_next_zone(zone_id: String) -> String:
	var idx := CITY_ORDER.find(zone_id)
	if idx < 0 or idx >= CITY_ORDER.size() - 1:
		return "london"
	return CITY_ORDER[idx + 1]

static func get_city_label(zone_id: String) -> String:
	return String(CITY_LABELS.get(zone_id, "LONDON"))

static func get_password_for_beating(zone_id: String) -> Dictionary:
	return UNLOCK_PASSWORD_BY_BEATEN.get(zone_id, {})

static func resolve_password(raw_code: String) -> Dictionary:
	var cleaned := raw_code.strip_edges().to_upper().replace(" ", "").replace("-", "")
	if STAGE_PASSWORDS.has(cleaned):
		return STAGE_PASSWORDS[cleaned]
	return {}

func unlock_stage_via_password(stage_num: int, flame_id: String = "") -> void:
	if stage_num > password_stage_unlocked:
		password_stage_unlocked = mini(4, stage_num)
	if flame_id != "":
		selected_flame = flame_id
	save_scores()

func get_par(zone_id: String) -> Dictionary:
	return PAR_TIMES.get(zone_id, PAR_TIMES["london"])

func get_stars_for_time(zone_id: String, elapsed: float) -> int:
	var par := get_par(zone_id)
	if elapsed <= par["gold"]:
		return 3
	elif elapsed <= par["silver"]:
		return 2
	return 1

func get_medal(zone_id: String, elapsed: float) -> String:
	var par := get_par(zone_id)
	if elapsed <= par["gold"]:
		return "GOLD MEDAL"
	elif elapsed <= par["silver"]:
		return "SILVER MEDAL"
	elif elapsed <= par["bronze"]:
		return "BRONZE MEDAL"
	return "CITY CONQUERED"

func get_times(zone_id: String) -> Array:
	return _scores.get(zone_id, []).duplicate()

func get_best_time(zone_id: String) -> float:
	var arr: Array = _scores.get(zone_id, [])
	return float(arr[0]) if not arr.is_empty() else -1.0

func get_best_score(zone_id: String) -> int:
	return int(_best_score.get(zone_id, 0))

func get_best_stars(zone_id: String) -> int:
	return int(_best_stars.get(zone_id, 0))

func get_best_combo(zone_id: String) -> int:
	return int(_best_combo.get(zone_id, 0))

func get_conquered_count() -> int:
	var cnt := 0
	for zid in CITY_ORDER:
		if not (_scores.get(zid, []) as Array).is_empty():
			cnt += 1
	return cnt

func get_effective_flame_tier() -> int:
	return mini(4, maxi(get_conquered_count(), password_stage_unlocked))

func is_grand_conqueror() -> bool:
	return get_conquered_count() >= 5 or not (_scores.get("reykjavik", []) as Array).is_empty()

func get_total_campaign_score() -> int:
	var tot := 0
	for zid in CITY_ORDER:
		tot += int(_best_score.get(zid, 0))
	return tot

func get_total_campaign_time() -> float:
	var tot := 0.0
	for zid in CITY_ORDER:
		var bt := get_best_time(zid)
		if bt > 0.0:
			tot += bt
	return tot

func get_flame_skin_info(skin_id: String = "") -> Dictionary:
	var target := skin_id if skin_id != "" else selected_flame
	for s in FLAME_SKINS:
		if s["id"] == target:
			return s
	return FLAME_SKINS[0]

func cycle_flame_skin() -> Dictionary:
	var tier := get_effective_flame_tier()
	var unlocked: Array = []
	for s in FLAME_SKINS:
		if tier >= int(s["req"]):
			unlocked.append(s)
	if unlocked.is_empty():
		return FLAME_SKINS[0]
	var cur_idx := 0
	for i in unlocked.size():
		if unlocked[i]["id"] == selected_flame:
			cur_idx = i
			break
	var next_skin: Dictionary = unlocked[(cur_idx + 1) % unlocked.size()]
	selected_flame = next_skin["id"]
	save_scores()
	return next_skin

func record_run(zone_id: String, elapsed: float, score: int, max_combo: int) -> Dictionary:
	var prev_tier := get_effective_flame_tier()
	var prev_best := get_best_time(zone_id)
	var clean_t := snappedf(maxf(0.1, elapsed), 0.1)
	var arr: Array = _scores.get(zone_id, [])
	arr.append(clean_t)
	arr.sort()
	if arr.size() > MAX_ENTRIES:
		arr.resize(MAX_ENTRIES)
	_scores[zone_id] = arr

	var stars := get_stars_for_time(zone_id, clean_t)
	_best_stars[zone_id] = maxi(get_best_stars(zone_id), stars)
	_best_score[zone_id] = maxi(get_best_score(zone_id), score)
	_best_combo[zone_id] = maxi(get_best_combo(zone_id), max_combo)

	# Beating a city also unlocks at least the next stage's flame tier
	var city_idx := CITY_ORDER.find(zone_id)
	if city_idx >= 0 and city_idx < 4:
		password_stage_unlocked = maxi(password_stage_unlocked, city_idx + 1)
	save_scores()

	var new_tier := get_effective_flame_tier()
	var unlocked_flame := ""
	if new_tier > prev_tier:
		for s in FLAME_SKINS:
			if int(s["req"]) == new_tier:
				unlocked_flame = s["name"]
				selected_flame = s["id"]
				save_scores()

	var is_new_pb := (prev_best < 0.0) or (clean_t < prev_best)
	var pw_info := get_password_for_beating(zone_id)
	return {
		"is_new_pb": is_new_pb,
		"pb": float(arr[0]),
		"stars": stars,
		"medal": get_medal(zone_id, clean_t),
		"conquered_count": get_conquered_count(),
		"all_conquered": zone_id == "reykjavik" or get_conquered_count() >= 5,
		"unlocked_flame": unlocked_flame,
		"unlocked_password": String(pw_info.get("code", "")),
		"unlocked_next_city": String(pw_info.get("next_city", "")),
	}

func load_scores() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		for zid in CITY_ORDER:
			var arr = cfg.get_value("times", zid, [])
			if arr is Array:
				_scores[zid] = _sanitize_array(arr)
			_best_score[zid] = int(cfg.get_value("best_score", zid, 0))
			_best_stars[zid] = int(cfg.get_value("best_stars", zid, 0))
			_best_combo[zid] = int(cfg.get_value("best_combo", zid, 0))
		selected_flame = String(cfg.get_value("prefs", "flame", "classic"))
		password_stage_unlocked = int(cfg.get_value("prefs", "pw_stage", 0))

	if OS.has_feature("web"):
		var raw = JavaScriptBridge.eval("try { window.localStorage.getItem('" + LS_KEY + "') || window.localStorage.getItem('" + LEGACY_LS_KEY + "') || ''; } catch(e) { ''; }")
		if raw is String and raw.length() > 2:
			var parsed = JSON.parse_string(raw)
			if parsed is Dictionary:
				var t_src: Dictionary = parsed.get("times", parsed)
				for zid in CITY_ORDER:
					if t_src.has(zid) and t_src[zid] is Array:
						var merged: Array = _scores[zid].duplicate()
						for v in t_src[zid]:
							var fv := snappedf(float(v), 0.1)
							if fv > 0.0 and not merged.has(fv):
								merged.append(fv)
						merged.sort()
						if merged.size() > MAX_ENTRIES:
							merged.resize(MAX_ENTRIES)
						_scores[zid] = merged
					if parsed.has("best_score") and parsed["best_score"] is Dictionary:
						_best_score[zid] = maxi(_best_score[zid], int(parsed["best_score"].get(zid, 0)))
					if parsed.has("best_stars") and parsed["best_stars"] is Dictionary:
						_best_stars[zid] = maxi(_best_stars[zid], int(parsed["best_stars"].get(zid, 0)))
					if parsed.has("best_combo") and parsed["best_combo"] is Dictionary:
						_best_combo[zid] = maxi(_best_combo[zid], int(parsed["best_combo"].get(zid, 0)))
				if parsed.has("flame") and parsed["flame"] is String:
					selected_flame = parsed["flame"]
				if parsed.has("pw_stage"):
					password_stage_unlocked = maxi(password_stage_unlocked, int(parsed["pw_stage"]))

func save_scores() -> void:
	var cfg := ConfigFile.new()
	for zid in CITY_ORDER:
		cfg.set_value("times", zid, _scores[zid])
		cfg.set_value("best_score", zid, _best_score[zid])
		cfg.set_value("best_stars", zid, _best_stars[zid])
		cfg.set_value("best_combo", zid, _best_combo[zid])
	cfg.set_value("prefs", "flame", selected_flame)
	cfg.set_value("prefs", "pw_stage", password_stage_unlocked)
	cfg.save(SAVE_PATH)

	if OS.has_feature("web"):
		var payload := {
			"times": _scores,
			"best_score": _best_score,
			"best_stars": _best_stars,
			"best_combo": _best_combo,
			"flame": selected_flame,
			"pw_stage": password_stage_unlocked,
		}
		var json_str := JSON.stringify(payload).replace("'", "\'")
		JavaScriptBridge.eval("try { window.localStorage.setItem('" + LS_KEY + "', '" + json_str + "'); } catch(e) {}")

func _sanitize_array(arr: Array) -> Array:
	var out: Array = []
	for v in arr:
		var fv := snappedf(float(v), 0.1)
		if fv > 0.0:
			out.append(fv)
	out.sort()
	if out.size() > MAX_ENTRIES:
		out.resize(MAX_ENTRIES)
	return out
