extends "res://scenes/enemies/enemy_base.gd"

# Pegado a una pared: no hereda la gravedad, se mueve solo en vertical.

@export var patrol_speed: float = 80.0

## Límites en coordenadas locales del chunk. Los asigna el ChunkSpawner
## según el alto del chunk donde aparece.
var top_y: float = 0.0
var bottom_y: float = 0.0

## En qué pared apareció. Lo asigna el ChunkSpawner y determina la
## rotación base (fija) del sprite.
var is_left_wall: bool = true

var direction: float = 1.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	add_to_group("enemies")
	if sprite.sprite_frames and sprite.sprite_frames.has_animation("crawl"):
		sprite.play("crawl")

	# Rotación fija según la pared: el "piso" del sprite mira hacia adentro.
	# Si quedara al revés, se invierten estos dos signos.
	sprite.rotation_degrees = 90.0 if is_left_wall else -90.0


func _physics_process(_delta: float) -> void:
	if is_dead:
		return

	# Rebote entre los dos límites, como el patrullador de piso pero en Y.
	if position.y <= top_y:
		direction = 1.0
	elif position.y >= bottom_y:
		direction = -1.0

	velocity.y = direction * patrol_speed
	move_and_slide()

	# Con la rotación fija, el flip indica hacia qué lado mira el forward.
	# El signo de la rotación base invierte el efecto entre una pared y
	# la otra, por eso el != con is_left_wall.
	sprite.flip_h = (direction > 0.0) != is_left_wall


func _on_hitbox_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		body.take_damage(global_position)
