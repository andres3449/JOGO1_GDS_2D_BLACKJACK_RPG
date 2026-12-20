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
var facing := "s"

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var sheet: Texture2D = load(GameState.hero.look.world)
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
	play("stand_" + facing)

func _step(d: String) -> void:
	facing = d
	var next: Vector2i = cell + DIRS[d]
	if occupied.has(next):
		play("stand_" + d)
		bumped.emit(next)
		return
	if not WorldMap.is_walkable(next):
		play("stand_" + d)
		return
	moving = true
	play("walk_" + d)
	cell = next
	var t := create_tween()
	t.tween_property(self, "position", center(next), STEP_TIME)
	await t.finished
	moving = false
	stepped.emit()
