extends GPUParticles2D

# Ráfaga one-shot para cualquier efecto: emite una vez y se destruye sola.

func _ready() -> void:
	one_shot = true
	emitting = true
	finished.connect(queue_free)
