extends CharacterBody2D

# =============================================================
# CONSTANTES
# =============================================================

## Fuerza de gravedad en píxeles/segundo². Cuanto más alto,
## más pesado se siente el personaje.
const GRAVITY := 900.0

## Velocidad máxima de caída. Sin este límite, la aceleración
## acumulada haría que el personaje caiga infinitamente rápido.
const MAX_FALL_SPEED := 520.0

## Velocidad de movimiento horizontal (píxeles/segundo).
const MOVE_SPEED := 180.0

## Impulso vertical que recibe el jugador al disparar.
## NEGATIVO porque en Godot el eje Y crece hacia abajo,
## entonces para ir hacia arriba necesitamos un valor negativo.
const SHOOT_RECOIL := -300.0

## Pequeño rebote hacia arriba cuando pisamos un enemigo.
const STOMP_BOUNCE := -160.0

## Máximo de balas que el jugador puede tener a la vez.
const MAX_AMMO := 5


# =============================================================
# VARIABLES DE ESTADO
# =============================================================

var ammo: int = MAX_AMMO

## Arranca en 3 pero no es constante: puede crecer en la run si comprás
## un corazón estando con vida llena.
var max_health: int = 3
var health: int = max_health
var is_dead: bool = false

## Mientras is_hit es true, no recibe daño ni cambia animación.
## Esto evita que un solo contacto quite múltiples vidas.
var is_hit: bool = false

## Duración del estado de invulnerabilidad tras recibir daño.
const HIT_DURATION := 0.6

## Partícula de impacto al recibir daño. Siempre roja, no se tiñe por
## bioma (acá el color es la señal de gameplay, igual que en el jefe).
const DAMAGE_BURST_SCENE := preload("res://scenes/effects/damage_burst.tscn")

## Velocidad del empujón horizontal al recibir daño, alejándose de
## quien golpeó. Sin esto, quedarse pegado a un enemigo (sobre todo
## el jefe) encadena golpes sin poder reaccionar.
const KNOCKBACK_SPEED := 220.0

## Pequeño impulso hacia arriba junto con el empujón: además de alejarte,
## te vuelve a poner en el aire un instante — una changüí extra para
## reaccionar incluso si te quedaste sin balas.
const KNOCKBACK_UP := -140.0

## Cuánto dura el empujón antes de que el jugador recupere el control
## del movimiento horizontal. Deliberadamente más corto que HIT_DURATION:
## la invulnerabilidad dura más que la pérdida de control.
const KNOCKBACK_DURATION := 0.15
var knockback_timer: float = 0.0

## Cooldown de disparo: evita que el jugador dispare 60 veces
## por segundo si mantiene la tecla apretada entre frames.
var shoot_cooldown: float = 0.0
const SHOOT_COOLDOWN_TIME := 0.15

## Cantidad de enemigos eliminados en el aire sin tocar el piso.
## Se resetea apenas el jugador aterriza, igual que en Downwell.
var combo: int = 0

## A diferencia de combo, nunca se resetea: queda para mostrar en
## las pantallas de fin de partida.
var max_combo: int = 0

## Guardamos el estado de "piso" del frame anterior para detectar
## el instante exacto de aterrizaje (transición false → true).
var was_on_floor: bool = true

## velocity.y de este frame justo antes de move_and_slide(): al
## aterrizar, move_and_slide() ya frenó la velocidad a 0, así que sin
## esto no habría forma de saber qué tan fuerte veníamos cayendo.
var _pre_move_velocity_y: float = 0.0

## Desplazamiento máximo de cámara hacia abajo, en píxeles.
## Cuanto más rápido cae el jugador, más pozo se ve debajo suyo.
const LOOKAHEAD_MAX := 90.0

## Velocidad (px/s) a la que la cámara se extiende hacia abajo
## cuando el objetivo sube. Rápida para reaccionar a una caída fuerte.
const LOOKAHEAD_EXTEND_SPEED := 500.0

## Velocidad (px/s) a la que la cámara vuelve cuando el objetivo baja
## (por ejemplo al aterrizar). Deliberadamente más lenta que la de
## extender: al aterrizar, velocity.y cae a 0 de golpe, y si la cámara
## reaccionara igual de rápido se siente como un tirón hacia arriba.
const LOOKAHEAD_RETRACT_SPEED := 120.0

## Lookahead ya suavizado, sin el shake mezclado. Antes usábamos
## camera.offset.y directamente como este estado, pero mezclar el
## shake ahí rompía el move_toward() del frame siguiente.
var _lookahead_y: float = 0.0

## Cuántas balas devuelve cada baja del combo (matar en el aire,
## de stomp o de bala). Es lo que le da un propósito concreto al
## combo: te permite seguir disparando sin aterrizar.
const COMBO_AMMO_REWARD := 1

# =============================================================
# SCREEN SHAKE
# "Trauma" que decae solo con el tiempo en vez de una sacudida fija:
# golpes seguidos se acumulan (hasta el tope de 1.0) en vez de que el
# último pisotee al anterior.
# =============================================================

var shake_trauma: float = 0.0
const SHAKE_DECAY := 2.5
const SHAKE_MAX_OFFSET := 26.0

## Máximo de cargas de espada. Se desbloquea comprándola en la tienda.
const MAX_SWORD_CHARGES := 2

## Se recarga sola con el tiempo, no con combo/stomp: es la herramienta
## de rescate cuando te quedaste sin balas y sin poder matar nada.
const SWORD_RECHARGE_TIME := 4.0

## Empuje horizontal opuesto al lanzar la espada (igual de idea que el
## recoil vertical del disparo, pero de costado).
const SWORD_RECOIL_SPEED := 260.0

## Cuánto dura el empuje antes de que _handle_horizontal_movement()
## retome el control. Sin esto, el recoil dura un solo frame: el
## input horizontal (o su ausencia) lo pisa apenas se vuelve a leer.
const SWORD_RECOIL_DURATION := 0.2

var has_sword: bool = false
var sword_charges: int = 0
var sword_recharge_timer: float = 0.0

## Última dirección horizontal en la que se movió (1 = derecha, -1 =
## izquierda). Sin esto, tirar la espada parado quieto no tendría
## hacia dónde apuntar.
var facing: float = 1.0

## Consumible: a diferencia de la espada (desbloqueo único), cada
## bomba se compra por separado en la tienda.
var bomb_stock: int = 0


# =============================================================
# REFERENCIAS A NODOS HIJOS
# =============================================================

@onready var gun_point: Marker2D = $GunPoint
@onready var stomp_area: Area2D = $StompArea
@onready var anim_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var camera: Camera2D = $Camera2D


# =============================================================
# ESCENAS Y REFERENCIAS ASIGNADAS DESDE EL INSPECTOR
# =============================================================

@export var bullet_scene: PackedScene
@export var sword_scene: PackedScene
@export var bomb_scene: PackedScene
@export var landing_dust_scene: PackedScene

## Para preguntarle de qué color es el bioma actual y teñir el
## polvo de aterrizaje acorde, en vez de un gris fijo.
@export var chunk_spawner: ChunkSpawner


# =============================================================
# SEÑALES
# La UI (HUD) las escucha para actualizarse sin que el Player
# necesite conocerla.
# =============================================================

signal health_changed(new_health: int)
signal max_health_changed(new_max_health: int)
signal ammo_changed(new_ammo: int)
signal sword_charges_changed(new_charges: int)
signal bomb_stock_changed(new_stock: int)
signal combo_changed(new_combo: int)
signal player_died


# =============================================================
# _ready()
# Configuramos los límites de la cámara aquí. limit_left/right
# coinciden con el ancho del viewport (1000), no con el ancho del
# pozo (480): así la vista queda anclada mostrando el pozo centrado
# con el HUD en los márgenes, sin scrollear a los costados.
# El eje Y no tiene límites: el juego es infinito hacia abajo.
# =============================================================

func _ready() -> void:
	camera.limit_left = 0
	camera.limit_right = 1000

	# Nos suscribimos al bus global para saber cuándo muere un enemigo,
	# sin importar si lo matamos con stomp o de un disparo.
	EventBus.enemy_defeated.connect(_on_enemy_defeated)

	# El mismo handler sirve para los golpes no letales al jefe: misma
	# recompensa (combo + bala si estamos en el aire), sin duplicar lógica.
	EventBus.boss_hit.connect(_on_enemy_defeated)


func _physics_process(delta: float) -> void:
	if is_dead:
		return

	_apply_gravity(delta)

	# Mientras dura el empujón, ignoramos el input horizontal para que
	# el knockback se sienta (si no, _handle_horizontal_movement lo
	# pisaría en el mismo frame).
	if knockback_timer > 0.0:
		knockback_timer -= delta
	else:
		_handle_horizontal_movement()

	_handle_shoot_cooldown(delta)
	_handle_shooting()
	_handle_sword_recharge(delta)
	_handle_sword_throw()
	_handle_bomb_drop()

	# Guardamos velocity.y antes de move_and_slide(): al aterrizar ya
	# viene frenada a 0 y sin esto no sabríamos qué tan fuerte caíamos.
	_pre_move_velocity_y = velocity.y
	move_and_slide()
	_update_camera_lookahead(delta)
	_track_landing()
	_update_animation()


# =============================================================
# ANIMACIÓN
# =============================================================

func _update_animation() -> void:
	# Si estamos en el estado de hit, no interrumpimos la animación.
	if is_hit:
		return

	# flip_h usa "facing" (hacia dónde apuntás) y no velocity.x: si no,
	# cualquier empujón horizontal (knockback, recoil de la espada) te
	# hace mirar para el lado del empujón en vez del lado al que apuntabas.
	anim_sprite.flip_h = facing < 0.0

	if velocity.x != 0:
		anim_sprite.play("run")
	else:
		anim_sprite.play("idle")


# =============================================================
# GRAVEDAD
# =============================================================

func _apply_gravity(delta: float) -> void:
	velocity.y += GRAVITY * delta
	# Tope de caída: sin esto la aceleración se acumula sin límite.
	velocity.y = minf(velocity.y, MAX_FALL_SPEED)


# =============================================================
# MOVIMIENTO HORIZONTAL
# =============================================================

func _handle_horizontal_movement() -> void:
	var direction := Input.get_axis("ui_left", "ui_right")
	velocity.x = direction * MOVE_SPEED
	# Recordamos la última dirección para orientar el sprite y la espada
	# incluso cuando el jugador está quieto.
	if direction != 0.0:
		facing = direction


# =============================================================
# COOLDOWN DE DISPARO
# =============================================================

func _handle_shoot_cooldown(delta: float) -> void:
	if shoot_cooldown > 0.0:
		shoot_cooldown -= delta


# =============================================================
# DISPARO
# =============================================================

func _handle_shooting() -> void:
	if Input.is_action_just_pressed("shoot") and ammo > 0 and shoot_cooldown <= 0.0:
		_shoot()


func _shoot() -> void:
	ammo -= 1
	shoot_cooldown = SHOOT_COOLDOWN_TIME
	ammo_changed.emit(ammo)

	# El recoil REEMPLAZA la velocidad vertical (no la suma): así el
	# impulso es consistente sin importar a qué velocidad venías cayendo.
	velocity.y = SHOOT_RECOIL

	if bullet_scene:
		var bullet = bullet_scene.instantiate()
		bullet.impact_tint = get_current_bioma_tint()
		# Lo agregamos como hijo del PADRE del jugador (la escena del juego),
		# no como hijo del jugador. Si lo agregáramos al jugador,
		# el proyectil se movería con él.
		get_parent().add_child(bullet)
		# Lo posicionamos en el punto de disparo del jugador.
		bullet.global_position = gun_point.global_position


# =============================================================
# ESPADA (comprada en la tienda)
# Munición separada de las balas a propósito: si compartiera el
# ammo del arma, quedarte sin balas (justo la situación que la
# espada existe para resolver) también te dejaría sin espada.
# Se recarga sola con el tiempo, nunca con combo/stomp.
# =============================================================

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

	# Empuje hacia el lado OPUESTO al que se tira: es la herramienta
	# para recuperar aire horizontal contra el jefe si te quedaste
	# parado en el piso sin balas para el recoil vertical.
	# knockback_timer bloquea _handle_horizontal_movement() por un
	# instante — sin esto, el propio input (o la falta de input)
	# pisa esta velocidad en el frame siguiente y el empuje no se nota.
	velocity.x = -facing * SWORD_RECOIL_SPEED
	knockback_timer = SWORD_RECOIL_DURATION

	if sword_scene:
		var sword := sword_scene.instantiate()
		# direction ANTES de add_child: _ready() de sword_projectile.gd
		# usa direction para orientar el sprite, y corre apenas se
		# agrega al árbol — asignarlo después deja la rotación pegada
		# al valor default (derecha), sin importar hacia dónde se tiró.
		sword.direction = facing
		sword.impact_tint = get_current_bioma_tint()
		get_parent().add_child(sword)
		sword.global_position = global_position


# =============================================================
# BOMBA (comprada en la tienda, consumible)
# Se suelta en la posición del jugador, no se dispara: el daño en
# área lo maneja bomb.gd solo, este código apenas la instancia.
# =============================================================

func _handle_bomb_drop() -> void:
	if Input.is_action_just_pressed("drop_bomb") and bomb_stock > 0:
		_drop_bomb()


## Fondo del CollisionShape2D del player (position.y=6 + mitad de su
## alto, 14) — donde están los pies, en vez del origen del nodo (que
## queda más arriba, cerca de la cabeza).
const FEET_OFFSET_Y := 20.0

## Offset vertical para que la bomba quede pegada al piso en vez de
## flotar a la altura del centro del player. El sprite de la bomba
## mide 32px de alto ya escalado y se centra en su propio origen, así
## que hay que bajarlo la mitad (16) para que la base quede en
## FEET_OFFSET_Y — más 2px de superposición, igual que se hace con
## los pies de los enemigos, para que no quede ni un pixel flotando.
const BOMB_SPAWN_OFFSET_Y := 6.0

func _drop_bomb() -> void:
	bomb_stock -= 1
	bomb_stock_changed.emit(bomb_stock)

	if bomb_scene:
		var bomb := bomb_scene.instantiate()
		get_parent().add_child(bomb)
		bomb.global_position = global_position + Vector2(0.0, BOMB_SPAWN_OFFSET_Y)


## Llamado por la tienda al comprar una bomba. A diferencia de la
## espada, se puede comprar de nuevo (consumible, no desbloqueo único).
func add_bomb() -> void:
	bomb_stock += 1
	bomb_stock_changed.emit(bomb_stock)


## Llamado por la tienda al comprar la espada. Desbloqueo único por
## partida: comprarla de nuevo no tendría efecto (has_sword ya es true).
func unlock_sword() -> void:
	has_sword = true
	sword_charges = MAX_SWORD_CHARGES
	sword_charges_changed.emit(sword_charges)


# =============================================================
# STOMP (pisar enemigos)
# Llamada desde _on_stomp_area_body_entered cuando detectamos
# que pisamos un enemigo mientras caemos.
# =============================================================

func stomp() -> void:
	# Recargamos todas las balas.
	ammo = MAX_AMMO
	ammo_changed.emit(ammo)

	# Pequeño rebote hacia arriba para que se sienta satisfactorio.
	velocity.y = STOMP_BOUNCE


# =============================================================
# CORAZÓN (comprado en la tienda)
# Si ya estás con vida llena, el corazón no se desperdicia: sube
# el máximo en vez de curar, así siempre vale la pena comprarlo.
# =============================================================

func add_heart() -> void:
	if health >= max_health:
		max_health += 1
		max_health_changed.emit(max_health)

	health = mini(health + 1, max_health)
	health_changed.emit(health)


# =============================================================
# RECIBIR DAÑO
# =============================================================

func take_damage(source_position: Vector2) -> void:
	# Si ya estamos en estado de hit o muertos, ignoramos el daño.
	# Esto es invulnerabilidad temporal — sin esto, un enemigo
	# que toca al player varios frames seguidos quitaría toda la vida.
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

	# Disparamos la animación y el período de invulnerabilidad.
	_play_hit()


func _spawn_damage_burst() -> void:
	var burst := DAMAGE_BURST_SCENE.instantiate()
	get_parent().add_child(burst)
	burst.global_position = global_position


func _apply_knockback(source_position: Vector2) -> void:
	# signf(0.0) da 0.0 (golpe justo desde el centro) — forzamos una
	# dirección para no dejar al jugador sin empujón en ese caso.
	var direction := signf(global_position.x - source_position.x)
	if direction == 0.0:
		direction = 1.0

	velocity.x = direction * KNOCKBACK_SPEED
	velocity.y = KNOCKBACK_UP
	knockback_timer = KNOCKBACK_DURATION


func _play_hit() -> void:
	is_hit = true
	anim_sprite.play("hit")

	# Parpadeo mientras dura la invulnerabilidad: la señal visual de
	# que el jugador no recibe daño en este momento.
	var tween := create_tween()
	tween.set_loops(4)
	tween.tween_property(anim_sprite, "modulate:a", 0.2, 0.07)
	tween.tween_property(anim_sprite, "modulate:a", 1.0, 0.07)

	await get_tree().create_timer(HIT_DURATION).timeout

	is_hit = false
	anim_sprite.modulate.a = 1.0  # Aseguramos que el sprite vuelva a ser opaco


func _die() -> void:
	is_dead = true
	player_died.emit()
	# El GameManager escucha player_died para mostrar el Game Over.
	hide()


# =============================================================
# CALLBACK DEL STOMP AREA
# =============================================================

func _on_stomp_area_body_entered(body: Node2D) -> void:
	# Solo es stomp si venimos cayendo (velocity.y > 0): así no rebotamos
	# al chocar un enemigo de costado o desde abajo.
	if body.is_in_group("enemies") and velocity.y > 0:
		# Al jefe no se le hace daño saltándole en la cabeza (solo con
		# balas o espada) — pero el salto sigue siendo un trampolín
		# válido: recarga munición igual que con cualquier otro stomp.
		if not body.is_in_group("boss"):
			body.take_damage(1)
		stomp()


# =============================================================
# CÁMARA CON LOOKAHEAD
# En un juego sobre caer, lo importante está siempre debajo del
# jugador. Desplazamos el foco de la cámara hacia abajo en proporción
# a la velocidad de caída, para que a mayor velocidad haya más
# tiempo de reacción ante lo que viene. move_toward() interpola
# suave en vez de saltar de golpe cuando la velocidad cambia.
# =============================================================

func _update_camera_lookahead(delta: float) -> void:
	var fall_ratio := clampf(velocity.y / MAX_FALL_SPEED, 0.0, 1.0)
	var target_offset := fall_ratio * LOOKAHEAD_MAX

	# Extender es rápido, volver es lento — evita el tirón al aterrizar.
	var speed := LOOKAHEAD_EXTEND_SPEED if target_offset > _lookahead_y else LOOKAHEAD_RETRACT_SPEED
	_lookahead_y = move_toward(_lookahead_y, target_offset, speed * delta)

	shake_trauma = maxf(0.0, shake_trauma - SHAKE_DECAY * delta)
	# Antes iba al cuadrado (trauma*trauma), pero eso apagaba casi todo
	# el rango — un golpe de trauma 0.5 quedaba en 25% de fuerza real.
	# Lineal para que se note más en toda la escala.
	var shake := Vector2(
		randf_range(-1.0, 1.0) * SHAKE_MAX_OFFSET * shake_trauma,
		randf_range(-1.0, 1.0) * SHAKE_MAX_OFFSET * shake_trauma
	)
	camera.offset = Vector2(shake.x, _lookahead_y + shake.y)


## Suma "trauma" de shake (0.0 a 1.0, se acumula con lo que ya había).
## Lo llaman el daño recibido, el aterrizaje fuerte y la bomba.
func shake_camera(amount: float) -> void:
	shake_trauma = clampf(shake_trauma + amount, 0.0, 1.0)


# =============================================================
# COMBO
# Encadenar muertes sin tocar el piso construye el combo. Aterrizar
# lo resetea, sin importar si veníamos con combo o no.
# =============================================================

func _on_enemy_defeated() -> void:
	if is_dead or is_on_floor():
		return

	combo += 1
	max_combo = maxi(max_combo, combo)
	combo_changed.emit(combo)

	# El combo es lo que te permite sostener el disparo sin aterrizar:
	# cada baja en el aire (de stomp o de bala) devuelve una bala.
	# El stomp ya recarga todo por su cuenta (stomp() más abajo),
	# así que esto principalmente premia matar de un disparo sin bajar.
	if ammo < MAX_AMMO:
		ammo = mini(ammo + COMBO_AMMO_REWARD, MAX_AMMO)
		ammo_changed.emit(ammo)


func _track_landing() -> void:
	# Comparamos contra el frame anterior para detectar el instante
	# exacto en que aterrizamos (no mientras seguimos apoyados).
	var just_landed := is_on_floor() and not was_on_floor
	if just_landed:
		if combo > 0:
			combo = 0
			combo_changed.emit(combo)

		# Proporcional a qué tan rápido venías cayendo: un salto corto
		# apenas se nota, una caída a máxima velocidad sacude de verdad.
		var landing_strength := clampf(_pre_move_velocity_y / MAX_FALL_SPEED, 0.0, 1.0)
		shake_camera(landing_strength * 0.55)
		_spawn_landing_dust()

	was_on_floor = is_on_floor()


## Teñido del mismo color que el piso/bioma actual (no un gris fijo):
## el material del polvo es blanco puro, así que modulate lo tiñe
## exacto sin necesitar una escena por bioma.
func _spawn_landing_dust() -> void:
	if not landing_dust_scene:
		return

	var dust := landing_dust_scene.instantiate()
	get_parent().add_child(dust)
	dust.global_position = global_position + Vector2(0.0, FEET_OFFSET_Y)
	dust.modulate = get_current_bioma_tint()


## Blanco por default (sin ChunkSpawner asignado, o en el chunk 0
## antes de entrar al primer bioma) — así toda partícula ambiental
## puede pedir el tinte actual sin repetir el chequeo de null.
func get_current_bioma_tint() -> Color:
	if not chunk_spawner:
		return Color.WHITE
	return chunk_spawner.get_bioma_tint_at(global_position.y)
