# Hereda de enemy_base.gd.
extends "res://scenes/enemies/enemy_base.gd"

# STATIC ENEMY
# Enemigo simple. Se queda quieto y daña al jugador si lo toca
# de costado o desde abajo. Puede ser stompado desde arriba.

@onready var hitbox: Area2D = $Hitbox
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	# Me aseguro de que esté en el grupo "enemies".
	add_to_group("enemies")

	# El ChunkSpawner asigna sprite_frames según el bioma ANTES de
	# meter este nodo en el árbol, así que ya está listo acá.
	if sprite.sprite_frames and sprite.sprite_frames.has_animation("idle"):
		sprite.play("idle")

	# Sorteamos el lado del sprite al spawnear.
	sprite.flip_h = randf() < 0.5


# Sobreescribe el método del padre para agregar lógica propia.
# super(delta) llama al _physics_process de enemy_base.gd,
# que aplica la gravedad y move_and_slide().

func _physics_process(delta: float) -> void:
	super(delta)


# DAÑO AL JUGADOR POR CONTACTO

func _on_hitbox_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		body.take_damage(global_position)
