class_name Player
extends AnimatedSprite2D
## El héroe en el mapa: camina casilla por casilla con flechas o WASD.

signal bumped(cell: Vector2i)  ## Quiso entrar a una casilla ocupada
signal stepped

const STEP_TIME := 0.17
const DIRS := {"n": Vector2i.UP, "e": Vector2i.RIGHT, "s": Vector2i.DOWN, "w": Vector2i.LEFT}
const KEYS := {"n": KEY_W, "e": KEY_D, "s": KEY_S, "w": KEY_A}
const ACTIONS := {"n": "ui_up", "e": "ui_right", "s": "ui_down", "w": "ui_left"}

var cell: Vector2i
var occupied := {}   ## Casillas con enemigos o personajes
var active := true
var moving := false

## El sprite solo tiene una animación (quieto, mirando a la derecha): al caminar
## va más rápida y da saltitos, y hacia la izquierda se voltea.
const MAP_SCALE := 0.32
const HOP := 2.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var hero := Enemies.HERO
	var a: Array = hero.anims.stand
	var frames := SpriteFrames.new()
	frames.set_animation_speed("default", hero.fps)
	for i in a[4]:
		var tex := AtlasTexture.new()
		tex.atlas = load("res://assets/sprites/%s.png" % hero.sprite)
		tex.region = Rect2(a[0] + i * a[2], a[1], a[2], a[3])
		frames.add_frame("default", tex)
	sprite_frames = frames
	_set_hop(0.0)
	play("default")

## Sube el dibujo `height` píxeles. Los pies quedan en la base de la casilla.
func _set_hop(height: float) -> void:
	var sprite_height: float = Enemies.HERO.anims.stand[3]
	offset.y = (8 - height) / MAP_SCALE - sprite_height / 2

func place(at: Vector2i) -> void:
	cell = at
	position = center(at)

static func center(at: Vector2i) -> Vector2:
	return Vector2(at * 16) + Vector2(8, 8)

func _process(_delta: float) -> void:
	if moving or not active:
		return
	for d in DIRS:
		if Input.is_action_pressed(ACTIONS[d]) or Input.is_physical_key_pressed(KEYS[d]):
			_step(d)
			return
	speed_scale = 1.0

func _step(d: String) -> void:
	if d == "e" or d == "w":
		flip_h = d == "w"
	var next: Vector2i = cell + DIRS[d]
	if occupied.has(next):
		bumped.emit(next)
		return
	if not WorldMap.is_walkable(next):
		return
	moving = true
	speed_scale = 2.5
	cell = next
	var t := create_tween()
	t.tween_property(self, "position", center(next), STEP_TIME)
	t.parallel().tween_method(func(p: float): _set_hop(sin(p * PI) * HOP), 0.0, 1.0, STEP_TIME)
	await t.finished
	moving = false
	stepped.emit()
