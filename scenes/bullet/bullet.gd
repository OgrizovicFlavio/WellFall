extends Area2D

const SPEED := 700.0

@export var impact_effect_scene: PackedScene

## Lo asigna player.gd según el bioma actual, para que el chispazo salga
## del mismo color que el resto de las partículas.
var impact_tint: Color = Color.WHITE


# _process y no _physics_process: es un Area2D, no un cuerpo físico.
func _process(delta: float) -> void:
	position.y += SPEED * delta


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemies"):
		body.take_damage(1)

	if impact_effect_scene:
		var effect := impact_effect_scene.instantiate()
		get_parent().add_child(effect)
		effect.global_position = global_position
		effect.modulate = impact_tint

	queue_free()


# Destruye los proyectiles que no golpearon nada al salir del viewport.
func _on_visible_on_screen_notifier_2d_screen_exited() -> void:
	queue_free()
