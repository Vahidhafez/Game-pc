extends Node
## Spawns NPCs from data/npcs.json near the world origin.
const NpcScript := preload("res://systems/npc/npc.gd")
const NPCS_PATH := "res://data/npcs.json"
var world_origin: Vector3 = Vector3.ZERO
var condition_checker: Callable

func spawn_all() -> void:
	var file := FileAccess.open(NPCS_PATH, FileAccess.READ)
	if file == null:
		push_error("Cannot open NPC data: %s" % NPCS_PATH)
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_ARRAY:
		push_error("NPC data is not a JSON array.")
		return
	for item in parsed:
		var def: Dictionary = item
		var npc := NpcScript.new()
		npc.setup(def)
		npc.condition_checker = condition_checker
		var off: Variant = def.get("offset", [0.0, 0.0])
		var ox: float = 0.0
		var oz: float = 0.0
		if typeof(off) == TYPE_ARRAY and (off as Array).size() >= 2:
			var oa: Array = off
			ox = float(oa[0])
			oz = float(oa[1])
		npc.position = Vector3(world_origin.x + ox, 0.0, world_origin.z + oz)
		add_child(npc)
