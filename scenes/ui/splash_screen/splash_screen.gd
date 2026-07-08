extends Control

const HOLD_TIME := 1.4
const FADE_TIME := 0.4


func _ready() -> void:
	MusicPlayer.play_menu()

	modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 1.0, FADE_TIME)
	tween.tween_interval(HOLD_TIME)
	tween.tween_property(self, "modulate:a", 0.0, FADE_TIME)
	tween.finished.connect(func(): SceneTransition.fade_to("res://scenes/ui/main_menu/main_menu.tscn"))
