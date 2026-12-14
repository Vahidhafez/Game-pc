extends Node
## Global signal hub. Systems talk through these signals instead of direct references.

@warning_ignore("unused_signal")
signal game_started
@warning_ignore("unused_signal")
signal game_saved(slot: int)
@warning_ignore("unused_signal")
signal game_loaded(slot: int)
@warning_ignore("unused_signal")
signal mission_started(mission_id: String)
@warning_ignore("unused_signal")
signal mission_completed(mission_id: String)
@warning_ignore("unused_signal")
signal mission_failed(mission_id: String)
@warning_ignore("unused_signal")
signal vehicle_entered(vehicle_id: String)
@warning_ignore("unused_signal")
signal vehicle_exited(vehicle_id: String)
