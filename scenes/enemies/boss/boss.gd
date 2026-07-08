# Hereda gravedad y take_damage() de enemy_base.gd.
extends "res://scenes/enemies/enemy_base.gd"

# BOSS
# Persigue la posición del jugador a paso lento y cada tanto
# hace una embestida horizontal rápida.

@export var move_speed: float = 60.0
@export var charge_speed: float = 260.0
@export var charge_telegraph_time: float = 0.5
@export var charge_duration: float = 0.6
@export var charge_cooldown: float = 2.0

# Después de toda embestida el jefe se aleja antes de retomar el ciclo normal.
@export var retreat_speed: float = 70.0
@export var retreat_duration: float = 1.0

# Escena de impacto al chocar contra una pared durante la embestida.
const WALL_IMPACT_SCENE := preload("res://scenes/effects/wall_impact.tscn")

# Mitad del ancho de la CollisionShape2D del cuerpo (48px) — ubica
# el impacto en el borde delantero del jefe, no en su centro de masa.
const WALL_IMPACT_OFFSET_X := 24.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var hitbox: Area2D = $Hitbox

# Lo asigna el ChunkSpawner por código al instanciar el boss.
var player_ref: CharacterBody2D

var charge_timer: float = 0.0
var is_charging: bool = false
var is_telegraphing: bool = false
var charge_direction: float = 1.0

# Flag para que el ScreenShake ocurra una sola vez por embestida.
var _wall_hit_this_charge: bool = false

var is_retreating: bool = false

# Referencia al tween del parpadeo de daño para poder cortarlo si
# llega un golpe nuevo antes de que termine el anterior.
var _hit_flash_tween: Tween


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("boss")
	if sprite.sprite_frames:
		sprite.play("idle")
	charge_timer = charge_cooldown


func _physics_process(delta: float) -> void:
	super(delta)

	if is_dead:
		return

	if is_charging and not _wall_hit_this_charge and is_on_wall():
		_wall_hit_this_charge = true
		if player_ref and player_ref.has_method("shake_camera"):
			player_ref.shake_camera(0.75)
		_spawn_wall_impact()

	_check_hitbox_overlap()
	_update_attack_timer(delta)

	if is_charging:
		velocity.x = charge_direction * charge_speed
	elif is_retreating:
		# Se retrae hacia el lado opuesto de donde chocó.
		velocity.x = -charge_direction * retreat_speed
	elif not is_telegraphing and player_ref:
		var to_player := player_ref.global_position.x - global_position.x
		velocity.x = signf(to_player) * move_speed
	else:
		velocity.x = 0.0

	sprite.flip_h = velocity.x < 0.0

	if sprite.sprite_frames:
		sprite.play("run" if velocity.x != 0.0 else "idle")


func _update_attack_timer(delta: float) -> void:
	# is_retreating frena el timer.
	if is_telegraphing or is_charging or is_retreating:
		return
	charge_timer -= delta
	if charge_timer <= 0.0:
		_start_telegraph()


# EMBESTIDA
# Fase 1: telegraph (se queda quieto un instante avisando).
# Fase 2: dash horizontal a alta velocidad.
# Los await no bloquean el juego, y cada uno chequea is_dead al volver
# por si el boss murió mientras la corrutina esperaba.

func _start_telegraph() -> void:
	is_telegraphing = true

	if player_ref:
		charge_direction = signf(player_ref.global_position.x - global_position.x)
		if charge_direction == 0.0:
			charge_direction = 1.0

	await get_tree().create_timer(charge_telegraph_time).timeout
	if is_dead:
		return

	is_telegraphing = false
	_start_charge()


func _start_charge() -> void:
	is_charging = true
	_wall_hit_this_charge = false

	await get_tree().create_timer(charge_duration).timeout
	if is_dead:
		return

	is_charging = false

	# Siempre retrocede después de embestir.
	_start_retreat()


func _start_retreat() -> void:
	is_retreating = true

	await get_tree().create_timer(retreat_duration).timeout
	if is_dead:
		return

	is_retreating = false
	charge_timer = charge_cooldown


# Sobreescribe enemy_base.gd para agregar la señal de combo por
# golpe. el daño y la muerte los sigue resolviendo el take_damage() heredado.
func take_damage(amount: int) -> void:
	super(amount)
	if not is_dead:
		EventBus.boss_hit.emit()
		_play_hit_flash()


# Parpadeo al recibir daño.
func _play_hit_flash() -> void:
	if _hit_flash_tween:
		_hit_flash_tween.kill()

	sprite.modulate.a = 1.0
	_hit_flash_tween = create_tween()
	_hit_flash_tween.set_loops(4)
	_hit_flash_tween.tween_property(sprite, "modulate:a", 0.2, 0.07)
	_hit_flash_tween.tween_property(sprite, "modulate:a", 1.0, 0.07)


func _spawn_wall_impact() -> void:
	var parent := get_parent()
	if not parent:
		return

	var impact := WALL_IMPACT_SCENE.instantiate()
	parent.add_child(impact)
	impact.global_position = global_position + Vector2(charge_direction * WALL_IMPACT_OFFSET_X, 0.0)


func _die() -> void:
	# Aviso al GameManager (EventBus).
	EventBus.boss_defeated.emit()
	super()


func _check_hitbox_overlap() -> void:
	for body in hitbox.get_overlapping_bodies():
		# El stomp no le hace daño y el jefe no daña al jugador.
		if body.is_in_group("player") and body.velocity.y <= 0:
			body.take_damage(global_position)
