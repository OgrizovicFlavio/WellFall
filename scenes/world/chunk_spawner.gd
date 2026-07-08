extends Node2D
class_name ChunkSpawner

# =============================================================
# CHUNK SPAWNER
# Genera el mundo proceduralmente mientras el jugador cae.
# Cada chunk tiene paredes laterales, plataformas y enemigos.
# =============================================================

## Múltiplo exacto de TILE_SIZE (12 × 32). Si no lo fuera, el patrón de
## ladrillo de las paredes quedaría cortado a mitad de tile en cada
## borde de chunk, generando una costura visible cada CHUNK_HEIGHT px.
const CHUNK_HEIGHT  := 384.0
const PIT_WIDTH     := 480.0   # Ancho del pozo en sí (paredes + área jugable)
const VIEWPORT_WIDTH := 1000.0 # Igual al viewport. El HUD vive en el margen sobrante.
const PIT_OFFSET_X  := (VIEWPORT_WIDTH - PIT_WIDTH) / 2.0  # Centra el pozo en el viewport.
const WALL_WIDTH    := 32.0    # 16px tile × escala 2x = 32px en el mundo
const TILE_SIZE     := 32      # Tamaño efectivo de cada tile en el mundo (a escala 2x)
const CHUNKS_AHEAD  := 4
const CHUNKS_BEHIND := 2

# Área jugable entre las dos paredes
const PLAY_MIN_X := PIT_OFFSET_X + WALL_WIDTH
const PLAY_MAX_X := PIT_OFFSET_X + PIT_WIDTH - WALL_WIDTH

# El pozo no es infinito: son BIOMA_COUNT tramos de BIOMA_CHUNK_LENGTH
# chunks cada uno (el chunk 0 es la sala inicial, no cuenta como bioma),
# y termina en una arena cerrada con el jefe final.
const BIOMA_CHUNK_LENGTH := 10
const BIOMA_COUNT := 3
const FINAL_CHUNK_INDEX := 1 + BIOMA_CHUNK_LENGTH * BIOMA_COUNT

@export var player: CharacterBody2D
@export var static_enemy_scene: PackedScene
@export var patrol_enemy_scene: PackedScene
@export var wall_enemy_scene: PackedScene
@export var boss_scene: PackedScene

# Un set de animaciones por bioma (índice 0, 1, 2). El enemigo instanciado
# recibe el SpriteFrames correspondiente antes de entrar al árbol.
@export var bioma_static_frames: Array[SpriteFrames]
@export var bioma_patrol_frames: Array[SpriteFrames]

# El enemigo de pared recién aparece a partir del segundo bioma
# (bioma_index >= 1) — bioma_wall_frames[0] queda sin usar a propósito.
@export var bioma_wall_frames: Array[SpriteFrames]

# Velocidad de patrullaje por bioma: más lento al principio, más
# rápido cerca del final, para que la dificultad progrese de verdad.
# bioma_wall_speed[0] no se usa (el enemigo de pared no existe ahí).
@export var bioma_patrol_speed: Array[float] = [85.0, 100.0, 150.0]
@export var bioma_wall_speed: Array[float] = [0.0, 60.0, 100.0]

# Probabilidad, por pared y por chunk, de que aparezca cada cosa.
# Son mutuamente excluyentes: una pared con plataforma pegada nunca
# tiene también un enemigo pegado a esa misma pared.
@export_range(0.0, 1.0) var wall_platform_chance: float = 0.2
@export_range(0.0, 1.0) var wall_enemy_chance: float = 0.4

## Cuántos chunks quedan bloqueados en una pared después de que
## aparece una plataforma pegada a ella, antes de poder repetir.
@export var wall_platform_cooldown_chunks: int = 2

# Tinte de color por bioma (aplicado al chunk entero vía modulate,
# así que tiñe paredes, piso y enemigos de una sola vez).
@export var bioma_tints: Array[Color]
@export var boss_arena_tint: Color = Color.WHITE

# Punto de contacto con el piso en espacio local del enemigo (mitad
# de la altura del CollisionShape2D de 22px, sin offset propio).
# Todas las criaturas comparten este mismo cuerpo de colisión aunque
# su sprite tenga distinta altura de lienzo (16x16 los más chicos,
# 16x23 los humanoides) — por eso el offset del sprite se calcula
# dinámicamente en vez de ser un valor fijo por bioma.
const ENEMY_COLLISION_BOTTOM := 11.0
const ENEMY_FEET_OVERLAP := 2.0

# Texturas de tiles — se asignan desde el Inspector
# floor_textures: podés asignar floor_1, floor_2, floor_3, floor_4.
# Cada plataforma elige una al azar para dar variedad visual.
@export var floor_textures: Array[Texture2D]  # floor_1.png … floor_4.png

# Tiles de borde para las paredes del pozo. El borde "expuesto" de cada
# tile va del lado del área jugable: la pared izquierda muestra su cara
# derecha hacia el pozo → usa wall_right.png, y viceversa.
# Si en el editor se ven espejadas al revés, alcanza con intercambiar
# wall_left_texture y wall_right_texture.
@export var wall_left_texture: Texture2D
@export var wall_right_texture: Texture2D
@export var wall_top_left_texture: Texture2D
@export var wall_top_right_texture: Texture2D

## Puerta de la tienda, pegada a una pared una sola vez por partida.
@export var shop_door_texture: Texture2D
@export var shop_door_open_texture: Texture2D

var last_spawned_index: int = 0
var active_chunks: Array[Node2D] = []


func _ready() -> void:
	for i in range(CHUNKS_AHEAD):
		_spawn_chunk(i)
	last_spawned_index = CHUNKS_AHEAD - 1


func _process(_delta: float) -> void:
	if not player:
		return

	var player_chunk_index := int(player.global_position.y / CHUNK_HEIGHT)
	var target_index: int = mini(player_chunk_index + CHUNKS_AHEAD, FINAL_CHUNK_INDEX)

	while last_spawned_index < target_index:
		last_spawned_index += 1
		_spawn_chunk(last_spawned_index)

	for chunk: Node2D in active_chunks.duplicate():
		var chunk_bottom_y: float = chunk.position.y + CHUNK_HEIGHT
		var too_far_above: bool = chunk_bottom_y < player.global_position.y - (CHUNK_HEIGHT * CHUNKS_BEHIND)
		if too_far_above:
			chunk.queue_free()
			active_chunks.erase(chunk)


# =============================================================
# SPAWN CHUNK
# =============================================================

func _spawn_chunk(index: int) -> void:
	if index > FINAL_CHUNK_INDEX:
		return

	var chunk := Node2D.new()
	chunk.name = "Chunk_" + str(index)
	chunk.position.y = index * CHUNK_HEIGHT
	add_child(chunk)
	active_chunks.append(chunk)

	# Las paredes van en TODOS los chunks, incluyendo el inicial
	_create_walls(chunk, index)

	if index == 0:
		_create_starting_room(chunk)
		return

	if index == FINAL_CHUNK_INDEX:
		chunk.modulate = boss_arena_tint
		_create_boss_arena(chunk)
		return

	var bioma_index := _get_bioma_index(index)
	chunk.modulate = _get_bioma_tint(bioma_index)

	var platform_data := _add_platforms(chunk, index)
	_add_enemies(chunk, index, bioma_index, platform_data)

	# El chunk de la tienda no lleva plataforma/enemigo de pared: evita
	# que algo termine spawneado encima de la puerta.
	if index == SHOP_DOOR_CHUNK_INDEX:
		_add_shop_door(chunk)
	else:
		_add_wall_features(chunk, bioma_index, platform_data)


# =============================================================
# BIOMAS
# =============================================================

func _get_bioma_index(index: int) -> int:
	# División entera intencional: agrupa de a BIOMA_CHUNK_LENGTH chunks.
	@warning_ignore("integer_division")
	return clampi((index - 1) / BIOMA_CHUNK_LENGTH, 0, BIOMA_COUNT - 1)


## Usado por GameManager para el indicador de nivel del HUD.
func get_level_label(world_y: float) -> String:
	var index := int(world_y / CHUNK_HEIGHT)
	if index >= FINAL_CHUNK_INDEX:
		return "BOSS"
	return "LEVEL %d" % (_get_bioma_index(index) + 1)


## Usado por player.gd para teñir el polvo de aterrizaje del mismo
## color que el piso/bioma actual, en vez de un gris fijo.
func get_bioma_tint_at(world_y: float) -> Color:
	var index := int(world_y / CHUNK_HEIGHT)
	if index >= FINAL_CHUNK_INDEX:
		return boss_arena_tint
	return _get_bioma_tint(_get_bioma_index(index))


func _get_bioma_tint(bioma_index: int) -> Color:
	if bioma_index < 0 or bioma_index >= bioma_tints.size():
		return Color.WHITE
	return bioma_tints[bioma_index]


# =============================================================
# PAREDES LATERALES
# Dos franjas verticales de tiles de 32px que crean el "pozo".
# Son StaticBody2D con colisión, igual que las plataformas.
# Se arman con tiles discretos (no textura repetida) para que el
# patrón siempre calce exacto entre un chunk y el siguiente.
# =============================================================

func _create_walls(chunk: Node2D, index: int) -> void:
	# Solo el chunk inicial remata el tope de las paredes, porque
	# es donde el pozo "empieza" visualmente.
	var left_top: Texture2D = wall_top_right_texture if index == 0 else null
	var right_top: Texture2D = wall_top_left_texture if index == 0 else null

	# Pared izquierda: su cara expuesta mira hacia la derecha (el pozo).
	_create_wall_strip(chunk, PIT_OFFSET_X + WALL_WIDTH / 2.0, wall_right_texture, left_top)
	# Pared derecha: su cara expuesta mira hacia la izquierda (el pozo).
	_create_wall_strip(chunk, PIT_OFFSET_X + PIT_WIDTH - WALL_WIDTH / 2.0, wall_left_texture, right_top)


func _create_wall_strip(chunk: Node2D, center_x: float, edge_texture: Texture2D, top_texture: Texture2D) -> void:
	var wall := StaticBody2D.new()
	# La pared ocupa toda la altura del chunk.
	# Posicionamos el StaticBody2D en el centro de la franja.
	wall.position = Vector2(center_x, CHUNK_HEIGHT / 2.0)
	wall.collision_layer = 1
	wall.collision_mask = 0

	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(WALL_WIDTH, CHUNK_HEIGHT)
	shape.shape = rect
	wall.add_child(shape)

	# Visual: tiles individuales de TILE_SIZE, igual que _create_platform.
	# CHUNK_HEIGHT es múltiplo exacto de TILE_SIZE → tile_count sin resto,
	# así que el último tile de un chunk siempre calza con el primero
	# del siguiente, sin costura.
	var tile_count: int = int(CHUNK_HEIGHT) / TILE_SIZE
	var start_y: int = -int(CHUNK_HEIGHT) / 2 + TILE_SIZE / 2
	for i in range(tile_count):
		var tex: Texture2D = top_texture if (i == 0 and top_texture) else edge_texture
		if not tex:
			continue
		var spr := Sprite2D.new()
		spr.texture = tex
		spr.scale = Vector2(2.0, 2.0)
		spr.position = Vector2(0.0, float(start_y + i * TILE_SIZE))
		wall.add_child(spr)

	chunk.add_child(wall)


# =============================================================
# SALA INICIAL
# Un piso amplio para que el jugador aterrice sin peligro.
# El ancho es el área jugable completa (entre las dos paredes).
# =============================================================

func _create_starting_room(chunk: Node2D) -> void:
	# La plataforma inicial es más angosta que el área jugable.
	# Deja gaps a ambos lados (~100px cada uno) para que el jugador
	# pueda caer al siguiente chunk caminando hacia los extremos.
	# 8 tiles × 32px = 256px. Múltiplo exacto de TILE_SIZE → sin colisión invisible.
	var width := float(8 * TILE_SIZE)
	_create_platform(chunk, PIT_OFFSET_X + PIT_WIDTH / 2.0, CHUNK_HEIGHT - 30.0, width)


# =============================================================
# PLATAFORMAS
# =============================================================

func _add_platforms(chunk: Node2D, _index: int) -> Array:
	# Menos plataformas por chunk que antes (era 2-4, después 2-3):
	# más aire entre piso y piso para poder reaccionar en la caída.
	var count := randi_range(1, 2)
	var section_h := CHUNK_HEIGHT / float(count)
	var data: Array = []

	for i in range(count):
		# Múltiplos de TILE_SIZE (32px) → tiles siempre completos, sin overflow
		var tile_w: int = randi_range(3, 6)   # 3–6 tiles = 96–192px
		var width: float = float(tile_w * TILE_SIZE)

		# Rango X dentro del área jugable, con margen de los bordes.
		# Nos aseguramos de que la plataforma no se superponga con las paredes.
		# Margen de 64px entre el borde de la plataforma y la pared.
		# El jugador mide ~32px de ancho → 64px garantiza que siempre
		# puede caer entre la pared y cualquier plataforma.
		var margin := 64.0
		var min_x := PLAY_MIN_X + margin + width / 2.0
		var max_x := PLAY_MAX_X - margin - width / 2.0
		# roundf() es crítico: convierte la posición a entero pixel-exact.
		# randf_range devuelve floats frazionarios (156.73...).
		# Los sprites a escala 2x amplifican cualquier fracción:
		# 0.5 world units de error = 1 pixel visible en pantalla.
		# Colisión y visual se calculan desde el mismo x, pero el
		# renderer los redondea en dirección opuesta → gap de 1px.
		# Con roundf() todo queda en coordenadas enteras → sin artefactos.
		var x: float = roundf(randf_range(min_x, max_x))
		# Margen vertical de 65 (antes 40, después 55): más espacio libre
		# alrededor de cada plataforma dentro de su sección del chunk.
		var y: float = roundf(float(i) * section_h + randf_range(65.0, section_h - 65.0))

		_create_platform(chunk, x, y, width)
		data.append({ "position": Vector2(x, y), "width": width })

	return data


# =============================================================
# TEXTURA DE FLOOR PONDERADA
# floor_textures[0] = tile normal (floor_1) → 70% de probabilidad.
# El resto de las variantes comparten el 30% restante.
# Esto da variedad sin que todo el suelo parezca dañado.
# =============================================================

func _pick_floor_texture() -> Texture2D:
	if floor_textures.is_empty():
		return null
	if floor_textures.size() == 1 or randf() < 0.70:
		return floor_textures[0]   # mayormente floor_1 (normal)
	return floor_textures[1 + randi() % (floor_textures.size() - 1)]


# =============================================================
# ALINEAR PLATAFORMA A LA GRILLA DE LA PARED
# El tope visual/de colisión de una plataforma queda 4px arriba de
# su position.y (el floor sprite se centra en y=12 con 8px de alto
# de colisión). Los tiles de pared tienen sus costuras en múltiplos
# de TILE_SIZE relativos al techo del chunk. Para que ambos calcen,
# position.y tiene que caer siempre en TILE_SIZE*k + 4.
# =============================================================

func _snap_platform_y(y: float) -> float:
	return roundf((y - 4.0) / TILE_SIZE) * TILE_SIZE + 4.0


# =============================================================
# CREAR PLATAFORMA — CAPA SIMPLE
# Solo floor tiles. Las plataformas son delgadas, como en Downwell.
# =============================================================

func _create_platform(chunk: Node2D, x: float, y: float, width: float) -> void:
	var platform := StaticBody2D.new()
	platform.position = Vector2(x, _snap_platform_y(y))
	platform.collision_layer = 1
	platform.collision_mask = 0

	# Fuente única de verdad: tile_count.
	# TODO (colisión y visual) se deriva de él → imposible que diverjan.
	# max(1, ...) evita plataformas con 0 tiles si por algún motivo width < TILE_SIZE.
	var tile_count: int = max(1, int(width) / TILE_SIZE)

	# actual_width = ancho real cubierto por los tiles.
	# Si width no fuera múltiplo de TILE_SIZE, actual_width sería menor que width
	# pero AMBOS (collision y sprites) usan actual_width → siempre coinciden.
	var actual_width: int = tile_count * TILE_SIZE

	# Colisión: derivada de actual_width, no de width.
	var shape_node := CollisionShape2D.new()
	var rect_shape := RectangleShape2D.new()
	rect_shape.size = Vector2(float(actual_width), 8.0)
	shape_node.shape = rect_shape
	platform.add_child(shape_node)

	# Floor tiles a escala 2x.
	# start_xi y spacing son aritmética entera pura → cero error de float.
	# Tile centrado en y=12: tope visual = 12-16 = -4 = tope de colisión (8/2=4). ✓
	var half_w: int    = actual_width / 2
	var start_xi: int  = -half_w + TILE_SIZE / 2
	for i in range(tile_count):
		var tex: Texture2D = _pick_floor_texture()
		if not tex:
			continue
		var floor_spr := Sprite2D.new()
		floor_spr.texture = tex
		floor_spr.scale   = Vector2(2.0, 2.0)
		floor_spr.position = Vector2(float(start_xi + i * TILE_SIZE), 12.0)
		platform.add_child(floor_spr)

	chunk.add_child(platform)


# =============================================================
# ARENA DEL JEFE
# El pozo deja de ser infinito acá: piso sólido de pared a pared
# (sin gaps) y el boss en el medio. player_ref se asigna por código
# porque no hay forma de fijar ese NodePath desde el editor para
# algo que se instancia en tiempo de ejecución.
# =============================================================

func _create_boss_arena(chunk: Node2D) -> void:
	var width: float = float(int(PLAY_MAX_X - PLAY_MIN_X) / TILE_SIZE * TILE_SIZE)
	var center_x := (PLAY_MIN_X + PLAY_MAX_X) / 2.0
	var floor_y := CHUNK_HEIGHT - 40.0
	_create_platform(chunk, center_x, floor_y, width)

	# Sin esto, quedarse sin balas paradx en el piso de la arena es
	# un softlock: no hay munición para el recoil ni un borde del que
	# caminar para volver a estar en el aire, así que nunca se puede
	# volver a stompear al jefe. Dos plataformas altas a los costados
	# garantizan que siempre haya de dónde tirarse, con o sin balas.
	var ledge_width := 3.0 * TILE_SIZE
	var ledge_margin := 64.0
	var ledge_y := floor_y - 100.0
	_create_platform(chunk, PLAY_MIN_X + ledge_margin + ledge_width / 2.0, ledge_y, ledge_width)
	_create_platform(chunk, PLAY_MAX_X - ledge_margin - ledge_width / 2.0, ledge_y, ledge_width)

	if not boss_scene:
		return
	var boss := boss_scene.instantiate()
	boss.position = Vector2(center_x, floor_y - 40.0)
	boss.player_ref = player
	chunk.add_child(boss)


# =============================================================
# ENEMIGOS
# =============================================================

func _add_enemies(chunk: Node2D, index: int, bioma_index: int, platforms: Array) -> void:
	var enemy_count := clampi(int((index - 2) / 2), 0, 3)

	# Desde el último bioma permitimos hasta 2 enemigos por plataforma
	# (si es lo bastante ancha). Antes era 1 por plataforma nomás, y
	# como ahora hay menos plataformas por chunk (para dar más aire
	# en la caída), enemy_count casi nunca se alcanzaba de verdad.
	var max_per_platform := 2 if bioma_index >= 2 else 1

	var available := platforms.duplicate()
	available.shuffle()

	var spawned := 0
	for platform in available:
		if spawned >= enemy_count:
			break

		var slots: int = max_per_platform if platform.width >= 128.0 else 1

		# Repartimos la plataforma en "slots" secciones iguales y cada
		# enemigo se ubica dentro de la suya (con un poco de jitter).
		# Antes cada uno tiraba su X al azar en TODO el ancho de la
		# plataforma sin coordinarse entre sí, así que con 2 enemigos
		# podían terminar los dos casi en el mismo punto, superpuestos.
		var section_width: float = platform.width / float(slots)

		for slot in range(slots):
			if spawned >= enemy_count:
				break

			var can_patrol: bool = patrol_enemy_scene != null and index >= 5 and platform.width >= 128.0
			var use_patrol: bool = can_patrol and randi() % 2 == 0

			var enemy: CharacterBody2D
			if use_patrol:
				var speed := _get_bioma_speed(bioma_patrol_speed, bioma_index)
				enemy = _instance_enemy(patrol_enemy_scene, bioma_patrol_frames, bioma_index, true, speed)
			else:
				enemy = _instance_enemy(static_enemy_scene, bioma_static_frames, bioma_index)

			if not enemy:
				continue

			var slot_center_x: float = platform.position.x - platform.width / 2.0 + section_width * (slot + 0.5)
			var jitter: float = randf_range(-section_width * 0.25, section_width * 0.25)

			enemy.position = Vector2(slot_center_x + jitter, platform.position.y - 18.0)
			chunk.add_child(enemy)
			spawned += 1


# =============================================================
# INSTANCIAR ENEMIGO CON EL SKIN DEL BIOMA
# Asignamos sprite_frames ANTES de meter el nodo en el árbol para
# que _ready() (que llama a sprite.play()) ya lo encuentre listo.
# =============================================================

func _instance_enemy(scene: PackedScene, frames_by_bioma: Array[SpriteFrames], bioma_index: int, align_feet: bool = true, speed: float = -1.0) -> CharacterBody2D:
	if not scene:
		return null

	var enemy := scene.instantiate()
	if bioma_index >= 0 and bioma_index < frames_by_bioma.size() and frames_by_bioma[bioma_index]:
		var sprite: AnimatedSprite2D = enemy.get_node("AnimatedSprite2D")
		sprite.sprite_frames = frames_by_bioma[bioma_index]
		# El enemigo de pared no pisa un piso — no tiene "pies" que alinear.
		if align_feet:
			_align_enemy_feet(sprite)

	# speed < 0 es la señal de "no aplica" (los estáticos no se mueven).
	# patrol_enemy.gd y wall_enemy.gd tienen los dos una propiedad
	# patrol_speed, por eso alcanza con set() genérico acá.
	if speed >= 0.0:
		enemy.set("patrol_speed", speed)

	return enemy


func _get_bioma_speed(speeds: Array[float], bioma_index: int) -> float:
	if bioma_index < 0 or bioma_index >= speeds.size():
		return -1.0
	return speeds[bioma_index]


# =============================================================
# ALINEAR PIES CON EL PISO
# Sprite2D/AnimatedSprite2D centran la textura en el origen del nodo
# por defecto. Como cada criatura tiene un lienzo de distinta altura,
# centrarlas a todas igual hace que las más altas "floten" y las más
# bajas se hundan en el piso. Acá calculamos el offset necesario para
# que la base del sprite quede siempre a la altura del punto de
# contacto real (el fondo del CollisionShape2D), sea cual sea el alto
# del lienzo de esa criatura en particular.
# =============================================================

func _align_enemy_feet(sprite: AnimatedSprite2D) -> void:
	if not sprite.sprite_frames:
		return

	var anim_names := sprite.sprite_frames.get_animation_names()
	if anim_names.is_empty():
		return

	var tex := sprite.sprite_frames.get_frame_texture(anim_names[0], 0)
	if not tex:
		return

	var visual_half_height: float = tex.get_height() * sprite.scale.y / 2.0
	sprite.position.y = (ENEMY_COLLISION_BOTTOM + ENEMY_FEET_OVERLAP) - visual_half_height


# =============================================================
# PLATAFORMAS Y ENEMIGO PEGADOS A LA PARED
# Antes, el margen de 64px que separa las plataformas normales de
# las paredes dejaba un carril libre a cada lado por el que se podía
# caer en línea recta sin tocar nada. Estas dos cosas (mutuamente
# excluyentes entre sí, por pared) achican ese carril y obligan a
# prestarle atención a los costados.
# =============================================================

const WALL_PLATFORM_WIDTH := 3.0 * TILE_SIZE
const WALL_ENEMY_MARGIN := 12.0

# Ninguna plataforma de pared puede quedar a menos de esto (en Y) de
# NINGUNA otra plataforma del chunk, sea del medio o de la otra pared.
# Sin este chequeo, una plataforma de pared podía terminar pegada a
# una plataforma normal del medio (que no tiene enfriamiento propio)
# y armar una escalera igual, aunque las dos paredes nunca se repitan
# entre sí.
const WALL_PLATFORM_MIN_GAP := 90.0
const WALL_PLATFORM_Y_ATTEMPTS := 6

# Cuenta regresiva de chunks bloqueados por pared. Si una pared pone
# una plataforma, queda en wall_platform_cooldown_chunks y baja de a
# uno por chunk hasta volver a 0 (recién ahí puede volver a tirar el
# dado).
var _left_wall_platform_cooldown: int = 0
var _right_wall_platform_cooldown: int = 0

func _add_wall_features(chunk: Node2D, bioma_index: int, existing_platforms: Array) -> void:
	var occupied_ys: Array = []
	for p in existing_platforms:
		occupied_ys.append(p.position.y)

	var left_y := _maybe_add_wall_platform(chunk, true, occupied_ys)
	if left_y >= 0.0:
		occupied_ys.append(left_y)
	var right_y := _maybe_add_wall_platform(chunk, false, occupied_ys)

	# El enemigo de pared recién existe desde el segundo bioma.
	if bioma_index < 1:
		return

	if left_y < 0.0:
		_maybe_add_wall_enemy(chunk, true, bioma_index)
	if right_y < 0.0:
		_maybe_add_wall_enemy(chunk, false, bioma_index)


# Devuelve el Y usado si puso una plataforma, o -1.0 si no puso nada
# (por enfriamiento, por la tirada de dados, o por no encontrar hueco).
func _maybe_add_wall_platform(chunk: Node2D, is_left: bool, occupied_ys: Array) -> float:
	var cooldown := _left_wall_platform_cooldown if is_left else _right_wall_platform_cooldown
	if cooldown > 0:
		cooldown -= 1
		if is_left: _left_wall_platform_cooldown = cooldown
		else: _right_wall_platform_cooldown = cooldown
		return -1.0

	if randf() >= wall_platform_chance:
		return -1.0

	var y := _find_clear_y(occupied_ys)
	if y < 0.0:
		return -1.0

	if is_left: _left_wall_platform_cooldown = wall_platform_cooldown_chunks
	else: _right_wall_platform_cooldown = wall_platform_cooldown_chunks

	var center_x: float = PLAY_MIN_X + WALL_PLATFORM_WIDTH / 2.0 if is_left \
		else PLAY_MAX_X - WALL_PLATFORM_WIDTH / 2.0
	_create_platform(chunk, center_x, y, WALL_PLATFORM_WIDTH)
	return y


func _find_clear_y(occupied_ys: Array) -> float:
	for attempt in range(WALL_PLATFORM_Y_ATTEMPTS):
		var candidate := randf_range(60.0, CHUNK_HEIGHT - 60.0)
		var far_enough := true
		for occupied_y in occupied_ys:
			if absf(candidate - occupied_y) < WALL_PLATFORM_MIN_GAP:
				far_enough = false
				break
		if far_enough:
			return candidate
	return -1.0


func _maybe_add_wall_enemy(chunk: Node2D, is_left: bool, bioma_index: int) -> void:
	if not wall_enemy_scene or randf() >= wall_enemy_chance:
		return

	var speed := _get_bioma_speed(bioma_wall_speed, bioma_index)
	var enemy := _instance_enemy(wall_enemy_scene, bioma_wall_frames, bioma_index, false, speed)
	if not enemy:
		return

	var top_y := 30.0
	var bottom_y := CHUNK_HEIGHT - 30.0
	var x: float = PLAY_MIN_X + WALL_ENEMY_MARGIN if is_left else PLAY_MAX_X - WALL_ENEMY_MARGIN

	enemy.position = Vector2(x, randf_range(top_y, bottom_y))
	# enemy está tipado como CharacterBody2D (el tipo genérico que
	# devuelve _instance_enemy), así que usamos set() para escribir
	# propiedades que son de wall_enemy.gd, no de la clase base.
	enemy.set("top_y", top_y)
	enemy.set("bottom_y", bottom_y)
	enemy.set("is_left_wall", is_left)
	chunk.add_child(enemy)


# =============================================================
# PUERTA DE LA TIENDA
# Aparece una sola vez por partida (chunk fijo, no al azar) para
# garantizar que siempre exista la oportunidad de comprar, en vez
# de depender de una tirada de dados que podría no darse nunca.
# =============================================================

const SHOP_DOOR_CHUNK_INDEX := 25

func _add_shop_door(chunk: Node2D) -> void:
	if not shop_door_texture:
		return

	var is_left := randf() < 0.5
	var x: float = PLAY_MIN_X + 8.0 if is_left else PLAY_MAX_X - 8.0

	var door := Area2D.new()
	door.collision_layer = 0
	door.collision_mask = 2  # Solo detecta al player.
	door.position = Vector2(x, CHUNK_HEIGHT / 2.0)

	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(40.0, 64.0)
	shape.shape = rect
	door.add_child(shape)

	var sprite := Sprite2D.new()
	sprite.texture = shop_door_texture
	sprite.scale = Vector2(2.0, 2.0)
	door.add_child(sprite)

	# Cartel fijo arriba de la puerta: a diferencia del sprite de la
	# puerta (que recién reacciona al contacto), este se ve desde
	# lejos mientras el jugador cae, para que no lo agarre de sorpresa.
	# Se agrega directo a self (ChunkSpawner), NO como hijo de chunk/door:
	# chunk.modulate lleva el tinte del bioma y cascadea a todos sus
	# descendientes — el cartel quedaba teñido pese a tener font_color
	# blanco puro. Afuera de esa jerarquía, en cambio, sale blanco real.
	var label := Label.new()
	label.text = "SHOP"
	label.position = chunk.position + door.position + Vector2(-32.0, -56.0)
	label.size = Vector2(64.0, 24.0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", 4)
	add_child(label)

	# Como ya no es hijo de chunk, no se destruye solo cuando el chunk
	# se descarga (queue_free() al alejarse el jugador) — lo atamos
	# a mano para que no quede flotando para siempre.
	chunk.tree_exiting.connect(label.queue_free)

	# Prendido/apagado en loop infinito, como un cartel de neón.
	var blink := label.create_tween()
	blink.set_loops(0)
	blink.tween_property(label, "modulate:a", 0.15, 0.5)
	blink.tween_property(label, "modulate:a", 1.0, 0.5)

	door.body_entered.connect(_on_shop_door_body_entered.bind(door, sprite))
	chunk.add_child(door)


func _on_shop_door_body_entered(body: Node2D, door: Area2D, sprite: Sprite2D) -> void:
	if not body.is_in_group("player"):
		return

	# La puerta "reacciona": pasa de cerrada a abierta apenas la tocás.
	if shop_door_open_texture:
		sprite.texture = shop_door_open_texture

	# Se apaga a sí misma: la tienda solo se abre una vez, aunque el
	# jugador se quede parado en la puerta después de cerrarla.
	# set_deferred porque estamos DENTRO del callback de colisión de
	# esta misma Area2D — cambiar su estado ahora mismo está prohibido.
	door.set_deferred("monitoring", false)
	EventBus.shop_entered.emit()
