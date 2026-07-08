extends CanvasLayer

## Fade a negro entre escenas. Autoload: así el fundido no se corta
## cuando la escena vieja se libera durante el cambio.
const FADE_TIME := 0.25

var _fade_rect: ColorRect


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS

	_fade_rect = ColorRect.new()
	_fade_rect.color = Color.BLACK
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.modulate.a = 0.0
	add_child(_fade_rect)


func fade_to(scene_path: String) -> void:
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	var tween_out := create_tween()
	tween_out.tween_property(_fade_rect, "modulate:a", 1.0, FADE_TIME)
	await tween_out.finished

	get_tree().change_scene_to_file(scene_path)
	await get_tree().process_frame

	var tween_in := create_tween()
	tween_in.tween_property(_fade_rect, "modulate:a", 0.0, FADE_TIME)
	await tween_in.finished
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
