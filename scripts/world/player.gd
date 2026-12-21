class_name Player
extends AnimatedSprite2D
## El héroe en el mapa: camina casilla por casilla con flechas o WASD.
## Se dibuja de una de dos formas, según el personaje (scripts/data/heroes.gd):
## - Con "world": hoja de 16x16 con cuadros para cada dirección (como Gunnar.png).
## - Sin "world": su sprite de combate en chiquito. Como solo mira a la derecha,
##   al caminar va más rápido y da saltitos, y hacia la izquierda se voltea.

signal bumped(cell: Vector2i)  ## Quiso entrar a una casilla ocupada
signal stepped

const STEP_TIME := 0.17
const DIRS := {"n": Vector2i.UP, "e": Vector2i.RIGHT, "s": Vector2i.DOWN, "w": Vector2i.LEFT}
const KEYS := {"n": KEY_W, "e": KEY_D, "s": KEY_S, "w": KEY_A}
const ACTIONS := {"n": "ui_up", "e": "ui_right", "s": "ui_down", "w": "ui_left"}
const MAP_SCALE := 0.32  ## Tamaño del sprite de combate en el mapa
const HOP := 2.0         ## Altura del saltito, en píxeles del mapa

var cell: Vector2i
var occupied := {}   ## Casillas con enemigos o personajes
var active := true
var moving := false
var facing := "s"
var has_directions := true
var sprite_height := 0.0

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var look: Dictionary = GameState.hero.look
	has_directions = look.has("world")
	if has_directions:
		_setup_sheet(look.world)
	else:
		_setup_battle_sprite(look)

func _setup_sheet(path: String) -> void:
	var sheet: Texture2D = load(path)
	var frames := SpriteFrames.new()
	var i := 0
	for d in DIRS:
		_add(frames, sheet, "stand_" + d, [Vector2(i * 16, 0)])
		_add(frames, sheet, "walk_" + d, [Vector2(0, 16 + i * 16), Vector2(16, 16 + i * 16)])
		i += 1
	sprite_frames = frames
	play("stand_s")

func _add(frames: SpriteFrames, sheet: Texture2D, anim: String, spots: Array) -> void:
	frames.add_animation(anim)
	frames.set_animation_speed(anim, 7)
	for p in spots:
		var tex := AtlasTexture.new()
		tex.atlas = sheet
		tex.region = Rect2(p, Vector2(16, 16))
		frames.add_frame(anim, tex)

func _setup_battle_sprite(look: Dictionary) -> void:
	var a: Array = look.anims.stand
	var fps = look.get("fps", 6.0)
	var frames := SpriteFrames.new()
	frames.set_animation_speed("default", fps.get("stand", 6.0) if fps is Dictionary else fps)
	var sheet: Texture2D = load("res://assets/sprites/%s.png" % look.sprite)
	for i in a[4]:
		var tex := AtlasTexture.new()
		tex.atlas = sheet
		tex.region = Rect2(a[0] + i * a[2], a[1], a[2], a[3])
		frames.add_frame("default", tex)
	sprite_frames = frames
	scale = Vector2.ONE * MAP_SCALE
	sprite_height = a[3]
	_set_hop(0.0)
	play("default")

## Sube el dibujo `height` píxeles. Los pies quedan en la base de la casilla.
func _set_hop(height: float) -> void:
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
	if has_directions:
		play("stand_" + facing)
	else:
		speed_scale = 1.0

func _step(d: String) -> void:
	facing = d
	if not has_directions and (d == "e" or d == "w"):
		flip_h = d == "w"
	var next: Vector2i = cell + DIRS[d]
	if occupied.has(next):
		if has_directions:
			play("stand_" + d)
		bumped.emit(next)
		return
	if not WorldMap.is_walkable(next):
		if has_directions:
			play("stand_" + d)
		return
	moving = true
	if has_directions:
		play("walk_" + d)
	else:
		speed_scale = 2.5
	cell = next
	var t := create_tween()
	t.tween_property(self, "position", center(next), STEP_TIME)
	if not has_directions:
		t.parallel().tween_method(func(p: float): _set_hop(sin(p * PI) * HOP), 0.0, 1.0, STEP_TIME)
	await t.finished
	moving = false
	stepped.emit()
