# Hereda take_damage() y _die() de enemy_base.gd, pero no
# su gravedad: este enemigo no cae, queda pegado a la pared moviéndose
# solo en el eje vertical.
extends "res://scenes/enemies/enemy_base.gd"

@export var patrol_speed: float = 80.0

## Límites en coordenadas LOCALES del chunk. Los asigna el ChunkSpawner
## al instanciarlo, según el alto del chunk donde le tocó aparecer.
var top_y: float = 0.0
var bottom_y: float = 0.0

## En qué pared apareció. También lo asigna el ChunkSpawner, antes de
## meterlo en el árbol — determina la rotación base (fija) del sprite.
var is_left_wall: bool = true

var direction: float = 1.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	add_to_group("enemies")
	if sprite.sprite_frames and sprite.sprite_frames.has_animation("crawl"):
		sprite.play("crawl")

	# Rotación FIJA según la pared (no cambia mientras patrulla): el
	# "piso" del sprite (el borde inferior del dibujo original, sin
	# rotar) queda mirando hacia adentro de esa pared. Si quedara al
	# revés, es cuestión de invertir estos dos signos.
	sprite.rotation_degrees = 90.0 if is_left_wall else -90.0


func _physics_process(_delta: float) -> void:
	if is_dead:
		return

	# Rebote simple entre los dos límites, misma idea que el
	# patrullador de piso pero en Y en vez de en X.
	if position.y <= top_y:
		direction = 1.0
	elif position.y >= bottom_y:
		direction = -1.0

	velocity.y = direction * patrol_speed
	move_and_slide()

	# Con la rotación ya fija por la pared, lo único que cambia con
	# la dirección es el flip: indica hacia qué lado mira el "forward"
	# a lo largo de la pared (arriba o abajo). El signo de la rotación
	# base (+90 izquierda, -90 derecha) invierte el efecto visual del
	# flip entre una pared y la otra, por eso el != con is_left_wall:
	# en la derecha vale (direction > 0) tal cual, en la izquierda
	# vale lo contrario.
	sprite.flip_h = (direction > 0.0) != is_left_wall


func _on_hitbox_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		body.take_damage(global_position)
