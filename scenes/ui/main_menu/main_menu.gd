extends Control

@onready var button_play: Button = $CenterContainer/VBoxContainer/ButtonPlay
@onready var button_options: Button = $CenterContainer/VBoxContainer/ButtonOptions
@onready var button_quit: Button = $CenterContainer/VBoxContainer/ButtonQuit


func _ready() -> void:
	# No reinicia el loop si ya viene sonando desde el splash — mismo track.
	MusicPlayer.play_menu()

	button_play.pressed.connect(func(): SceneTransition.fade_to("res://scenes/game_scene.tscn"))
	button_options.pressed.connect(func(): SceneTransition.fade_to("res://scenes/ui/options_scene/options_scene.tscn"))
	button_quit.pressed.connect(func(): get_tree().quit())
