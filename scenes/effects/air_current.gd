extends GPUParticles2D

# CORRIENTE DE AIRE
# Hijo del player. Prende/apaga la emisión según qué tan rápido está cayendo.

# A partir de qué velocidad de caída se activa el viento.
@export var fall_speed_threshold: float = 300.0

@onready var _player: CharacterBody2D = get_parent()


func _process(_delta: float) -> void:
	emitting = _player.velocity.y > fall_speed_threshold

	# Si cae rápido cruzando el límite, sigue el cambio de color en el aire.
	if _player.has_method("get_current_bioma_tint"):
		modulate = _player.get_current_bioma_tint()
