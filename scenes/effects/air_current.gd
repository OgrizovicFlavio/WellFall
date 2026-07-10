extends GPUParticles2D

# Hijo del player. Prende la emisión según qué tan rápido cae.

@export var fall_speed_threshold: float = 300.0

@onready var _player: CharacterBody2D = get_parent()


func _process(_delta: float) -> void:
	emitting = _player.velocity.y > fall_speed_threshold

	# Sigue el cambio de color del bioma en el aire.
	if _player.has_method("get_current_bioma_tint"):
		modulate = _player.get_current_bioma_tint()
