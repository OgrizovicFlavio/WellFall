extends Node2D

# CÍRCULO DE EXPLOSIÓN
# Dibuja el radio real de daño de la bomba.

var radius: float = 90.0


func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, Color(1.0, 0.55, 0.1))


func _ready() -> void:
	scale = Vector2(0.2, 0.2)
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.35)
	tween.tween_callback(queue_free)
