extends Area2D

# Velocidad hacia abajo.
const SPEED := 700.0

@export var impact_effect_scene: PackedScene

# Lo asigna player.gd al instanciar, según el bioma actual — así el
# chispazo de impacto sale del mismo color que el resto de las partículas ambientales.
var impact_tint: Color = Color.WHITE


# _process(delta)
# _process en lugar de _physics_process porque el proyectil es un Area2D, no un cuerpo físico. 

func _process(delta: float) -> void:
	# Movimiento hacia abajo manualmente.
	position.y += SPEED * delta


func _on_body_entered(body: Node2D) -> void:
	# Si es enemigo le hace daño.
	if body.is_in_group("enemies"):
		body.take_damage(1)

	if impact_effect_scene:
		var effect := impact_effect_scene.instantiate()
		get_parent().add_child(effect)
		effect.global_position = global_position
		effect.modulate = impact_tint

	# Se destruye.
	queue_free()


# VisibleOnScreenNotifier2D emite screen_exited cuando el nodo
# sale completamente del viewport para destruir los proyectiles que no golpearon nada.

func _on_visible_on_screen_notifier_2d_screen_exited() -> void:
	queue_free()
