extends Node2D

# Polvo de aterrizaje: dos emisores (izquierda y derecha).

@onready var left: GPUParticles2D = $Left
@onready var right: GPUParticles2D = $Right


func _ready() -> void:
	left.emitting = true
	right.emitting = true

	await get_tree().create_timer(left.lifetime).timeout
	queue_free()
