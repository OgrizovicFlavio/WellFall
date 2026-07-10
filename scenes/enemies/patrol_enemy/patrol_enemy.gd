extends "res://scenes/enemies/enemy_base.gd"

# Se mueve horizontal a velocidad constante. Invierte al detectar una
# pared (WallDetector) o el borde de una plataforma (EdgeDetector).

## Default; el ChunkSpawner lo sobreescribe según el bioma.
@export var patrol_speed: float = 100.0
var direction: float = 1.0

@onready var wall_right: RayCast2D = $WallDetectorRight
@onready var wall_left: RayCast2D = $WallDetectorLeft
@onready var edge_right: RayCast2D = $EdgeDetectorRight
@onready var edge_left: RayCast2D = $EdgeDetectorLeft
@onready var hitbox: Area2D = $Hitbox
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	add_to_group("enemies")

	if sprite.sprite_frames and sprite.sprite_frames.has_animation("run"):
		sprite.play("run")


func _physics_process(delta: float) -> void:
	super(delta)

	var hit_wall_right: bool = wall_right.is_colliding() and direction > 0.0
	var hit_wall_left: bool  = wall_left.is_colliding()  and direction < 0.0
	var no_floor_right: bool = not edge_right.is_colliding() and direction > 0.0
	var no_floor_left: bool  = not edge_left.is_colliding()  and direction < 0.0

	if hit_wall_right or no_floor_right:
		direction = -1.0
	elif hit_wall_left or no_floor_left:
		direction = 1.0

	velocity.x = direction * patrol_speed
	sprite.flip_h = direction < 0.0


func _on_hitbox_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		body.take_damage(global_position)
