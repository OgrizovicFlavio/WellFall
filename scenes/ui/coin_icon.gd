extends TextureRect

# Ícono de moneda animado (HUD y tienda): cambia la textura del
# TextureRect en un timer, cuadro a cuadro.

@export var frames: Array[Texture2D] = []
@export var frames_per_second: float = 8.0

var _frame_index: int = 0
var _timer: float = 0.0


func _ready() -> void:
	if not frames.is_empty():
		texture = frames[0]


func _process(delta: float) -> void:
	if frames.size() < 2:
		return

	_timer += delta
	var frame_time := 1.0 / frames_per_second
	if _timer < frame_time:
		return

	_timer -= frame_time
	_frame_index = (_frame_index + 1) % frames.size()
	texture = frames[_frame_index]
