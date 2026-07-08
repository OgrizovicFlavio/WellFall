extends Control

@onready var label_depth: Label = $CenterContainer/VBoxContainer/LabelDepth
@onready var label_gold: Label = $CenterContainer/VBoxContainer/GoldRow/LabelGold
@onready var label_combo: Label = $CenterContainer/VBoxContainer/LabelCombo
@onready var button_retry: Button = $CenterContainer/VBoxContainer/ButtonRetry
@onready var button_menu: Button = $CenterContainer/VBoxContainer/ButtonMenu


func _ready() -> void:
	MusicPlayer.play_defeat()

	label_depth.text = "DEPTH: %sm" % snapped(RunResults.depth_reached, 0.1)
	label_gold.text = "%d" % RunResults.gold_collected
	label_combo.text = "MAX COMBO: x%d" % RunResults.max_combo
	button_retry.pressed.connect(func(): SceneTransition.fade_to("res://scenes/game_scene.tscn"))
	button_menu.pressed.connect(func(): SceneTransition.fade_to("res://scenes/ui/main_menu/main_menu.tscn"))

	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.4)
