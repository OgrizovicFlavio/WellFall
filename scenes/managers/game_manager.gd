extends Node

# Coordina el estado global del juego: profundidad (score), game over,
# victoria, oro y apertura de la tienda. Se agrega como hijo de la escena
# principal y recibe las referencias por @export.

## Referencia al jugador para leer su posición Y.
@export var player: CharacterBody2D
@export var hud: CanvasLayer

## Para traducir la posición Y del jugador al bioma/nivel actual.
@export var chunk_spawner: ChunkSpawner

## Escena de la tienda (overlay, no es un cambio de escena real).
@export var shop_scene: PackedScene

## Posición Y inicial del jugador. La calculamos en _ready().
var start_y: float = 0.0

## Profundidad actual en píxeles. Se convierte a "metros" para mostrar.
var depth: float = 0.0

## Máxima profundidad alcanzada en esta partida.
var max_depth: float = 0.0

var is_game_over: bool = false
var is_victory: bool = false

## Oro acumulado en la partida actual, gastable en la tienda.
var gold: int = 0

## Último label emitido, para no repetir la señal cada frame.
var _last_level_label: String = ""

signal depth_updated(depth_in_meters: float)
signal gold_changed(new_gold: int)
signal level_changed(level_label: String)
signal game_over_triggered
signal victory_triggered


func _ready() -> void:
	MusicPlayer.play_gameplay()

	if not player:
		push_error("GameManager: no hay Player asignado en el Inspector.")
		return

	# Posición Y inicial para calcular la profundidad relativa.
	start_y = player.global_position.y

	player.player_died.connect(_on_player_died)

	# El boss, las monedas y la puerta avisan por el bus global porque
	# los instancia el ChunkSpawner en tiempo de ejecución.
	EventBus.boss_defeated.connect(_on_boss_defeated)
	EventBus.coin_collected.connect(_on_coin_collected)
	EventBus.shop_entered.connect(_on_shop_entered)

	if hud and hud.has_method("setup"):
		hud.call_deferred("setup", player, self)


func _process(_delta: float) -> void:
	if is_game_over or not player:
		return

	# Cuánto bajó desde el inicio. Como Y crece hacia abajo, restamos
	# start_y; maxf evita profundidad negativa si el jugador sube.
	depth = maxf(0.0, player.global_position.y - start_y)

	if depth > max_depth:
		max_depth = depth

	# 100 píxeles = 1 metro.
	depth_updated.emit(depth / 100.0)

	if chunk_spawner:
		var level_label := chunk_spawner.get_level_label(player.global_position.y)
		if level_label != _last_level_label:
			_last_level_label = level_label
			level_changed.emit(level_label)


func _on_player_died() -> void:
	is_game_over = true
	game_over_triggered.emit()

	# Un segundo para que el jugador vea su muerte antes del game over.
	await get_tree().create_timer(1.0).timeout
	_show_game_over()


func _show_game_over() -> void:
	RunResults.depth_reached = get_max_depth_meters()
	RunResults.gold_collected = gold
	RunResults.max_combo = player.max_combo
	SceneTransition.fade_to("res://scenes/ui/game_over/game_over.tscn")


func _on_boss_defeated() -> void:
	if is_game_over:
		return

	is_game_over = true
	is_victory = true
	victory_triggered.emit()

	await get_tree().create_timer(1.0).timeout
	_show_victory()


func _show_victory() -> void:
	RunResults.depth_reached = get_max_depth_meters()
	RunResults.gold_collected = gold
	RunResults.max_combo = player.max_combo
	SceneTransition.fade_to("res://scenes/ui/victory_scene/victory_scene.tscn")


func _on_coin_collected(amount: int) -> void:
	gold += amount
	gold_changed.emit(gold)


# La tienda se agrega a la raíz del árbol (no a game_scene) y pausa el
# juego mientras está abierta: así game_scene nunca se descarga, y volver
# es solo sacarla y despausar.
func _on_shop_entered() -> void:
	if is_game_over or not shop_scene:
		return

	var shop := shop_scene.instantiate()
	get_tree().root.add_child(shop)
	# call_deferred: shop._ready() todavía no corrió, así que sus @onready
	# (los botones) aún son null. Llamar setup() ahora rompía las conexiones.
	shop.setup.call_deferred(player, self)
	get_tree().paused = true


func spend_gold(amount: int) -> bool:
	if gold < amount:
		return false

	gold -= amount
	gold_changed.emit(gold)
	return true


func get_depth_meters() -> float:
	return depth / 100.0


func get_max_depth_meters() -> float:
	return max_depth / 100.0
