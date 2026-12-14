extends CanvasLayer
## Performance overlay (F3 toggles) and report writer (F4 writes user://perf_report.txt).

const SAMPLE_COUNT := 600
const REPORT_PATH := "user://perf_report.txt"

var context_getter: Callable

var _label: Label
var _samples := PackedFloat32Array()
var _write_index: int = 0
var _filled: int = 0
var _refresh_timer: float = 0.0


func _ready() -> void:
	layer = 6
	_samples.resize(SAMPLE_COUNT)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 14)
	_label.add_theme_color_override("font_color", Color(0.7, 1.0, 0.7))
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 4)
	_label.position = Vector2(16.0, 180.0)
	add_child(_label)


func _process(delta: float) -> void:
	_samples[_write_index] = delta * 1000.0
	_write_index = (_write_index + 1) % SAMPLE_COUNT
	_filled = mini(_filled + 1, SAMPLE_COUNT)
	if not _label.visible:
		return
	_refresh_timer -= delta
	if _refresh_timer <= 0.0:
		_refresh_timer = 0.5
		_label.text = _build_text()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("perf_toggle"):
		_label.visible = not _label.visible
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("perf_report"):
		_write_report()
		get_viewport().set_input_as_handled()


func _stats() -> Dictionary:
	var result := {"avg_fps": 0.0, "low_fps": 0.0, "worst_ms": 0.0, "best_ms": 0.0, "frames": _filled}
	if _filled < 2:
		return result
	var vals: PackedFloat32Array = _samples.slice(0, _filled)
	vals.sort()
	var total: float = 0.0
	for v in vals:
		total += v
	var avg_ms: float = total / float(vals.size())
	var k: int = maxi(1, vals.size() / 100)
	var worst_sum: float = 0.0
	for i in range(vals.size() - k, vals.size()):
		worst_sum += vals[i]
	var low_ms: float = worst_sum / float(k)
	result["avg_fps"] = 1000.0 / maxf(avg_ms, 0.001)
	result["low_fps"] = 1000.0 / maxf(low_ms, 0.001)
	result["worst_ms"] = vals[vals.size() - 1]
	result["best_ms"] = vals[0]
	return result


func _build_text() -> String:
	var s := _stats()
	var ctx: String = ""
	if context_getter.is_valid():
		ctx = str(context_getter.call())
	return "PERF  quality: %s\nFPS avg %.0f | 1%% low %.0f | worst frame %.1f ms\nDraw calls: %d | Objects: %d\nVRAM: %.0f MB | RAM: %.0f MB | Nodes: %d" % [
		ctx,
		float(s["avg_fps"]),
		float(s["low_fps"]),
		float(s["worst_ms"]),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)),
		Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0,
		Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0,
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
	]


func _write_report() -> void:
	var s := _stats()
	if int(s["frames"]) < 60:
		EventBus.notify.emit("Not enough data yet. Play a few seconds first.")
		return
	var ctx: String = ""
	if context_getter.is_valid():
		ctx = str(context_getter.call())
	var file := FileAccess.open(REPORT_PATH, FileAccess.WRITE)
	if file == null:
		EventBus.notify.emit("Cannot write perf report!")
		return
	file.store_line("%s v%s" % [Config.game_title, Config.build_version])
	file.store_line("OS: %s" % OS.get_name())
	file.store_line("GPU: %s" % RenderingServer.get_video_adapter_name())
	file.store_line("Renderer: %s" % str(ProjectSettings.get_setting("rendering/renderer/rendering_method")))
	file.store_line("Viewport: %s" % str(get_viewport().get_visible_rect().size))
	file.store_line("Quality: %s" % ctx)
	file.store_line("Frames sampled: %d" % int(s["frames"]))
	file.store_line("FPS avg: %.1f" % float(s["avg_fps"]))
	file.store_line("FPS 1%% low: %.1f" % float(s["low_fps"]))
	file.store_line("Best frame: %.2f ms" % float(s["best_ms"]))
	file.store_line("Worst frame: %.2f ms" % float(s["worst_ms"]))
	file.store_line("Draw calls: %d" % int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	file.store_line("Objects: %d" % int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)))
	file.store_line("VRAM MB: %.0f" % (Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0))
	file.store_line("RAM MB: %.0f" % (Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0))
	file.store_line("Nodes: %d" % int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
	file.close()
	_filled = 0
	_write_index = 0
	EventBus.notify.emit("Perf report saved: %s" % ProjectSettings.globalize_path(REPORT_PATH))
