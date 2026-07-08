extends CharacterBody2D

# ENEMY BASE
# Clase base de la que heredan todos los enemigos.
# Contiene gravedad, daño, muerte.

const GRAVITY := 500.0

# Escena de moneda que se instancia al morir.
const COIN_SCENE := preload("res://scenes/pickups/coin/coin.tscn")

# Nube blanca al morir. Misma para todos los enemigos.
const POOF_SCENE := preload("res://scenes/effects/enemy_poof.tscn")

# Vida.
@export var health: int = 1


@export var coin_drop_min: int = 1
@export var coin_drop_max: int = 1

var is_dead: bool = false

# Se emite cuando el enemigo muere, con su posición global.
signal died(position: Vector2)


# FÍSICA BASE

func _physics_process(delta: float) -> void:
	if is_dead:
		return

	# Aplica gravedad para que el enemigo caiga sobre plataformas.
	velocity.y += GRAVITY * delta
	move_and_slide()


# SISTEMA DE DAÑO
# Llamado desde el player (stomp) o desde las balas.

func take_damage(amount: int) -> void:
	if is_dead:
		return

	health -= amount

	if health <= 0:
		_die()


func _die() -> void:
	is_dead = true
	# Emite la señal con la posición antes de destruirse.
	died.emit(global_position)
	# El EventBus es lo que le permite al Player construir la cadena
	# de combo sin importar si la muerte vino de un stomp o de una bala.
	EventBus.enemy_defeated.emit()
	_spawn_coins()
	_spawn_poof()
	queue_free()


func _spawn_coins() -> void:
	# Hijas del padre (el chunk), no de este nodo:
	# este nodo se destruye en un instante y se llevaría las monedas
	# con él si fueran sus hijas.
	var parent := get_parent()
	if not parent:
		return

	# _die() puede llegar desde el stomp, que se resuelve dentro del
	# callback de colisión del Area2D del jugador.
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

	# A diferencia de la moneda (un Area2D), esto no participa de
	# queries físicas — se puede agregar directo, sin call_deferred.
	var poof := POOF_SCENE.instantiate()
	parent.add_child(poof)
	poof.global_position = global_position
