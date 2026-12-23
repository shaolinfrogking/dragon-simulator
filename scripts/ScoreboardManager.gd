class_name ScoreboardManager
extends RefCounted

const SAVE_PATH := "user://scoreboard.cfg"
const LS_KEY := "dragon_sim_v5_scores"
const MAX_ENTRIES := 5

const PAR_TIMES := {
	"london": { "gold": 105.0, "silver": 150.0, "bronze": 210.0 },
	"newyork": { "gold": 115.0, "silver": 165.0, "bronze": 225.0 },
	"tokyo": { "gold": 110.0, "silver": 160.0, "bronze": 220.0 },
}

var _scores: Dictionary = {
	"london": [],
	"newyork": [],
	"tokyo": [],
}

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

func get_medal(zone_id: String, elapsed: float) -> String:
	var par := get_par(zone_id)
	if elapsed <= par["gold"]:
		return "GOLD PAR"
	elif elapsed <= par["silver"]:
		return "SILVER PAR"
	elif elapsed <= par["bronze"]:
		return "BRONZE PAR"
	return "COMPLETE"

func get_times(zone_id: String) -> Array:
	return _scores.get(zone_id, []).duplicate()

func get_best_time(zone_id: String) -> float:
	var arr: Array = _scores.get(zone_id, [])
	if arr.is_empty():
		return -1.0
	return float(arr[0])

func record_time(zone_id: String, elapsed: float) -> Dictionary:
	if not _scores.has(zone_id):
		_scores[zone_id] = []
	var prev_best := get_best_time(zone_id)
	var clean_t := snappedf(maxf(0.1, elapsed), 0.1)
	var arr: Array = _scores[zone_id]
	arr.append(clean_t)
	arr.sort()
	if arr.size() > MAX_ENTRIES:
		arr.resize(MAX_ENTRIES)
	_scores[zone_id] = arr
	save_scores()
	var is_new_pb := (prev_best < 0.0) or (clean_t < prev_best)
	var rank := arr.find(clean_t) + 1
	return {
		"is_new_pb": is_new_pb,
		"rank": rank,
		"pb": float(arr[0]),
		"medal": get_medal(zone_id, clean_t),
	}

func load_scores() -> void:
	# 1. Load from Godot user:// ConfigFile (IndexedDB on Web)
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		for zid in ["london", "newyork", "tokyo"]:
			var val = cfg.get_value("times", zid, [])
			if val is Array:
				_scores[zid] = _sanitize_array(val)

	# 2. Mirror-merge from browser localStorage if on Web
	if OS.has_feature("web"):
		var raw = JavaScriptBridge.eval("try { window.localStorage.getItem('" + LS_KEY + "') || '' } catch(e) { '' }")
		if raw is String and raw.length() > 2:
			var parsed = JSON.parse_string(raw)
			if parsed is Dictionary:
				for zid in ["london", "newyork", "tokyo"]:
					if parsed.has(zid) and parsed[zid] is Array:
						var merged: Array = _scores[zid].duplicate()
						for v in parsed[zid]:
							var fv := snappedf(float(v), 0.1)
							if fv > 0.0 and not merged.has(fv):
								merged.append(fv)
						merged.sort()
						if merged.size() > MAX_ENTRIES:
							merged.resize(MAX_ENTRIES)
						_scores[zid] = merged

func save_scores() -> void:
	var cfg := ConfigFile.new()
	for zid in ["london", "newyork", "tokyo"]:
		cfg.set_value("times", zid, _scores[zid])
	cfg.save(SAVE_PATH)

	if OS.has_feature("web"):
		var json_str := JSON.stringify(_scores).replace("'", "\\'")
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
