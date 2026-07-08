extends Node

# =============================================================
# MUSIC PLAYER
# Un solo AudioStreamPlayer ruteado al bus "Music" (separado de
# Master, así Settings puede regular la música sin tocar el resto
# del audio). Cada pantalla pide la pista que le corresponde con
# play_X(); si ya está sonando esa misma pista no la reinicia,
# para que splash -> main menu (que comparten track) no corte
# el loop al cambiar de escena.
# =============================================================

# var, no const: necesitamos mutar .loop en _ready() más abajo, y
# GDScript no permite asignar una propiedad sobre un objeto const
# (marca "cannot assign to constant" aunque no se reasigna el const en sí).
var MENU_MUSIC := preload("res://assets/audio/music/electromagnetic_waves.mp3")
var GAMEPLAY_MUSIC := preload("res://assets/audio/music/reclaimed.mp3")
var DEFEAT_MUSIC := preload("res://assets/audio/music/sealed.wav")
var VICTORY_MUSIC := preload("res://assets/audio/music/crystal_clear.mp3")

const MUSIC_BUS := "Music"

var _player: AudioStreamPlayer


func _ready() -> void:
	# Sin esto, la música se corta al pausar el juego (get_tree().paused = true
	# al entrar a la tienda) — todo nodo con process_mode default se frena
	# junto con el resto del árbol cuando se pausa.
	process_mode = Node.PROCESS_MODE_ALWAYS

	# AudioStreamMP3 tiene loop propio; el .wav lo configuramos por
	# import (ver sealed.wav.import) porque loopear un WAV a mano
	# requiere calcular los frames de loop_begin/loop_end.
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
