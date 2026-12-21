class_name Instructions
extends ColorRect
## Instrucciones como presentación de diapositivas. Se abre desde la pantalla de inicio.
## Para agregar o cambiar una diapositiva, edita SLIDES: título, líneas y dibujo ("art").
## Avanza con los botones o con las flechas izquierda / derecha.

signal closed(play: bool)  ## play: el jugador apretó "¡A jugar!" en la última

const GOLD := Color(1, 0.84, 0.4)
const CHIP_BLUE := Color(0.18, 0.45, 0.85)
const MULT_RED := Color(0.75, 0.3, 0.2)
const WIN_GREEN := Color(0.2, 0.62, 0.32)
const LOSE_RED := Color(0.85, 0.22, 0.25)
const PANEL := Vector2(1100, 630)

const SLIDES := [
	{"title": "¿De qué trata?", "art": "fight",
		"lines": ["Eres un héroe que pelea contra monstruos por turnos.",
			"Cada golpe depende de una mano de blackjack.",
			"Cuanto más cerca de 21, más fuerte pegas. Si te pasas de 21, fallas."]},
	{"title": "Cómo se suman las cartas", "art": "cards",
		"lines": ["Del 2 al 10, cada carta vale su número.",
			"J, Q y K valen 10.",
			"El As vale 11, o 1 si con 11 te pasarías."]},
	{"title": "Tu mano es un multiplicador", "art": "table",
		"lines": ["Tu ataque se multiplica según el total de tu mano.",
			"21 es CRÍTICO: pega x2.",
			"Si te pasas de 21, el golpe falla (x0)."]},
	{"title": "Tu turno", "art": "buttons",
		"lines": ["Pedir: recibes otra carta.   Plantarse: te quedas con lo que tienes.",
			"Doblar (solo con tus 2 primeras cartas): 1 carta más y todo x2... pero si pierdes el choque, el monstruo también pega x2.",
			"El monstruo tiene una carta boca abajo y pide cartas hasta llegar a su número."]},
	{"title": "El choque", "art": "clash",
		"lines": ["Cuando los dos se plantan, se comparan las manos.",
			"El que tiene más ataca PRIMERO y pega x1.5; el otro, solo x0.5.",
			"Pasarse siempre pierde el choque. Si empatan, atacas tú primero y los dos pegan x1."]},
	{"title": "El cálculo del daño", "art": "chips",
		"lines": ["Antes de cada golpe ves el cálculo, ficha por ficha.",
			"Azul: el ataque.  Rojo: la mano.  Verde: ganaste el choque.",
			"Pon el mouse sobre los botones para ver qué hace cada uno."]},
	{"title": "Magia y consumibles", "art": "items",
		"lines": ["Los hechizos (botones azules) cuestan magia y cambian tu mano.",
			"Los consumibles están en tu Mochila: haz clic en uno para usarlo.",
			"Cada personaje empieza con objetos distintos. Compra más en las tiendas."]},
	{"title": "Cartas especiales y runas", "art": "enchants",
		"lines": ["Algunas cartas del mazo están encantadas: brillan y tienen una runa.",
			"Fuego: pegas x1.3.  Hielo: el monstruo pega x0.6.  Oro: +6 monedas.  Rayo: 6 de daño.",
			"Con una runa encantas una carta de tu mano para toda la partida."]},
	{"title": "Reliquias", "art": "relics",
		"lines": ["Objetos que te ayudan siempre, sin gastarse.",
			"Se encuentran en cofres, tiendas, misiones y monstruos especiales.",
			"En combate están debajo de tu vida: pasa el mouse para ver qué hacen."]},
	{"title": "El mundo", "art": "world",
		"lines": ["Camina con las flechas o WASD. Choca con un monstruo para pelear.",
			"Cada monstruo vencido abre camino. Al este hay dos pasos por la montaña.",
			"Busca cofres (algunos escondidos), tiendas, misiones (!) y el casino de la aldea.",
			"La posadera te cura. Tienes 3 vidas: si pierdes, despiertas en la aldea.",
			"Si pierdes las 3 vidas, es GAME OVER. ¡Vence al Dragón para ganar!"]},
]

var index := 0
var content: Control
var counter: Label
var dots: HBoxContainer
var prev: Button
var next: Button
var click: AudioStreamPlayer

func _ready() -> void:
	color = Color(0.03, 0.02, 0.06, 0.85)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var panel := Panel.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.07, 0.1, 0.32)
	box.border_color = Color(0.92, 0.93, 0.98)
	box.set_border_width_all(4)
	box.set_corner_radius_all(14)
	panel.add_theme_stylebox_override("panel", box)
	panel.position = (Vector2(1280, 720) - PANEL) / 2
	panel.size = PANEL
	add_child(panel)
	content = Control.new()
	content.size = PANEL
	panel.add_child(content)
	var back := _button("Volver", Color(0.35, 0.2, 0.25), 130)
	back.position = Vector2(PANEL.x - 150, 18)
	back.pressed.connect(func(): _close(false))
	panel.add_child(back)
	prev = _button("< Anterior", Color(0.2, 0.3, 0.55), 180)
	prev.position = Vector2(30, PANEL.y - 76)
	prev.pressed.connect(func(): _go(index - 1))
	panel.add_child(prev)
	next = _button("Siguiente >", Color(0.16, 0.48, 0.3), 180)
	next.position = Vector2(PANEL.x - 210, PANEL.y - 76)
	next.pressed.connect(_on_next)
	panel.add_child(next)
	counter = _label(panel, "", Rect2(0, PANEL.y - 92, PANEL.x, 26), 18)
	dots = HBoxContainer.new()
	dots.alignment = BoxContainer.ALIGNMENT_CENTER
	dots.add_theme_constant_override("separation", 10)
	dots.position = Vector2(0, PANEL.y - 54)
	dots.size = Vector2(PANEL.x, 20)
	panel.add_child(dots)
	for i in SLIDES.size():
		var d := ColorRect.new()
		d.custom_minimum_size = Vector2(14, 14)
		dots.add_child(d)
	click = AudioStreamPlayer.new()
	click.stream = load("res://assets/audio/cardSlide1.ogg")
	click.bus = "SFX"
	add_child(click)
	_show(0, 0)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_right"):
		_on_next()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_left"):
		_go(index - 1)
		get_viewport().set_input_as_handled()

func _on_next() -> void:
	if index == SLIDES.size() - 1:
		_close(true)
	else:
		_go(index + 1)

func _go(to: int) -> void:
	if to < 0 or to >= SLIDES.size() or to == index:
		return
	var dir := 1 if to > index else -1
	click.play()
	var t := content.create_tween()
	t.tween_property(content, "modulate:a", 0.0, 0.12)
	t.parallel().tween_property(content, "position:x", -60.0 * dir, 0.12)
	await t.finished
	_show(to, dir)

func _close(play: bool) -> void:
	closed.emit(play)
	queue_free()

## Arma la diapositiva `i` y la hace entrar desde el costado.
func _show(i: int, dir: int) -> void:
	index = i
	for c in content.get_children():
		c.queue_free()
	var slide: Dictionary = SLIDES[i]
	_label(content, slide.title, Rect2(0, 26, PANEL.x, 56), 42).modulate = GOLD
	var art := Control.new()
	art.position = Vector2(0, 100)
	art.size = Vector2(PANEL.x, 230)
	content.add_child(art)
	call("_art_" + slide.art, art)
	var text := VBoxContainer.new()
	text.position = Vector2(110, 345)
	text.size = Vector2(PANEL.x - 220, 170)
	text.add_theme_constant_override("separation", 10)
	content.add_child(text)
	for line in slide.lines:
		var l := Label.new()
		l.text = "•  " + line
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(PANEL.x - 220, 0)
		l.add_theme_font_size_override("font_size", 21 if slide.lines.size() < 4 else 19)
		text.add_child(l)
	counter.text = "%d / %d" % [i + 1, SLIDES.size()]
	for k in dots.get_child_count():
		dots.get_child(k).color = GOLD if k == i else Color(1, 1, 1, 0.25)
	prev.disabled = i == 0
	next.text = "¡A jugar!" if i == SLIDES.size() - 1 else "Siguiente >"
	content.position.x = 60.0 * dir
	content.modulate.a = 0.0 if dir != 0 else 1.0
	var t := content.create_tween()
	t.tween_property(content, "position:x", 0.0, 0.15).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(content, "modulate:a", 1.0, 0.15)
	next.grab_focus()

# --- Dibujos de cada diapositiva ---

func _art_fight(art: Control) -> void:
	var hero := FighterView.new()
	art.add_child(hero)
	hero.setup(Heroes.LIST.leonardo, Vector2(PANEL.x / 2 - 230, 215))
	hero.scale *= 0.85
	var foe := FighterView.new()
	art.add_child(foe)
	foe.setup(Enemies.LIST[3], Vector2(PANEL.x / 2 + 230, 215))
	foe.scale *= 0.6
	_label(art, "VS", Rect2(0, 80, PANEL.x, 70), 60).modulate = Color(1, 0.45, 0.4)

func _art_cards(art: Control) -> void:
	var row := _row(art, 14)
	for card in [{"suit": "Spades", "rank": "A"}, {"suit": "Hearts", "rank": "K"}]:
		row.add_child(CardView.create(card))
	row.add_child(_big("= 21", GOLD))
	row.add_child(_spacer(50))
	for card in [{"suit": "Diamonds", "rank": "7"}, {"suit": "Clubs", "rank": "5"}, {"suit": "Hearts", "rank": "Q"}]:
		row.add_child(CardView.create(card))
	row.add_child(_big("= 22", Color(1, 0.45, 0.4)))

func _art_table(art: Control) -> void:
	var row := _row(art, 8)
	for pair in [["11 o menos", "x0.25"], ["12", "x0.5"], ["15", "x0.8"], ["17", "x1"], ["18", "x1.25"],
			["19", "x1.35"], ["20", "x1.5"], ["21", "x2"], ["Te pasas", "x0"]]:
		var tint := LOSE_RED if pair[1] in ["x0", "x0.25", "x0.5"] else MULT_RED
		if pair[0] == "21":
			tint = GOLD.darkened(0.3)
		row.add_child(_chip("%s\n%s" % pair, tint, 20))

func _art_buttons(art: Control) -> void:
	var row := _row(art, 14)
	for b in [["Pedir", Color(0.16, 0.48, 0.3)], ["Plantarse", Color(0.65, 0.25, 0.2)], ["Doblar", Color(0.78, 0.45, 0.12)]]:
		var chip := _chip(b[0], b[1], 24)
		chip.custom_minimum_size = Vector2(170, 64)
		row.add_child(chip)
	row.add_child(_spacer(40))
	row.add_child(CardView.create({}, true))
	row.add_child(CardView.create({"suit": "Clubs", "rank": "7"}))
	row.add_child(_big("7 + ?", Color.WHITE))

func _art_clash(art: Control) -> void:
	var row := _row(art, 30)
	var mine := VBoxContainer.new()
	mine.add_child(_big("19", Color.WHITE))
	mine.add_child(_chip("×1.5", WIN_GREEN, 26))
	row.add_child(mine)
	row.add_child(_big("vs", Color(1, 1, 1, 0.6)))
	var theirs := VBoxContainer.new()
	theirs.add_child(_big("17", Color.WHITE))
	theirs.add_child(_chip("×0.5", LOSE_RED, 26))
	row.add_child(theirs)

func _art_chips(art: Control) -> void:
	var row := _row(art, 8)
	row.add_child(_chip("Ataque\n15", CHIP_BLUE, 22))
	row.add_child(_big("×", Color.WHITE))
	row.add_child(_chip("Mano 19\nx1.35", MULT_RED, 22))
	row.add_child(_big("×", Color.WHITE))
	row.add_child(_chip("Choque\nx1.5", WIN_GREEN, 22))
	row.add_child(_big("=", Color.WHITE))
	row.add_child(_chip("30", GOLD.darkened(0.25), 40))

func _art_items(art: Control) -> void:
	var row := _row(art, 14)
	for id in ["potion", "lupa", "trap", "shield", "joker", "smoke", "rune_fire"]:
		var card := ItemCard.create(id, 1, Vector2(96, 130))
		card.mouse_filter = Control.MOUSE_FILTER_PASS
		card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(card)

func _art_enchants(art: Control) -> void:
	var row := _row(art, 26)
	var cards := [["Hearts", "7", "fire"], ["Spades", "K", "ice"], ["Diamonds", "5", "gold"], ["Clubs", "9", "bolt"]]
	for c in cards:
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 12)
		var holder := CenterContainer.new()
		holder.add_child(CardView.create({"suit": c[0], "rank": c[1], "enchant": c[2]}))
		col.add_child(holder)
		var l := Label.new()
		l.text = Enchants.LIST[c[2]].name
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 20)
		l.modulate = Enchants.color(c[2])
		col.add_child(l)
		row.add_child(col)

func _art_relics(art: Control) -> void:
	var row := _row(art, 16)
	for id in ["trebol", "vampiro", "dado", "escudo", "herradura", "ojo"]:
		var card := ItemCard.create(id, 1, Vector2(100, 136), true)
		card.mouse_filter = Control.MOUSE_FILTER_PASS
		card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(card)

func _art_world(art: Control) -> void:
	var row := _row(art, 30)
	var things := [
		["res://assets/world/Chest.png", Rect2(0, 0, 16, 16), "Cofres"],
		["res://assets/world/Gunnar.png", Rect2(32, 0, 16, 16), "Tiendas"],
		["res://assets/world/Farmer.png", Rect2(32, 0, 16, 16), "Misiones (!)"],
		["res://assets/world/punyworld.png", Rect2(256, 528, 16, 16), "Casino"],
		["res://assets/world/lady.png", Rect2(32, 0, 16, 16), "Posadera"],
		["res://assets/sprites/Slime.png", Rect2(6, 24, 36, 24), "Monstruos"],
	]
	for t in things:
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 8)
		var tex := AtlasTexture.new()
		tex.atlas = load(t[0])
		tex.region = t[1]
		var icon := TextureRect.new()
		icon.texture = tex
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(110, 110)
		col.add_child(icon)
		var l := Label.new()
		l.text = t[2]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 20)
		col.add_child(l)
		row.add_child(col)

# --- Piezas ---

func _row(art: Control, gap: int) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", gap)
	row.size = art.size
	art.add_child(row)
	return row

func _spacer(width: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(width, 0)
	return c

func _big(text: String, tint: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 44)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.1))
	l.add_theme_constant_override("outline_size", 8)
	l.modulate = tint
	return l

func _chip(text: String, tint: Color, font_size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.1))
	l.add_theme_constant_override("outline_size", 6)
	var s := StyleBoxFlat.new()
	s.bg_color = tint
	s.set_corner_radius_all(8)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	l.add_theme_stylebox_override("normal", s)
	return l

func _label(parent: Node, text: String, rect: Rect2, font_size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.position = rect.position
	l.size = rect.size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.1))
	l.add_theme_constant_override("outline_size", 8)
	parent.add_child(l)
	return l

func _button(text: String, tint: Color, width: float) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(width, 54)
	b.size = Vector2(width, 54)
	b.add_theme_font_size_override("font_size", 20)
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		var s := StyleBoxFlat.new()
		s.bg_color = {"normal": tint, "hover": tint.lightened(0.15), "pressed": tint.darkened(0.2),
			"disabled": Color(0.2, 0.2, 0.25), "focus": Color(0, 0, 0, 0)}[state]
		if state == "focus":
			s.border_color = GOLD
			s.set_border_width_all(3)
		s.set_corner_radius_all(8)
		b.add_theme_stylebox_override(state, s)
	return b
