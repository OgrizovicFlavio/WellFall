extends Control

@onready var slider_volume: HSlider = $CenterContainer/VBoxContainer/SliderVolume
@onready var slider_music_volume: HSlider = $CenterContainer/VBoxContainer/SliderMusicVolume
@onready var button_back: Button = $CenterContainer/VBoxContainer/ButtonBack


func _ready() -> void:
	slider_volume.value = Settings.master_volume
	slider_volume.value_changed.connect(Settings.set_master_volume)

	slider_music_volume.value = Settings.music_volume
	slider_music_volume.value_changed.connect(Settings.set_music_volume)

	button_back.pressed.connect(func(): SceneTransition.fade_to("res://scenes/ui/main_menu/main_menu.tscn"))
