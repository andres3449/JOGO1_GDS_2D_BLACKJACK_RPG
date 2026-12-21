extends Control
## Pantalla de inicio: elegir personaje. Los personajes están en scripts/data/heroes.gd.
## Pasa el mouse sobre uno para verlo atacar.

const MAX_CARD_WIDTH := 370.0
const CARD_HEIGHT := 590.0
const GAP := 24.0
const GOLD := Color(1, 0.84, 0.4)

var fade: ColorRect
var card_size := Vector2(MAX_CARD_WIDTH, CARD_HEIGHT)

func _ready() -> void:
	var bg := TextureRect.new()
	bg.texture = load("res://assets/backgrounds/back1.png")
	bg.set_anchors_preset(PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(bg)
	var shade := ColorRect.new()
	shade.set_anchors_preset(PRESET_FULL_RECT)
	shade.color = Color(0.05, 0.04, 0.08, 0.65)
	add_child(shade)
	_label(self, "Elige tu personaje", Rect2(0, 28, 1280, 60), 48)
	var ids := Heroes.LIST.keys()
	# Las tarjetas se achican para que entren todos los personajes.
	var width := minf(MAX_CARD_WIDTH, (1280 - 40 - (ids.size() - 1) * GAP) / ids.size())
	card_size = Vector2(width, CARD_HEIGHT)
	var total := ids.size() * card_size.x + (ids.size() - 1) * GAP
	var first: Button
	for i in ids.size():
		var b := _make_card(ids[i], Vector2((1280 - total) / 2 + i * (card_size.x + GAP), 104))
		if i == 0:
			first = b
	first.grab_focus()
	var music := AudioStreamPlayer.new()
	var stream: AudioStreamOggVorbis = load("res://assets/audio/overworld.ogg")
	stream.loop = true
	music.stream = stream
	music.volume_db = -12
	music.bus = "Music"
	add_child(music)
	music.play()
	fade = ColorRect.new()
	fade.set_anchors_preset(PRESET_FULL_RECT)
	fade.color = Color(0, 0, 0, 0)
	fade.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(fade)

func _make_card(id: String, pos: Vector2) -> Button:
	var d: Dictionary = Heroes.LIST[id]
	var panel := Panel.new()
	panel.position = pos
	panel.size = card_size
	var normal := _box(Color(0.1, 0.09, 0.16, 0.92), Color(0.45, 0.45, 0.6))
	var lit := _box(Color(0.14, 0.13, 0.24, 0.96), GOLD)
	panel.add_theme_stylebox_override("panel", normal)
	add_child(panel)
	# Piso y sombra bajo el personaje
	var floor_shadow := ColorRect.new()
	floor_shadow.color = Color(0, 0, 0, 0.35)
	floor_shadow.position = Vector2(card_size.x / 2 - 70, 246)
	floor_shadow.size = Vector2(140, 10)
	panel.add_child(floor_shadow)
	var view := FighterView.new()
	panel.add_child(view)
	view.setup(d, Vector2(card_size.x / 2, 252))
	_label(panel, d.name, Rect2(10, 262, card_size.x - 20, 40), 28 if d.name.length() < 14 else 23)
	_label(panel, d.title, Rect2(10, 300, card_size.x - 20, 28), 19).modulate = GOLD
	_label(panel, "Vida %d    Ataque %d\nMagia %d    Monedas %d" % [d.hp, d.attack, d.max_mp, d.money],
		Rect2(10, 330, card_size.x - 20, 56), 19)
	var kit := []
	for item in d.items:
		kit.append(Items.LIST[item].name + (" x%d" % d.items[item] if d.items[item] > 1 else ""))
	var kit_label := _label(panel, "Mochila: " + ", ".join(kit), Rect2(14, 388, card_size.x - 28, 44), 15, true)
	kit_label.modulate = Color(0.75, 1, 0.8)
	var ability := _label(panel, d.ability, Rect2(16, 436, card_size.x - 32, 84), 16, true)
	ability.modulate = Color(0.85, 0.9, 1)
	var b := Button.new()
	b.text = "Elegir"
	b.position = Vector2(card_size.x / 2 - 100, 526)
	b.size = Vector2(200, 50)
	b.add_theme_font_size_override("font_size", 22)
	var c := Color(0.16, 0.48, 0.3)
	for state in ["normal", "hover", "pressed", "focus"]:
		var shade: Color = c.lightened(0.15) if state == "hover" or state == "focus" else c
		b.add_theme_stylebox_override(state, _box(shade, shade.lightened(0.3) if state == "focus" else shade))
	b.pressed.connect(_choose.bind(id))
	panel.add_child(b)
	var on := func():
		panel.add_theme_stylebox_override("panel", lit)
		view.show_off()
	var off := func(): panel.add_theme_stylebox_override("panel", normal)
	panel.mouse_entered.connect(on)
	panel.mouse_exited.connect(off)
	b.focus_entered.connect(on)
	b.focus_exited.connect(off)
	return b

func _choose(id: String) -> void:
	GameState.new_game(id)
	fade.mouse_filter = MOUSE_FILTER_STOP
	var t := create_tween()
	t.tween_property(fade, "color:a", 1.0, 0.4)
	await t.finished
	get_tree().change_scene_to_file("res://scenes/world.tscn")

func _label(parent: Node, text: String, rect: Rect2, font_size: int, wrap := false) -> Label:
	var l := Label.new()
	l.text = text
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = rect.size.x
	l.position = rect.position
	l.size = rect.size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.1))
	l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func _box(color: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.border_color = border
	s.set_border_width_all(3)
	s.set_corner_radius_all(10)
	return s
