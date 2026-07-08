extends CharacterBody2D

# BOMBA
# Se suelta en la posición del jugador y cae con
# gravedad si no hay piso debajo. FUSE_TIME se activa desde que se suelta.

const GRAVITY := 500.0

const FUSE_TIME := 2.0
const EXPLOSION_RADIUS := 90.0
const DAMAGE := 1

@export var blast_scene: PackedScene
@export var burst_scene: PackedScene

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

var _fuse_timer: float = 0.0
var _exploded: bool = false


func _ready() -> void:
	sprite.play("fuse")


func _physics_process(delta: float) -> void:
	if _exploded:
		return

	velocity.y += GRAVITY * delta
	move_and_slide()

	_fuse_timer += delta
	if _fuse_timer >= FUSE_TIME:
		_explode()


func _explode() -> void:
	_exploded = true
	sprite.hide()

	_damage_in_radius()
	_spawn_effects()
	_shake_camera()

	await get_tree().create_timer(0.1).timeout
	queue_free()


func _damage_in_radius() -> void:
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(enemy) and global_position.distance_to(enemy.global_position) <= EXPLOSION_RADIUS:
			enemy.take_damage(DAMAGE)

	var player := get_tree().get_first_node_in_group("player")
	if player and global_position.distance_to(player.global_position) <= EXPLOSION_RADIUS:
		player.take_damage(global_position)


func _shake_camera() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player and player.has_method("shake_camera"):
		player.shake_camera(0.9)


func _spawn_effects() -> void:
	var parent := get_parent()
	if not parent:
		return

	if blast_scene:
		var blast := blast_scene.instantiate()
		parent.add_child(blast)
		blast.global_position = global_position
		blast.radius = EXPLOSION_RADIUS

	if burst_scene:
		var burst := burst_scene.instantiate()
		parent.add_child(burst)
		burst.global_position = global_position
