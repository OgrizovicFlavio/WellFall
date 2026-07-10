extends Area2D

# Se instancian varias al morir un enemigo, en su posición. Quedan
# girando ahí hasta que el jugador las toca.

const GOLD_VALUE := 1

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	if sprite.sprite_frames and sprite.sprite_frames.has_animation("spin"):
		sprite.play("spin")


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		EventBus.coin_collected.emit(GOLD_VALUE)
		queue_free()
