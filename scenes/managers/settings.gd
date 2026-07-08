extends Node

## Volumen general persistido entre partidas. Se aplica acá en vez de
## en cada escena de menú para que quede seteado apenas arranca el
## juego, aunque el jugador nunca abra Opciones en esta sesión.
const SETTINGS_PATH := "user://settings.cfg"
const MASTER_BUS := "Master"
const MUSIC_BUS := "Music"

var master_volume: float = 1.0
var music_volume: float = 1.0

var _master_bus_index: int
var _music_bus_index: int


func _ready() -> void:
	_master_bus_index = AudioServer.get_bus_index(MASTER_BUS)
	_music_bus_index = AudioServer.get_bus_index(MUSIC_BUS)
	_load()
	_apply()


func set_master_volume(value: float) -> void:
	master_volume = value
	_apply()
	_save()


func set_music_volume(value: float) -> void:
	music_volume = value
	_apply()
	_save()


func _apply() -> void:
	AudioServer.set_bus_volume_db(_master_bus_index, linear_to_db(master_volume))
	AudioServer.set_bus_volume_db(_music_bus_index, linear_to_db(music_volume))


func _load() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		master_volume = config.get_value("audio", "master_volume", 1.0)
		music_volume = config.get_value("audio", "music_volume", 1.0)


func _save() -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	config.set_value("audio", "master_volume", master_volume)
	config.set_value("audio", "music_volume", music_volume)
	config.save(SETTINGS_PATH)
