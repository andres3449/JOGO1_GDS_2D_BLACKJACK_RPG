class_name TitleScreen
extends Control
## Pantalla de inicio: título del juego y menú (Jugar, Instrucciones, Opciones, Créditos, Salir).
## Para cambiar el nombre del juego, edita TITLE y SUBTITLE.

const TITLE := "Cartas y Espadas"
const SUBTITLE := "Un RPG de blackjack"
const GOLD := Color(1, 0.84, 0.4)
const FALLING_CARDS := 16

var menu: VBoxContainer
var fade: ColorRect
var title: Label
var cards := []        ## Cartas que caen de fondo: [{"node", "speed", "spin"}]
var heroes := []
var click: AudioStreamPlayer
var options: Control   ## Ventana de opciones abierta (o null)

func _ready() -> void:
	var bg := TextureRect.new()
	bg.texture = load("res://assets/backgrounds/back5.png")
	bg.set_anchors_preset(PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(bg)
	var shade := ColorRect.new()
	shade.set_anchors_preset(PRESET_FULL_RECT)
	shade.color = Color(0.04, 0.03, 0.08, 0.6)
	add_child(shade)
	_make_falling_cards()
	_make_heroes()
	# Título con sombra, que flota despacito
	var shadow := _label(self, TITLE, Rect2(6, 66, 1280, 110), 92)
	shadow.modulate = Color(0, 0, 0, 0.5)
	title = _label(self, TITLE, Rect2(0, 60, 1280, 110), 92)
	title.add_theme_color_override("font_color", GOLD)
	title.add_theme_constant_override("outline_size", 16)
	title.pivot_offset = title.size / 2
	var bob := create_tween().set_loops()
	bob.tween_property(title, "position:y", 52.0, 1.6).set_trans(Tween.TRANS_SINE)
	bob.parallel().tween_property(shadow, "position:y", 58.0, 1.6).set_trans(Tween.TRANS_SINE)
	bob.tween_property(title, "position:y", 60.0, 1.6).set_trans(Tween.TRANS_SINE)
	bob.parallel().tween_property(shadow, "position:y", 66.0, 1.6).set_trans(Tween.TRANS_SINE)
	_label(self, SUBTITLE, Rect2(0, 172, 1280, 40), 28).modulate = Color(0.9, 0.92, 1)
	menu = VBoxContainer.new()
	menu.position = Vector2(490, 268)
	menu.size = Vector2(300, 320)
	menu.add_theme_constant_override("separation", 16)
	add_child(menu)
	var defs := [["Jugar", Color(0.16, 0.48, 0.3), _play], ["Instrucciones", Color(0.2, 0.3, 0.55), _open_instructions],
		["Opciones", Color(0.2, 0.3, 0.55), _open_options], ["Créditos", Color(0.2, 0.3, 0.55), _open_credits],
		["Salir", Color(0.6, 0.22, 0.2), func(): get_tree().quit()]]
	for d in defs:
		var b := _button(d[0], d[1], Vector2(300, 58), 26)
		b.pressed.connect(d[2])
		b.mouse_entered.connect(func(): b.grab_focus())
		b.focus_entered.connect(_tick)
		menu.add_child(b)
	_label(self, "Mouse, o flechas + Enter   ·   Esc: salir", Rect2(0, 684, 1280, 26), 16).modulate = Color(1, 1, 1, 0.6)
	var music := AudioStreamPlayer.new()
	var stream: AudioStreamOggVorbis = load("res://assets/audio/overworld.ogg")
	stream.loop = true
	music.stream = stream
	music.volume_db = -12
	music.bus = "Music"
	add_child(music)
	music.play()
	click = AudioStreamPlayer.new()
	click.stream = load("res://assets/audio/cardPlace1.ogg")
	click.bus = "SFX"
	add_child(click)
	var show := Timer.new()  # De vez en cuando un personaje hace su ataque
	show.wait_time = 2.2
	show.autostart = true
	show.timeout.connect(func(): heroes.pick_random().show_off())
	add_child(show)
	fade = ColorRect.new()
	fade.set_anchors_preset(PRESET_FULL_RECT)
	fade.color = Color(0, 0, 0, 1)
	fade.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(fade)
	create_tween().tween_property(fade, "color:a", 0.0, 0.6)
	menu.get_child(0).grab_focus.call_deferred()

func _tick() -> void:
	click.pitch_scale = randf_range(0.95, 1.1)
	click.play()

## Cartas de la baraja que caen girando detrás del título.
func _make_falling_cards() -> void:
	var layer := Control.new()
	layer.set_anchors_preset(PRESET_FULL_RECT)
	layer.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(layer)
	for i in FALLING_CARDS:
		var card := CardView.create({"suit": Deck.SUITS.pick_random(), "rank": Deck.RANKS.pick_random()})
		card.modulate.a = randf_range(0.18, 0.4)
		card.scale = Vector2.ONE * randf_range(0.5, 0.9)
		card.position = Vector2(randf_range(-40, 1240), randf_range(-150, 720))
		card.rotation = randf_range(-PI, PI)
		layer.add_child(card)
		cards.append({"node": card, "speed": randf_range(25, 60), "spin": randf_range(-0.6, 0.6)})

func _process(delta: float) -> void:
	for c in cards:
		var n: Control = c.node
		n.position.y += c.speed * delta
		n.rotation += c.spin * delta
		if n.position.y > 760:
			n.position = Vector2(randf_range(-40, 1240), -150)

## Los personajes jugables, de pie a los costados del menú.
func _make_heroes() -> void:
	var spots := [Vector2(150, 640), Vector2(320, 640), Vector2(960, 640), Vector2(1130, 640)]
	var ids := Heroes.LIST.keys()
	for i in mini(ids.size(), spots.size()):
		var floor_shadow := ColorRect.new()
		floor_shadow.color = Color(0, 0, 0, 0.35)
		floor_shadow.position = spots[i] + Vector2(-60, -6)
		floor_shadow.size = Vector2(120, 10)
		add_child(floor_shadow)
		var view := FighterView.new()
		add_child(view)
		view.setup(Heroes.LIST[ids[i]], spots[i])
		if spots[i].x > 640:
			view.flip_h = not view.flip_h  # Los de la derecha miran al centro
		heroes.append(view)

func _play() -> void:
	menu.hide()
	var t := create_tween()
	t.tween_property(fade, "color:a", 1.0, 0.4)
	await t.finished
	get_tree().change_scene_to_file("res://scenes/select.tscn")

func _open_credits() -> void:
	menu.hide()
	Ending.won = false
	var t := create_tween()
	t.tween_property(fade, "color:a", 1.0, 0.4)
	await t.finished
	get_tree().change_scene_to_file("res://scenes/ending.tscn")

func _open_instructions() -> void:
	menu.hide()
	var slides := Instructions.new()
	add_child(slides)
	slides.closed.connect(func(play: bool):
		if play:
			_play()
		else:
			menu.show()
			menu.get_child(1).grab_focus())

# --- Opciones ---

func _open_options() -> void:
	menu.hide()
	options = ColorRect.new()
	options.color = Color(0.03, 0.02, 0.06, 0.8)
	options.set_anchors_preset(PRESET_FULL_RECT)
	add_child(options)
	var panel := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.07, 0.1, 0.32)
	box.border_color = Color(0.92, 0.93, 0.98)
	box.set_border_width_all(4)
	box.set_corner_radius_all(14)
	box.set_content_margin_all(30)
	panel.add_theme_stylebox_override("panel", box)
	panel.position = Vector2(290, 70)
	panel.custom_minimum_size = Vector2(700, 580)
	options.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 22)
	panel.add_child(col)
	var head := _label(col, "Opciones", Rect2(), 42)
	head.add_theme_color_override("font_color", GOLD)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 22)
	col.add_child(grid)
	var first := _slider(grid, "Volumen general", "master")
	_slider(grid, "Música", "music")
	_slider(grid, "Efectos de sonido", "sfx")
	# Pantalla completa
	_row_label(grid, "Pantalla completa")
	var full := CheckButton.new()
	full.button_pressed = Settings.fullscreen
	full.toggled.connect(func(on: bool):
		Settings.fullscreen = on
		Settings.apply())
	grid.add_child(full)
	grid.add_child(Control.new())
	# Velocidad del combate
	_row_label(grid, "Velocidad del combate")
	var speeds := HBoxContainer.new()
	speeds.add_theme_constant_override("separation", 8)
	var group := ButtonGroup.new()
	for id in Settings.SPEEDS:
		var b := _button(Settings.SPEED_NAMES[id], Color(0.2, 0.3, 0.55), Vector2(100, 44), 18)
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = Settings.speed == id
		b.toggled.connect(func(on: bool):
			if on:
				Settings.speed = id
				_tick())
		speeds.add_child(b)
	grid.add_child(speeds)
	grid.add_child(Control.new())
	# Ayudas
	_row_label(grid, "Ayudas en combate")
	var hints := CheckButton.new()
	hints.button_pressed = Settings.hints
	hints.tooltip_text = "Muestra \"Si te plantas...\" y cuánto pegarías"
	hints.toggled.connect(func(on: bool): Settings.hints = on)
	grid.add_child(hints)
	grid.add_child(Control.new())
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 20)
	col.add_child(buttons)
	var reset := _button("Restablecer", Color(0.4, 0.3, 0.2), Vector2(200, 54), 20)
	reset.pressed.connect(func():
		Settings.reset()
		Settings.apply()
		options.queue_free()
		_open_options())
	buttons.add_child(reset)
	var back := _button("Volver", Color(0.16, 0.48, 0.3), Vector2(200, 54), 20)
	back.pressed.connect(_close_options)
	buttons.add_child(back)
	first.grab_focus()

func _row_label(grid: GridContainer, text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 21)
	l.custom_minimum_size = Vector2(250, 0)
	grid.add_child(l)

## Barra de volumen. Se oye el cambio al momento.
func _slider(grid: GridContainer, text: String, key: String) -> HSlider:
	_row_label(grid, text)
	var s := HSlider.new()
	s.min_value = 0
	s.max_value = 100
	s.step = 5
	s.value = Settings.get(key) * 100
	s.custom_minimum_size = Vector2(260, 30)
	s.size_flags_vertical = SIZE_SHRINK_CENTER
	grid.add_child(s)
	var value := Label.new()
	value.text = "%d%%" % s.value
	value.custom_minimum_size = Vector2(60, 0)
	value.add_theme_font_size_override("font_size", 20)
	grid.add_child(value)
	s.value_changed.connect(func(v: float):
		Settings.set(key, v / 100.0)
		Settings.apply(false)
		value.text = "%d%%" % v
		if key != "music":
			_tick())
	return s

func _close_options() -> void:
	Settings.save()
	options.queue_free()
	options = null
	menu.show()
	menu.get_child(2).grab_focus()

# --- Piezas ---

func _label(parent: Node, text: String, rect: Rect2, font_size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.position = rect.position
	l.size = rect.size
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
	for state in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
		var s := StyleBoxFlat.new()
		s.bg_color = {"normal": tint, "hover": tint.lightened(0.15), "pressed": tint.lightened(0.3),
			"hover_pressed": tint.lightened(0.3), "focus": Color(0, 0, 0, 0)}[state]
		if state == "focus":
			s.border_color = GOLD
			s.set_border_width_all(4)
		if state == "pressed" or state == "hover_pressed":
			s.border_color = GOLD
			s.set_border_width_all(3)
		s.set_corner_radius_all(10)
		b.add_theme_stylebox_override(state, s)
	return b
