extends CharacterBody2D

## Gravedad en píxeles/segundo². Más alto = personaje más pesado.
const GRAVITY := 900.0

## Velocidad máxima de caída. Sin el tope, la aceleración crecería infinita.
const MAX_FALL_SPEED := 520.0

## Velocidad de movimiento horizontal (píxeles/segundo).
const MOVE_SPEED := 180.0

## Impulso vertical al disparar. Negativo porque en Godot Y crece hacia abajo.
const SHOOT_RECOIL := -300.0

## Rebote hacia arriba al pisar un enemigo.
const STOMP_BOUNCE := -160.0

## Máximo de balas simultáneas.
const MAX_AMMO := 5


var ammo: int = MAX_AMMO

## Arranca en 3 pero puede crecer en la run al comprar un corazón con
## vida llena.
var max_health: int = 3
var health: int = max_health
var is_dead: bool = false

## Mientras is_hit es true no recibe daño ni cambia animación: evita que
## un solo contacto quite varias vidas.
var is_hit: bool = false

## Duración de la invulnerabilidad tras recibir daño.
const HIT_DURATION := 0.6

## Partícula de impacto al recibir daño. Siempre roja (el color es señal
## de gameplay), no se tiñe por bioma.
const DAMAGE_BURST_SCENE := preload("res://scenes/effects/damage_burst.tscn")

## Empujón horizontal al recibir daño, alejándose de quien golpeó. Sin
## esto, quedar pegado a un enemigo (el jefe) encadena golpes.
const KNOCKBACK_SPEED := 220.0

## Impulso hacia arriba junto con el empujón: te devuelve al aire un
## instante para reaccionar aunque estés sin balas.
const KNOCKBACK_UP := -140.0

## El empujón dura menos que la invulnerabilidad a propósito: recuperás
## el control del movimiento antes de volver a ser vulnerable.
const KNOCKBACK_DURATION := 0.15
var knockback_timer: float = 0.0

## Cooldown de disparo: evita disparar 60 veces por segundo al mantener
## la tecla apretada.
var shoot_cooldown: float = 0.0
const SHOOT_COOLDOWN_TIME := 0.15

## Enemigos eliminados en el aire sin tocar el piso. Se resetea al aterrizar.
var combo: int = 0

## Nunca se resetea: queda para las pantallas de fin de partida.
var max_combo: int = 0

## Estado de "piso" del frame anterior, para detectar el instante exacto
## de aterrizaje (transición false → true).
var was_on_floor: bool = true

## velocity.y antes de move_and_slide(): al aterrizar ya viene frenada a 0,
## sin esto no sabríamos qué tan fuerte veníamos cayendo.
var _pre_move_velocity_y: float = 0.0

## Desplazamiento máximo de cámara hacia abajo, en píxeles.
const LOOKAHEAD_MAX := 90.0

## Velocidad a la que la cámara se extiende hacia abajo (rápida, para
## reaccionar a una caída fuerte).
const LOOKAHEAD_EXTEND_SPEED := 500.0

## Velocidad a la que la cámara vuelve (lenta a propósito: al aterrizar
## velocity.y cae a 0 de golpe y una vuelta rápida se siente como un tirón).
const LOOKAHEAD_RETRACT_SPEED := 120.0

## Lookahead ya suavizado, sin el shake mezclado (mezclarlos rompía el
## move_toward() del frame siguiente).
var _lookahead_y: float = 0.0

## Balas que devuelve cada baja del combo: lo que te permite seguir
## disparando sin aterrizar.
const COMBO_AMMO_REWARD := 1

# Screen shake por "trauma" que decae con el tiempo: golpes seguidos se
# acumulan (hasta 1.0) en vez de que el último pise al anterior.
var shake_trauma: float = 0.0
const SHAKE_DECAY := 2.5
const SHAKE_MAX_OFFSET := 26.0

## Máximo de cargas de espada. Se desbloquea comprándola en la tienda.
const MAX_SWORD_CHARGES := 2

## Se recarga sola con el tiempo (no con combo/stomp): es la herramienta
## de rescate cuando te quedaste sin balas.
const SWORD_RECHARGE_TIME := 4.0

## Empuje horizontal opuesto al lanzar la espada.
const SWORD_RECOIL_SPEED := 260.0

## Duración del empuje antes de que el movimiento retome el control (sin
## esto el input lo pisa al frame siguiente).
const SWORD_RECOIL_DURATION := 0.2

var has_sword: bool = false
var sword_charges: int = 0
var sword_recharge_timer: float = 0.0

## Última dirección horizontal (1 derecha, -1 izquierda). Orienta el sprite
## y la espada aunque estés quieto.
var facing: float = 1.0

## Consumible: cada bomba se compra por separado (la espada es único desbloqueo).
var bomb_stock: int = 0


@onready var gun_point: Marker2D = $GunPoint
@onready var stomp_area: Area2D = $StompArea
@onready var anim_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var camera: Camera2D = $Camera2D


@export var bullet_scene: PackedScene
@export var sword_scene: PackedScene
@export var bomb_scene: PackedScene
@export var landing_dust_scene: PackedScene

## Para teñir el polvo de aterrizaje del color del bioma actual.
@export var chunk_spawner: ChunkSpawner


# La HUD escucha estas señales para actualizarse sin que el Player la conozca.
signal health_changed(new_health: int)
signal max_health_changed(new_max_health: int)
signal ammo_changed(new_ammo: int)
signal sword_charges_changed(new_charges: int)
signal bomb_stock_changed(new_stock: int)
signal combo_changed(new_combo: int)
signal player_died


func _ready() -> void:
	# limit_left/right coinciden con el viewport (1000), no con el pozo (480):
	# la vista queda anclada mostrando el pozo centrado, con el HUD en los
	# márgenes. El eje Y no tiene límites: el juego es infinito hacia abajo.
	camera.limit_left = 0
	camera.limit_right = 1000

	# Bus global: sabemos cuándo muere un enemigo sin importar si fue por
	# stomp o por disparo. boss_hit usa el mismo handler (misma recompensa).
	EventBus.enemy_defeated.connect(_on_enemy_defeated)
	EventBus.boss_hit.connect(_on_enemy_defeated)


func _physics_process(delta: float) -> void:
	if is_dead:
		return

	_apply_gravity(delta)

	# Durante el empujón ignoramos el input horizontal para que el knockback
	# se sienta (si no, _handle_horizontal_movement lo pisaría este mismo frame).
	if knockback_timer > 0.0:
		knockback_timer -= delta
	else:
		_handle_horizontal_movement()

	_handle_shoot_cooldown(delta)
	_handle_shooting()
	_handle_sword_recharge(delta)
	_handle_sword_throw()
	_handle_bomb_drop()

	_pre_move_velocity_y = velocity.y
	move_and_slide()
	_update_camera_lookahead(delta)
	_track_landing()
	_update_animation()


func _update_animation() -> void:
	if is_hit:
		return

	# flip_h usa "facing" (hacia dónde apuntás) y no velocity.x: si no,
	# cualquier empujón horizontal te haría mirar para el lado equivocado.
	anim_sprite.flip_h = facing < 0.0

	if velocity.x != 0:
		anim_sprite.play("run")
	else:
		anim_sprite.play("idle")


func _apply_gravity(delta: float) -> void:
	velocity.y += GRAVITY * delta
	velocity.y = minf(velocity.y, MAX_FALL_SPEED)


func _handle_horizontal_movement() -> void:
	var direction := Input.get_axis("ui_left", "ui_right")
	velocity.x = direction * MOVE_SPEED
	if direction != 0.0:
		facing = direction


func _handle_shoot_cooldown(delta: float) -> void:
	if shoot_cooldown > 0.0:
		shoot_cooldown -= delta


func _handle_shooting() -> void:
	if Input.is_action_just_pressed("shoot") and ammo > 0 and shoot_cooldown <= 0.0:
		_shoot()


func _shoot() -> void:
	ammo -= 1
	shoot_cooldown = SHOOT_COOLDOWN_TIME
	ammo_changed.emit(ammo)

	# Reemplaza (no suma) la velocidad: impulso consistente sin importar la caída.
	velocity.y = SHOOT_RECOIL

	if bullet_scene:
		var bullet = bullet_scene.instantiate()
		bullet.impact_tint = get_current_bioma_tint()
		# Hijo del PADRE del jugador, no del jugador: si no, el proyectil
		# se movería con él.
		get_parent().add_child(bullet)
		bullet.global_position = gun_point.global_position


# Munición separada de las balas a propósito: si compartiera el ammo del
# arma, quedarte sin balas (justo lo que la espada resuelve) te dejaría
# también sin espada. Se recarga sola con el tiempo.

func _handle_sword_recharge(delta: float) -> void:
	if not has_sword or sword_charges >= MAX_SWORD_CHARGES:
		return

	sword_recharge_timer += delta
	if sword_recharge_timer >= SWORD_RECHARGE_TIME:
		sword_recharge_timer = 0.0
		sword_charges += 1
		sword_charges_changed.emit(sword_charges)


func _handle_sword_throw() -> void:
	if Input.is_action_just_pressed("throw_sword") and has_sword and sword_charges > 0:
		_throw_sword()


func _throw_sword() -> void:
	sword_charges -= 1
	sword_charges_changed.emit(sword_charges)

	# Empuje hacia el lado opuesto: recupera aire horizontal contra el jefe
	# si te quedaste en el piso sin balas. knockback_timer bloquea el
	# movimiento un instante para que el empuje se note.
	velocity.x = -facing * SWORD_RECOIL_SPEED
	knockback_timer = SWORD_RECOIL_DURATION

	if sword_scene:
		var sword := sword_scene.instantiate()
		# direction ANTES de add_child: _ready() de la espada la usa para
		# orientar el sprite y corre apenas entra al árbol.
		sword.direction = facing
		sword.impact_tint = get_current_bioma_tint()
		get_parent().add_child(sword)
		sword.global_position = global_position


# La bomba se suelta en la posición del jugador; el daño en área lo maneja
# bomb.gd solo.

func _handle_bomb_drop() -> void:
	if Input.is_action_just_pressed("drop_bomb") and bomb_stock > 0:
		_drop_bomb()


## Fondo del CollisionShape2D del player (los pies), no el origen del nodo.
const FEET_OFFSET_Y := 20.0

## Offset para que la bomba quede pegada al piso en vez de flotar a la
## altura del centro del player.
const BOMB_SPAWN_OFFSET_Y := 6.0

func _drop_bomb() -> void:
	bomb_stock -= 1
	bomb_stock_changed.emit(bomb_stock)

	if bomb_scene:
		var bomb := bomb_scene.instantiate()
		get_parent().add_child(bomb)
		bomb.global_position = global_position + Vector2(0.0, BOMB_SPAWN_OFFSET_Y)


## La llama la tienda al comprar una bomba (consumible, se puede repetir).
func add_bomb() -> void:
	bomb_stock += 1
	bomb_stock_changed.emit(bomb_stock)


## La llama la tienda al comprar la espada (desbloqueo único por partida).
func unlock_sword() -> void:
	has_sword = true
	sword_charges = MAX_SWORD_CHARGES
	sword_charges_changed.emit(sword_charges)


func stomp() -> void:
	ammo = MAX_AMMO
	ammo_changed.emit(ammo)
	velocity.y = STOMP_BOUNCE


## La llama la tienda al comprar un corazón. Con vida llena sube el máximo
## en vez de desperdiciarse.
func add_heart() -> void:
	if health >= max_health:
		max_health += 1
		max_health_changed.emit(max_health)

	health = mini(health + 1, max_health)
	health_changed.emit(health)


func take_damage(source_position: Vector2) -> void:
	# Invulnerabilidad temporal: sin esto, un enemigo en contacto varios
	# frames seguidos quitaría toda la vida.
	if is_dead or is_hit:
		return

	health -= 1
	health_changed.emit(health)
	_spawn_damage_burst()

	if health <= 0:
		_die()
		return

	_apply_knockback(source_position)
	shake_camera(0.65)
	_play_hit()


func _spawn_damage_burst() -> void:
	var burst := DAMAGE_BURST_SCENE.instantiate()
	get_parent().add_child(burst)
	burst.global_position = global_position


func _apply_knockback(source_position: Vector2) -> void:
	# signf(0.0) da 0.0 (golpe desde el centro): forzamos una dirección
	# para no dejar al jugador sin empujón.
	var direction := signf(global_position.x - source_position.x)
	if direction == 0.0:
		direction = 1.0

	velocity.x = direction * KNOCKBACK_SPEED
	velocity.y = KNOCKBACK_UP
	knockback_timer = KNOCKBACK_DURATION


func _play_hit() -> void:
	is_hit = true
	anim_sprite.play("hit")

	# Parpadeo: señal visual de que no recibe daño en este momento.
	var tween := create_tween()
	tween.set_loops(4)
	tween.tween_property(anim_sprite, "modulate:a", 0.2, 0.07)
	tween.tween_property(anim_sprite, "modulate:a", 1.0, 0.07)

	await get_tree().create_timer(HIT_DURATION).timeout

	is_hit = false
	anim_sprite.modulate.a = 1.0


func _die() -> void:
	is_dead = true
	player_died.emit()
	hide()


func _on_stomp_area_body_entered(body: Node2D) -> void:
	# Solo es stomp si venimos cayendo (velocity.y > 0): así no rebotamos
	# al chocar de costado o desde abajo.
	if body.is_in_group("enemies") and velocity.y > 0:
		# Al jefe el stomp no le hace daño (solo balas o espada), pero el
		# salto sigue sirviendo de trampolín y recarga munición.
		if not body.is_in_group("boss"):
			body.take_damage(1)
		stomp()


# En un juego sobre caer, lo importante está siempre debajo. Desplazamos
# el foco hacia abajo en proporción a la velocidad de caída para dar más
# tiempo de reacción. move_toward() interpola suave en vez de saltar.

func _update_camera_lookahead(delta: float) -> void:
	var fall_ratio := clampf(velocity.y / MAX_FALL_SPEED, 0.0, 1.0)
	var target_offset := fall_ratio * LOOKAHEAD_MAX

	# Extender rápido, volver lento: evita el tirón al aterrizar.
	var speed := LOOKAHEAD_EXTEND_SPEED if target_offset > _lookahead_y else LOOKAHEAD_RETRACT_SPEED
	_lookahead_y = move_toward(_lookahead_y, target_offset, speed * delta)

	shake_trauma = maxf(0.0, shake_trauma - SHAKE_DECAY * delta)
	# Lineal (no al cuadrado): al cuadrado apagaba casi todo el rango.
	var shake := Vector2(
		randf_range(-1.0, 1.0) * SHAKE_MAX_OFFSET * shake_trauma,
		randf_range(-1.0, 1.0) * SHAKE_MAX_OFFSET * shake_trauma
	)
	camera.offset = Vector2(shake.x, _lookahead_y + shake.y)


## Suma "trauma" de shake (0.0 a 1.0). Lo llaman el daño, el aterrizaje
## fuerte y la bomba.
func shake_camera(amount: float) -> void:
	shake_trauma = clampf(shake_trauma + amount, 0.0, 1.0)


# Encadenar muertes sin tocar el piso construye el combo. Aterrizar lo resetea.

func _on_enemy_defeated() -> void:
	if is_dead or is_on_floor():
		return

	combo += 1
	max_combo = maxi(max_combo, combo)
	combo_changed.emit(combo)

	# Cada baja en el aire devuelve una bala: es lo que sostiene el disparo
	# sin aterrizar (el stomp ya recarga todo por su cuenta).
	if ammo < MAX_AMMO:
		ammo = mini(ammo + COMBO_AMMO_REWARD, MAX_AMMO)
		ammo_changed.emit(ammo)


func _track_landing() -> void:
	# Comparamos contra el frame anterior para detectar el instante exacto
	# del aterrizaje.
	var just_landed := is_on_floor() and not was_on_floor
	if just_landed:
		if combo > 0:
			combo = 0
			combo_changed.emit(combo)

		# Proporcional a qué tan rápido veníamos cayendo.
		var landing_strength := clampf(_pre_move_velocity_y / MAX_FALL_SPEED, 0.0, 1.0)
		shake_camera(landing_strength * 0.55)
		_spawn_landing_dust()

	was_on_floor = is_on_floor()


## Teñido del color del bioma actual: el material del polvo es blanco puro,
## así que modulate lo tiñe exacto sin una escena por bioma.
func _spawn_landing_dust() -> void:
	if not landing_dust_scene:
		return

	var dust := landing_dust_scene.instantiate()
	get_parent().add_child(dust)
	dust.global_position = global_position + Vector2(0.0, FEET_OFFSET_Y)
	dust.modulate = get_current_bioma_tint()


## Blanco por default (sin ChunkSpawner o en el chunk 0): cualquier
## partícula ambiental puede pedir el tinte sin repetir el chequeo de null.
func get_current_bioma_tint() -> Color:
	if not chunk_spawner:
		return Color.WHITE
	return chunk_spawner.get_bioma_tint_at(global_position.y)
