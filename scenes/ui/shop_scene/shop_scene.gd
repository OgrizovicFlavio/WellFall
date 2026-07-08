extends CanvasLayer

# El panel mide 576x480 (18x15 tiles de 32px, sin resto) para que el
# piso/pared tileados calcen exacto en los bordes, igual que hace
# ChunkSpawner con el pozo.
const PANEL_SIZE := Vector2(576.0, 480.0)
const TILE_SIZE := 32

@export var floor_texture: Texture2D
@export var wall_texture: Texture2D
@export var banner_textures: Array[Texture2D] = []

## Datos de cada ítem (precio, ícono, y qué hace al comprarse) asignados
## acá en el Inspector — ver items_data/*.tres. Reemplaza los consts de
## precio + las funciones _on_buy_X hardcodeadas de antes: ahora todo
## pasa por el mismo _on_buy() genérico, llamando a item.apply(player).
@export var heart_item: ItemData
@export var sword_item: ItemData
@export var bomb_item: ItemData

@onready var backdrop: Node2D = $Root/CenterContainer/Panel/Backdrop

@onready var _content: VBoxContainer = $Root/CenterContainer/Panel/Margin/VBoxContainer/CenterContainer/VBoxContainer
@onready var label_gold: Label = %LabelGold

@onready var icon_heart: TextureRect = $Root/CenterContainer/Panel/Margin/VBoxContainer/CenterContainer/VBoxContainer/ItemsRow/HeartCard/Icon
@onready var label_price_heart: Label = $Root/CenterContainer/Panel/Margin/VBoxContainer/CenterContainer/VBoxContainer/ItemsRow/HeartCard/PriceRow/LabelPrice
@onready var button_buy_heart: Button = %ButtonBuyHeart

@onready var icon_sword: TextureRect = $Root/CenterContainer/Panel/Margin/VBoxContainer/CenterContainer/VBoxContainer/ItemsRow/SwordCard/Icon
@onready var label_price_sword: Label = $Root/CenterContainer/Panel/Margin/VBoxContainer/CenterContainer/VBoxContainer/ItemsRow/SwordCard/PriceRow/LabelPrice
@onready var button_buy_sword: Button = %ButtonBuySword

@onready var icon_bomb: TextureRect = $Root/CenterContainer/Panel/Margin/VBoxContainer/CenterContainer/VBoxContainer/ItemsRow/BombCard/Icon
@onready var label_price_bomb: Label = $Root/CenterContainer/Panel/Margin/VBoxContainer/CenterContainer/VBoxContainer/ItemsRow/BombCard/PriceRow/LabelPrice
@onready var button_buy_bomb: Button = %ButtonBuyBomb

@onready var button_leave: Button = %ButtonLeave

var player: CharacterBody2D
var game_manager: Node


func _ready() -> void:
	# Sin esto, los botones no reciben clicks: el juego está pausado
	# y todo lo demás en el árbol deja de procesar input.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_backdrop()
	_populate_item_cards()


## Vuelca los datos de cada ItemData en su card (ícono + precio) — antes
## esto estaba baked a mano en el .tscn (texturas fijas, texto "5"/"20"/"8"),
# ahora sale del Resource asignado en el Inspector.
func _populate_item_cards() -> void:
	icon_heart.texture = heart_item.icon
	label_price_heart.text = str(heart_item.price)

	icon_sword.texture = sword_item.icon
	label_price_sword.text = str(sword_item.price)

	icon_bomb.texture = bomb_item.icon
	label_price_bomb.text = str(bomb_item.price)


func setup(p_player: CharacterBody2D, p_game_manager: Node) -> void:
	player = p_player
	game_manager = p_game_manager

	button_buy_heart.pressed.connect(_on_buy.bind(heart_item, button_buy_heart))
	button_buy_sword.pressed.connect(_on_buy.bind(sword_item, button_buy_sword))
	button_buy_bomb.pressed.connect(_on_buy.bind(bomb_item, button_buy_bomb))
	button_leave.pressed.connect(_on_leave)

	game_manager.gold_changed.connect(_update_gold_label)
	_update_gold_label(game_manager.gold)
	_update_item_button(sword_item, button_buy_sword)


func _update_gold_label(new_gold: int) -> void:
	label_gold.text = str(new_gold)


## Genérico para los tres ítems: la única diferencia entre comprar un
## corazón, una espada o una bomba es qué hace item.apply() — el resto
## (chequear disponibilidad, cobrar el oro) es siempre lo mismo.
func _on_buy(item: ItemData, button: Button) -> void:
	if not item.is_available(player):
		return
	if game_manager.spend_gold(item.price):
		item.apply(player)
		_update_item_button(item, button)


## Solo la espada queda deshabilitada tras comprarse (is_available()
## pasa a false una vez player.has_sword) — corazón/bomba son repetibles
## y is_available() siempre da true, así que nunca entran acá.
func _update_item_button(item: ItemData, button: Button) -> void:
	if not item.is_available(player):
		button.text = "OWNED"
		button.disabled = true


func _on_leave() -> void:
	get_tree().paused = false
	queue_free()


# =============================================================
# FONDO DE LA SALA
# Piso tileado con un marco de pared en los cuatro bordes, y un
# banderín de cada color exactamente sobre cada esquina del marco
# (misma técnica de tileo a mano que usa ChunkSpawner para el pozo:
# TextureRect + stretch_mode TILE no permite escalar el tile al
# repetirlo, por eso se arma con Sprite2D a escala 2x).
# =============================================================

func _build_backdrop() -> void:
	var cols := int(PANEL_SIZE.x / TILE_SIZE)
	var rows := int(PANEL_SIZE.y / TILE_SIZE)

	for row in range(rows):
		for col in range(cols):
			var is_border := row == 0 or row == rows - 1 or col == 0 or col == cols - 1
			var pos := Vector2(col * TILE_SIZE + TILE_SIZE / 2.0, row * TILE_SIZE + TILE_SIZE / 2.0)
			_add_tile(wall_texture if is_border else floor_texture, pos)

	if banner_textures.size() >= 4:
		var half := TILE_SIZE / 2.0
		var right := (cols - 1) * TILE_SIZE + half
		var bottom := (rows - 1) * TILE_SIZE + half
		_add_tile(banner_textures[0], Vector2(half, half))
		_add_tile(banner_textures[1], Vector2(right, half))
		_add_tile(banner_textures[2], Vector2(half, bottom))
		_add_tile(banner_textures[3], Vector2(right, bottom))


func _add_tile(texture: Texture2D, position: Vector2) -> void:
	var tile := Sprite2D.new()
	tile.texture = texture
	tile.scale = Vector2(2.0, 2.0)
	tile.position = position
	backdrop.add_child(tile)
