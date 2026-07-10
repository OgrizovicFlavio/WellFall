extends Node

# Un solo AudioStreamPlayer ruteado al bus "Music" (separado de Master,
# así Settings regula la música sin tocar el resto del audio). Cada
# pantalla pide su pista con play_X(); si ya está sonando no la reinicia,
# para que splash -> main menu (mismo track) no corte el loop.

# var, no const: necesitamos mutar .loop en _ready(), y GDScript no
# permite asignar una propiedad sobre un objeto const.
var MENU_MUSIC := preload("res://assets/audio/music/electromagnetic_waves.mp3")
var GAMEPLAY_MUSIC := preload("res://assets/audio/music/reclaimed.mp3")
var DEFEAT_MUSIC := preload("res://assets/audio/music/sealed.wav")
var VICTORY_MUSIC := preload("res://assets/audio/music/crystal_clear.mp3")

const MUSIC_BUS := "Music"

var _player: AudioStreamPlayer


func _ready() -> void:
	# Sin esto la música se corta al pausar el juego (al entrar a la tienda).
	process_mode = Node.PROCESS_MODE_ALWAYS

	# El .wav loopea por import (sealed.wav.import); los mp3 por código.
	MENU_MUSIC.loop = true
	GAMEPLAY_MUSIC.loop = true
	VICTORY_MUSIC.loop = true

	_player = AudioStreamPlayer.new()
	_player.bus = MUSIC_BUS
	_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_player)


func play_menu() -> void:
	_play(MENU_MUSIC)


func play_gameplay() -> void:
	_play(GAMEPLAY_MUSIC)


func play_defeat() -> void:
	_play(DEFEAT_MUSIC)


func play_victory() -> void:
	_play(VICTORY_MUSIC)


func _play(stream: AudioStream) -> void:
	if _player.stream == stream and _player.playing:
		return
	_player.stream = stream
	_player.play()
