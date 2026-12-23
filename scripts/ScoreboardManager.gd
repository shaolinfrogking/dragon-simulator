class_name ScoreboardManager
extends RefCounted

const SAVE_PATH := "user://scoreboard_v7.cfg"
const LS_KEY := "dragon_sim_v7_scores"
const LEGACY_LS_KEY := "dragon_sim_v5_scores"
const MAX_ENTRIES := 5

const PAR_TIMES := {
	"london": { "gold": 105.0, "silver": 150.0, "bronze": 210.0 },
	"newyork": { "gold": 115.0, "silver": 165.0, "bronze": 225.0 },
	"tokyo": { "gold": 110.0, "silver": 160.0, "bronze": 220.0 },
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
]

var _scores: Dictionary = { "london": [], "newyork": [], "tokyo": [] }
var _best_score: Dictionary = { "london": 0, "newyork": 0, "tokyo": 0 }
var _best_stars: Dictionary = { "london": 0, "newyork": 0, "tokyo": 0 }
var _best_combo: Dictionary = { "london": 0, "newyork": 0, "tokyo": 0 }
var selected_flame: String = "classic"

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
	for zid in ["london", "newyork", "tokyo"]:
		if not (_scores.get(zid, []) as Array).is_empty():
			cnt += 1
	return cnt

func get_flame_skin_info(skin_id: String = "") -> Dictionary:
	var target := skin_id if skin_id != "" else selected_flame
	for s in FLAME_SKINS:
		if s["id"] == target:
			return s
	return FLAME_SKINS[0]

func cycle_flame_skin() -> Dictionary:
	var conquered := get_conquered_count()
	var unlocked: Array = []
	for s in FLAME_SKINS:
		if conquered >= int(s["req"]):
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
	var prev_conquered := get_conquered_count()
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
	save_scores()

	var new_conquered := get_conquered_count()
	var unlocked_flame := ""
	if new_conquered > prev_conquered:
		for s in FLAME_SKINS:
			if int(s["req"]) == new_conquered:
				unlocked_flame = s["name"]

	var is_new_pb := (prev_best < 0.0) or (clean_t < prev_best)
	return {
		"is_new_pb": is_new_pb,
		"pb": float(arr[0]),
		"stars": stars,
		"medal": get_medal(zone_id, clean_t),
		"conquered_count": new_conquered,
		"all_conquered": new_conquered >= 3,
		"unlocked_flame": unlocked_flame,
	}

func load_scores() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		for zid in ["london", "newyork", "tokyo"]:
			var val = cfg.get_value("times", zid, [])
			if val is Array:
				_scores[zid] = _sanitize_array(val)
			_best_score[zid] = int(cfg.get_value("best_score", zid, 0))
			_best_stars[zid] = int(cfg.get_value("best_stars", zid, 0))
			_best_combo[zid] = int(cfg.get_value("best_combo", zid, 0))
		selected_flame = String(cfg.get_value("prefs", "flame", "classic"))

	if OS.has_feature("web"):
		var raw = JavaScriptBridge.eval("try { window.localStorage.getItem('" + LS_KEY + "') || window.localStorage.getItem('" + LEGACY_LS_KEY + "') || '' } catch(e) { '' }")
		if raw is String and raw.length() > 2:
			var parsed = JSON.parse_string(raw)
			if parsed is Dictionary:
				var t_src: Dictionary = parsed.get("times", parsed) if parsed.has("times") else parsed
				for zid in ["london", "newyork", "tokyo"]:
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

func save_scores() -> void:
	var cfg := ConfigFile.new()
	for zid in ["london", "newyork", "tokyo"]:
		cfg.set_value("times", zid, _scores[zid])
		cfg.set_value("best_score", zid, _best_score[zid])
		cfg.set_value("best_stars", zid, _best_stars[zid])
		cfg.set_value("best_combo", zid, _best_combo[zid])
	cfg.set_value("prefs", "flame", selected_flame)
	cfg.save(SAVE_PATH)

	if OS.has_feature("web"):
		var payload := {
			"times": _scores,
			"best_score": _best_score,
			"best_stars": _best_stars,
			"best_combo": _best_combo,
			"flame": selected_flame,
		}
		var json_str := JSON.stringify(payload).replace("'", "\\'")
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
