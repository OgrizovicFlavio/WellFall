extends CharacterBody2D

# Clase base de todos los enemigos: gravedad, daño y muerte.

const GRAVITY := 500.0

const COIN_SCENE := preload("res://scenes/pickups/coin/coin.tscn")
const POOF_SCENE := preload("res://scenes/effects/enemy_poof.tscn")

@export var health: int = 1
@export var coin_drop_min: int = 1
@export var coin_drop_max: int = 1

var is_dead: bool = false

## Muerte del enemigo, con su posición global.
signal died(position: Vector2)


func _physics_process(delta: float) -> void:
	if is_dead:
		return

	velocity.y += GRAVITY * delta
	move_and_slide()


# Lo llaman el player (stomp) o las balas.
func take_damage(amount: int) -> void:
	if is_dead:
		return

	health -= amount

	if health <= 0:
		_die()


func _die() -> void:
	is_dead = true
	died.emit(global_position)
	# El bus le permite al Player construir el combo sin importar si la
	# muerte vino de un stomp o de una bala.
	EventBus.enemy_defeated.emit()
	_spawn_coins()
	_spawn_poof()
	queue_free()


func _spawn_coins() -> void:
	# Hijas del padre (el chunk), no de este nodo: este se destruye ya
	# mismo y se llevaría las monedas con él.
	var parent := get_parent()
	if not parent:
		return

	# _die() puede venir del stomp, resuelto dentro del callback de
	# colisión del Area2D del jugador: por eso los deferred.
	var count := randi_range(coin_drop_min, coin_drop_max)
	var spawn_position := global_position
	for i in range(count):
		var coin := COIN_SCENE.instantiate()
		parent.add_child.call_deferred(coin)
		coin.set_deferred("global_position", spawn_position)


func _spawn_poof() -> void:
	var parent := get_parent()
	if not parent:
		return

	# No participa de queries físicas, se puede agregar directo.
	var poof := POOF_SCENE.instantiate()
	parent.add_child(poof)
	poof.global_position = global_position
