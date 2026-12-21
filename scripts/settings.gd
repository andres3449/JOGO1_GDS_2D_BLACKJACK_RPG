extends Node
## Opciones del jugador: volumen, pantalla completa, velocidad del combate y ayudas.
## Se guardan en user://opciones.cfg (en la PC de cada uno, no en el repo).
## Se carga sola en todas las escenas (Autoload "Settings" en project.godot).
## La música va por el bus "Music" y los sonidos por el bus "SFX".

const PATH := "user://opciones.cfg"
## Segundos entre acciones del combate según la velocidad elegida.
const SPEEDS := {"slow": 0.85, "normal": 0.6, "fast": 0.35}
const SPEED_NAMES := {"slow": "Lenta", "normal": "Normal", "fast": "Rápida"}

var master := 0.8   ## Volúmenes de 0 a 1
var music := 0.7
var sfx := 0.8
var fullscreen := true
var speed := "normal"
var hints := true   ## Mostrar "Si te plantas..." y la probabilidad de pasarse
var saved := false  ## Si el jugador ya guardó opciones alguna vez

func _ready() -> void:
	for bus in ["Music", "SFX"]:
		if AudioServer.get_bus_index(bus) == -1:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, bus)
			AudioServer.set_bus_send(i, "Master")
	_load()
	apply(saved)  # La primera vez no se toca la ventana

## Aplica los volúmenes y, si `window`, la pantalla completa.
func apply(window := true) -> void:
	_volume("Master", master)
	_volume("Music", music)
	_volume("SFX", sfx)
	if window:
		var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != mode:
			DisplayServer.window_set_mode(mode)

func _volume(bus: String, value: float) -> void:
	var i := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_mute(i, value <= 0.001)
	AudioServer.set_bus_volume_db(i, linear_to_db(maxf(value, 0.001)))

func pause() -> float:
	return SPEEDS.get(speed, 0.6)

func save() -> void:
	var cfg := ConfigFile.new()
	for key in ["master", "music", "sfx", "fullscreen", "speed", "hints"]:
		cfg.set_value("opciones", key, get(key))
	cfg.save(PATH)
	saved = true

func reset() -> void:
	master = 0.8
	music = 0.7
	sfx = 0.8
	fullscreen = true
	speed = "normal"
	hints = true

func _load() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	saved = true
	for key in ["master", "music", "sfx", "fullscreen", "speed", "hints"]:
		set(key, cfg.get_value("opciones", key, get(key)))
	if not SPEEDS.has(speed):
		speed = "normal"
