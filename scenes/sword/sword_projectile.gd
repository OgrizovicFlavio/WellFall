extends Area2D

# =============================================================
# ESPADA (proyectil horizontal)
# Misma idea que bullet.gd pero viaja en X en vez de en Y: es lo
# que tira player.gd al usar la espada comprada en la tienda.
# =============================================================

const SPEED := 500.0

@export var impact_effect_scene: PackedScene

## 1.0 = derecha, -1.0 = izquierda. Lo asigna player.gd al instanciar.
var direction: float = 1.0

## Lo asigna player.gd al instanciar, según el bioma actual — mismo
## motivo que en bullet.gd.
var impact_tint: Color = Color.WHITE


func _ready() -> void:
	rotation = PI / 2.0 if direction > 0.0 else -PI / 2.0


func _process(delta: float) -> void:
	position.x += direction * SPEED * delta


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("enemies"):
		body.take_damage(1)

	if impact_effect_scene:
		var effect := impact_effect_scene.instantiate()
		get_parent().add_child(effect)
		effect.global_position = global_position
		effect.modulate = impact_tint

	queue_free()


func _on_visible_on_screen_notifier_2d_screen_exited() -> void:
	queue_free()
