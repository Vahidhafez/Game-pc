extends Node
## Central configuration. Titles and version come from data/game_config.json.

const CONFIG_PATH := "res://data/game_config.json"
const SAVE_VERSION := 1

var game_title: String = "NEVAR: BLACKOUT"
var game_title_fa: String = "نِوار: خاموشی"
var city_name: String = "NEVAR"
var build_version: String = "0.1.0"


func _ready() -> void:
	_load_config()


func _load_config() -> void:
	if not FileAccess.file_exists(CONFIG_PATH):
		push_warning("Config file missing, using defaults: %s" % CONFIG_PATH)
		return

	var file := FileAccess.open(CONFIG_PATH, FileAccess.READ)
	if file == null:
		push_warning("Could not open config file: %s" % CONFIG_PATH)
		return

	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()

	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("Config file is not a valid JSON object; using defaults.")
		return

	var data: Dictionary = parsed
	game_title = str(data.get("game_title", game_title))
	game_title_fa = str(data.get("game_title_fa", game_title_fa))
	city_name = str(data.get("city_name", city_name))
	build_version = str(data.get("build_version", build_version))
