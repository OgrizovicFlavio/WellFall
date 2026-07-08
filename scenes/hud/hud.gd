extends CanvasLayer

# HUD

@export var heart_full_texture: Texture2D
@export var heart_empty_texture: Texture2D

@onready var hearts_grid: GridContainer = $MarginLeft/VBoxContainer/HeartsGrid
@onready var ammo_icons: Array[TextureRect] = [
	$MarginLeft/VBoxContainer/AmmoRow/Ammo1,
	$MarginLeft/VBoxContainer/AmmoRow/Ammo2,
	$MarginLeft/VBoxContainer/AmmoRow/Ammo3,
	$MarginLeft/VBoxContainer/AmmoRow/Ammo4,
	$MarginLeft/VBoxContainer/AmmoRow/Ammo5,
]
@onready var sword_row: HBoxContainer = $MarginLeft/VBoxContainer/SwordRow
@onready var bomb_row: HBoxContainer = $MarginLeft/VBoxContainer/BombRow
@onready var label_bomb_stock: Label = $MarginLeft/VBoxContainer/BombRow/LabelBombStock
@onready var label_depth: Label = $MarginRight/VBoxContainer/LabelDepth
@onready var label_gold: Label = $MarginRight/VBoxContainer/GoldRow/LabelGold
@onready var label_combo: Label = $LabelCombo
@onready var label_level: Label = $LabelLevel


func setup(player: CharacterBody2D, game_manager: Node) -> void:
	label_combo.pivot_offset = label_combo.size / 2.0

	player.ammo_changed.connect(_update_ammo)
	player.health_changed.connect(_update_health)
	player.max_health_changed.connect(_rebuild_hearts)
	player.combo_changed.connect(_update_combo)
	player.sword_charges_changed.connect(_update_sword_charges)
	player.bomb_stock_changed.connect(_update_bomb_stock)

	game_manager.depth_updated.connect(_update_depth)
	game_manager.gold_changed.connect(_update_gold)
	game_manager.level_changed.connect(_update_level)

	_update_ammo(player.ammo)
	_rebuild_hearts(player.max_health)
	_update_health(player.health)
	_update_depth(0.0)
	_update_gold(game_manager.gold)


func _update_ammo(new_ammo: int) -> void:
	for i in ammo_icons.size():
		ammo_icons[i].visible = i < new_ammo


# CORAZONES
# La cantidad puede crecer en la run si se compra un corazón estando
# con vida llena, así que la fila se arma en tiempo de ejecución en vez
# de venir fija en la escena. Es un GridContainer de 5 columnas: al
# pasar de 5 corazones envuelve solo a una segunda fila, sin código extra.

func _rebuild_hearts(max_health: int) -> void:
	# free() en vez de queue_free(): si no, durante este mismo frame
	# get_children() devuelve los corazones viejos Y los nuevos a la
	# vez, y _update_health() (que se llama justo después) termina
	# pintando los índices equivocados.
	for child in hearts_grid.get_children():
		child.free()

	for i in max_health:
		var heart := TextureRect.new()
		heart.custom_minimum_size = Vector2(26, 24)
		heart.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		heart.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		heart.texture = heart_full_texture
		hearts_grid.add_child(heart)


func _update_health(new_health: int) -> void:
	var children := hearts_grid.get_children()
	for i in children.size():
		children[i].texture = heart_full_texture if i < new_health else heart_empty_texture


# ESPADA
# Oculta hasta la primera compra.

func _update_sword_charges(new_charges: int) -> void:
	if not sword_row.visible:
		sword_row.visible = true

	var children := sword_row.get_children()
	for i in children.size():
		children[i].visible = i < new_charges


# BOMBA

func _update_bomb_stock(new_stock: int) -> void:
	if not bomb_row.visible:
		bomb_row.visible = true

	label_bomb_stock.text = "x%d" % new_stock


func _update_depth(meters: float) -> void:
	label_depth.text = "DEPTH: %sm" % str(snapped(meters, 0.1))


func _update_gold(new_gold: int) -> void:
	label_gold.text = str(new_gold)


func _update_level(level_label: String) -> void:
	label_level.text = level_label


# COMBO
# Solo se muestra mientras hay un combo activo,
# y hace un pequeño rebote de escala.

func _update_combo(new_combo: int) -> void:
	label_combo.visible = new_combo > 0
	if new_combo <= 0:
		return

	label_combo.text = "COMBO x%d" % new_combo

	var tween := create_tween()
	label_combo.scale = Vector2(1.4, 1.4)
	tween.tween_property(label_combo, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_BACK)
