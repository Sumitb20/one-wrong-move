extends Node
## Persistent stats, settings, anti-cheat run log, and verification code generator.

const SAVE_PATH := "user://owm_save.cfg"

var max_unlocked_level: int = 0
var total_deaths: int = 0
var total_turns: int = 0
var total_time_sec: float = 0.0
var completed_all: bool = false
var sound_enabled: bool = true
var show_dpad: bool = true
var proof_code: String = ""
var level_logs: Dictionary = {}  # level_index -> {turns, deaths, moves}

func _ready() -> void:
	load_save()

func record_level_clear(idx: int, turns: int, deaths_here: int, moves: String) -> void:
	level_logs[str(idx)] = {"turns": turns, "deaths": deaths_here, "moves": moves}
	if idx + 1 > max_unlocked_level:
		max_unlocked_level = idx + 1
	save()

func mark_all_complete() -> void:
	completed_all = true
	proof_code = generate_proof_code()
	save()

func generate_proof_code() -> String:
	var raw := "OWM-V1|T:%d|D:%d|S:%d|L:%s" % [
		total_turns,
		total_deaths,
		int(total_time_sec),
		JSON.stringify(level_logs),
	]
	var h := raw.sha256_text().to_upper()
	return "OWM-%s-%s-%s" % [h.substr(0, 4), h.substr(4, 4), h.substr(8, 4)]

func get_claim_summary() -> String:
	return (
		"ONE WRONG MOVE — $1,000 BOUNTY PROOF\n"
		+ "Code: %s\n" % proof_code
		+ "Total Turns: %d\n" % total_turns
		+ "Total Deaths: %d\n" % total_deaths
		+ "Total Time: %.1fs\n" % total_time_sec
		+ "Levels Cleared: %d" % level_logs.size()
	)

func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "max_unlocked", max_unlocked_level)
	cfg.set_value("progress", "deaths", total_deaths)
	cfg.set_value("progress", "turns", total_turns)
	cfg.set_value("progress", "time_sec", total_time_sec)
	cfg.set_value("progress", "completed_all", completed_all)
	cfg.set_value("progress", "proof_code", proof_code)
	cfg.set_value("progress", "level_logs", level_logs)
	cfg.set_value("settings", "sound", sound_enabled)
	cfg.set_value("settings", "dpad", show_dpad)
	cfg.save(SAVE_PATH)

func load_save() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	max_unlocked_level = int(cfg.get_value("progress", "max_unlocked", 0))
	total_deaths = int(cfg.get_value("progress", "deaths", 0))
	total_turns = int(cfg.get_value("progress", "turns", 0))
	total_time_sec = float(cfg.get_value("progress", "time_sec", 0.0))
	completed_all = bool(cfg.get_value("progress", "completed_all", false))
	proof_code = String(cfg.get_value("progress", "proof_code", ""))
	level_logs = cfg.get_value("progress", "level_logs", {})
	sound_enabled = bool(cfg.get_value("settings", "sound", true))
	show_dpad = bool(cfg.get_value("settings", "dpad", true))

func reset_progress() -> void:
	max_unlocked_level = 0
	total_deaths = 0
	total_turns = 0
	total_time_sec = 0.0
	completed_all = false
	proof_code = ""
	level_logs = {}
	save()

