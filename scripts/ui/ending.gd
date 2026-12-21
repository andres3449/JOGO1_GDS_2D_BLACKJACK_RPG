class_name Ending
extends Control
## Final del juego: ventana de felicitaciones (al vencer al Dragón) y créditos.
## Desde la pantalla de inicio se abre solo con los créditos (won = false).
## Para cambiar los nombres o los recursos, edita AUTHORS y RESOURCES.

const GOLD := Color(1, 0.84, 0.4)
const AUTHORS := ["Leonardo Centeno", "Javier Andrés Aquize"]
const RESOURCES := [
	["Cartas y efectos de sonido", "Boardgame Pack v2, de Kenney"],
	["Personajes del mapa", "Main Art from Monster RPG 2"],
	["Fondos", "Backgrounds 3 (OpenGameArt)"],
	["Mapa", "Puny World tileset"],
	["Música del mapa", "SNES RPG Overworld"],
	["Música de combate", "Battle Theme A y B, Victory Theme (OpenGameArt)"],
	["Héroes, monstruos e íconos", "Pixel art original hecho para este juego"],
]
const SCROLL_SPEED := 45.0  ## Píxeles por segundo que suben los créditos

static var won := true  ## true: viene de vencer al Dragón

var music: AudioStreamPlayer
var credits: VBoxContainer
var rolling := false
var sparks: CPUParticles2D

func _ready() -> void:
	var bg := TextureRect.new()
	bg.texture = load("res://assets/backgrounds/back5.png")
	bg.set_anchors_preset(PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(bg)
	var shade := ColorRect.new()
	shade.set_anchors_preset(PRESET_FULL_RECT)
	shade.color = Color(0.04, 0.03, 0.08, 0.7)
	add_child(shade)
	music = AudioStreamPlayer.new()
	music.bus = "Music"
	music.volume_db = -8
	add_child(music)
	var back := _button("Volver al inicio", Color(0.6, 0.22, 0.2), Vector2(240, 54), 20)
	back.position = Vector2(1016, 650)
	back.pressed.connect(_to_title)
	add_child(back)
	if won:
		_play("res://assets/audio/victory.mp3", false)
		music.finished.connect(func(): _play("res://assets/audio/overworld.ogg", true))
		_confetti()
		_congrats()
	else:
		_play("res://assets/audio/overworld.ogg", true)
		_roll_credits()

func _play(path: String, loop: bool) -> void:
	var stream = load(path)
	stream.loop = loop
	music.stream = stream
	music.play()

## Cartitas de colores que caen como confeti.
func _confetti() -> void:
	sparks = CPUParticles2D.new()
	sparks.position = Vector2(640, -20)
	sparks.amount = 90
	sparks.lifetime = 6.0
	sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	sparks.emission_rect_extents = Vector2(660, 10)
	sparks.direction = Vector2(0, 1)
	sparks.spread = 25
	sparks.gravity = Vector2(0, 60)
	sparks.initial_velocity_min = 40
	sparks.initial_velocity_max = 120
	sparks.angular_velocity_min = -200
	sparks.angular_velocity_max = 200
	sparks.scale_amount_min = 5
	sparks.scale_amount_max = 9
	var colors := Gradient.new()
	colors.offsets = PackedFloat32Array([0.0, 0.25, 0.5, 0.75, 1.0])
	colors.colors = PackedColorArray([GOLD, Color(0.9, 0.3, 0.3), Color(0.4, 0.8, 0.5), Color(0.45, 0.6, 1), GOLD])
	sparks.color_initial_ramp = colors
	add_child(sparks)

## Ventana de felicitaciones con un resumen de la partida.
func _congrats() -> void:
	var panel := _panel(Vector2(290, 110), Vector2(700, 450))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 16)
	panel.add_child(col)
	var head := _label(col, "¡Felicidades!", 62)
	head.add_theme_color_override("font_color", GOLD)
	_label(col, "¡Completaste el juego!", 30)
	_label(col, "%s venció al Dragón y salvó el reino." % GameState.hero.name, 22)
	var stats := "Vidas que te quedaron: %d de %d\nMonedas: %d\nReliquias: %d de %d\nMonstruos vencidos: %d de %d" % [
		GameState.lives, GameState.MAX_LIVES, GameState.money, GameState.relics.size(), Relics.LIST.size(),
		GameState.defeated.size(), Enemies.LIST.size()]
	_label(col, stats, 20).modulate = Color(0.85, 0.9, 1)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(row)
	var go := _button("Ver créditos", Color(0.16, 0.48, 0.3), Vector2(260, 60), 24)
	row.add_child(go)
	go.grab_focus.call_deferred()
	go.pressed.connect(func():
		var t := create_tween()
		t.tween_property(panel, "modulate:a", 0.0, 0.4)
		t.tween_callback(panel.queue_free)
		_roll_credits())
	panel.scale = Vector2.ONE * 0.6
	panel.pivot_offset = panel.custom_minimum_size / 2
	panel.modulate.a = 0.0
	var pop := create_tween().set_parallel()
	pop.tween_property(panel, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.tween_property(panel, "modulate:a", 1.0, 0.3)

## Créditos que suben despacio por la pantalla.
func _roll_credits() -> void:
	credits = VBoxContainer.new()
	credits.position = Vector2(0, 720)
	credits.custom_minimum_size = Vector2(1280, 0)
	credits.add_theme_constant_override("separation", 14)
	add_child(credits)
	move_child(credits, 2)  # Detrás del botón de volver
	var title := _label(credits, TitleScreen.TITLE, 72)
	title.add_theme_color_override("font_color", GOLD)
	_label(credits, TitleScreen.SUBTITLE, 26)
	_gap(60)
	_label(credits, "Un juego creado por", 24).modulate = Color(0.8, 0.85, 1)
	for author in AUTHORS:
		_label(credits, author, 44)
	_gap(50)
	_label(credits, "Idea, diseño y programación", 24).modulate = Color(0.8, 0.85, 1)
	_label(credits, " y ".join(AUTHORS), 28)
	_gap(50)
	_label(credits, "Recursos gratuitos (CC0)", 30).add_theme_color_override("font_color", GOLD)
	for r in RESOURCES:
		_label(credits, r[0], 20).modulate = Color(0.8, 0.85, 1)
		_label(credits, r[1], 24)
	_gap(50)
	_label(credits, "Hecho con Godot Engine", 24)
	_gap(140)
	_label(credits, "¡Gracias por jugar!", 52).add_theme_color_override("font_color", GOLD)
	rolling = true

func _process(delta: float) -> void:
	if not rolling or credits == null:
		return
	credits.position.y -= SCROLL_SPEED * delta
	# Se detiene cuando "¡Gracias por jugar!" llega al centro.
	var end := 360.0 - credits.size.y + 40
	if credits.position.y <= end:
		credits.position.y = end
		rolling = false

func _input(event: InputEvent) -> void:
	# Enter, espacio o un clic adelantan los créditos.
	if rolling and (event.is_action_pressed("ui_accept") or (event is InputEventMouseButton and event.pressed)):
		credits.position.y -= 120

func _to_title() -> void:
	GameState.new_game()
	get_tree().change_scene_to_file("res://scenes/title.tscn")

# --- Piezas ---

func _gap(height: int) -> void:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, height)
	credits.add_child(c)

func _panel(pos: Vector2, size: Vector2) -> PanelContainer:
	var panel := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.07, 0.1, 0.32)
	box.border_color = GOLD
	box.set_border_width_all(5)
	box.set_corner_radius_all(16)
	box.set_content_margin_all(30)
	panel.add_theme_stylebox_override("panel", box)
	panel.position = pos
	panel.custom_minimum_size = size
	add_child(panel)
	return panel

func _label(parent: Node, text: String, font_size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.1))
	l.add_theme_constant_override("outline_size", 10)
	l.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func _button(text: String, tint: Color, min_size: Vector2, font_size: int) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.add_theme_font_size_override("font_size", font_size)
	for state in ["normal", "hover", "pressed", "focus"]:
		var s := StyleBoxFlat.new()
		s.bg_color = {"normal": tint, "hover": tint.lightened(0.15), "pressed": tint.lightened(0.3), "focus": Color(0, 0, 0, 0)}[state]
		if state == "focus":
			s.border_color = GOLD
			s.set_border_width_all(4)
		s.set_corner_radius_all(10)
		b.add_theme_stylebox_override(state, s)
	return b
