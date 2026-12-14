extends Node
## Versioned local save system (JSON, multiple slots).

const SAVE_DIR := "user://saves"
const MAX_SLOTS := 3


func _slot_path(slot: int) -> String:
	return "%s/slot_%d.json" % [SAVE_DIR, slot]


func save_game(slot: int, state: Dictionary) -> bool:
	if slot < 1 or slot > MAX_SLOTS:
		push_error("Invalid save slot: %d" % slot)
		return false

	var save_dir_absolute := ProjectSettings.globalize_path(SAVE_DIR)
	if not DirAccess.dir_exists_absolute(save_dir_absolute):
		var dir_error := DirAccess.make_dir_recursive_absolute(save_dir_absolute)
		if dir_error != OK and not DirAccess.dir_exists_absolute(save_dir_absolute):
			push_error("Cannot create save directory (error %d)." % dir_error)
			return false

	var final_path := _slot_path(slot)
	var tmp_path := final_path + ".tmp"
	var file := FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		push_error("Cannot write save file: %s" % tmp_path)
		return false

	var payload := {
		"save_version": Config.SAVE_VERSION,
		"saved_at": Time.get_datetime_string_from_system(),
		"state": state
	}
	file.store_string(JSON.stringify(payload, "\t"))
	file.flush()
	file.close()

	var final_absolute := ProjectSettings.globalize_path(final_path)
	var tmp_absolute := ProjectSettings.globalize_path(tmp_path)
	var backup_absolute := ProjectSettings.globalize_path(final_path + ".bak")

	if FileAccess.file_exists(final_path):
		var backup_error := DirAccess.copy_absolute(final_absolute, backup_absolute)
		if backup_error != OK:
			push_error("Cannot create save backup (error %d)." % backup_error)
			DirAccess.remove_absolute(tmp_absolute)
			return false

	var rename_error := DirAccess.rename_absolute(tmp_absolute, final_absolute)
	if rename_error != OK:
		push_error("Cannot finalize save file (error %d)." % rename_error)
		DirAccess.remove_absolute(tmp_absolute)
		return false

	EventBus.game_saved.emit(slot)
	return true


func load_game(slot: int) -> Dictionary:
	if slot < 1 or slot > MAX_SLOTS:
		push_error("Invalid save slot: %d" % slot)
		return {}

	var path := _slot_path(slot)
	if not FileAccess.file_exists(path):
		return {}

	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Cannot open save file: %s" % path)
		return {}

	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()

	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Save file is corrupted: %s" % path)
		return {}

	var payload: Dictionary = _migrate(parsed)
	var saved_state: Variant = payload.get("state", {})
	if typeof(saved_state) != TYPE_DICTIONARY:
		push_error("Save state is invalid: %s" % path)
		return {}

	EventBus.game_loaded.emit(slot)
	return saved_state


func _migrate(payload: Dictionary) -> Dictionary:
	var version: int = int(payload.get("save_version", 0))
	# Future migrations: if version < 2: ... payload["save_version"] = 2
	if version > Config.SAVE_VERSION:
		push_warning("Save is from a newer game version (%d)." % version)
	return payload
