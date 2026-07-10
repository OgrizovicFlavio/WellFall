extends "res://scenes/enemies/enemy_base.gd"

# Enemigo quieto. Daña al jugador por contacto y se puede pisar desde arriba.

@onready var hitbox: Area2D = $Hitbox
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	add_to_group("enemies")

	# El ChunkSpawner asigna sprite_frames según el bioma antes de meter
	# el nodo en el árbol, así que ya está listo acá.
	if sprite.sprite_frames and sprite.sprite_frames.has_animation("idle"):
		sprite.play("idle")

	sprite.flip_h = randf() < 0.5


func _physics_process(delta: float) -> void:
	super(delta)


func _on_hitbox_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		body.take_damage(global_position)
