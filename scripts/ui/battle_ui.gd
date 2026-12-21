extends CanvasLayer
## Todo lo que se ve y se oye en el combate. Avisa con señales qué tocó el jugador:
## "hit", "stand", el id de un hechizo o "item:<id>" para un consumible.

signal action_chosen(action: String)
signal overlay_chosen(id: String)

const HERO_FEET := Vector2(300, 392)
const ENEMY_FEET := Vector2(980, 392)
const HAND_Y := 440.0
const CENTER := Vector2(640, 300)
const MULT_RED := Color(0.85, 0.22, 0.25)
const CHIP_BLUE := Color(0.18, 0.45, 0.85)
const WIN_GREEN := Color(0.2, 0.62, 0.32)
const GOLD := Color(1, 0.82, 0.3)

var background: TextureRect
var hero_view: FighterView
var enemy_view: FighterView
var hero_info: Dictionary
var enemy_info: Dictionary
var message: Label
var preview: Label
var peek_box: VBoxContainer
var bag: HBoxContainer
var bag_cards := {}     ## id -> ItemCard en la mochila
var buttons := {}
var hands := {}
var totals := {}
var badges := {}        ## Multiplicador encima de cada mano
var shown := {}         ## Cuántas cartas se ven de cada mano (para animar la nueva)
var fx: Control         ## Capa de efectos (cartas volando, cálculos)
var relic_row: HBoxContainer  ## Reliquias, debajo de tu vida
var vignette: ColorRect ## Borde rojo que late cuando te queda poca vida
var danger := 0.0       ## 0 = vida sana, 1 = casi muerto
var clock := 0.0
var overlay: Control
var music: AudioStreamPlayer
var sfx := {}

func _ready() -> void:
	background = TextureRect.new()
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	add_child(background)
	hero_view = FighterView.new()
	enemy_view = FighterView.new()
	add_child(hero_view)
	add_child(enemy_view)
	hero_info = _make_info(Vector2(24, 16), true)
	enemy_info = _make_info(Vector2(916, 16), false)
	message = _label(Rect2(340, 104, 600, 40), 24)
	for is_hero in [true, false]:
		hands[is_hero] = Control.new()
		add_child(hands[is_hero])
		var x := HERO_FEET.x if is_hero else ENEMY_FEET.x
		totals[is_hero] = _label(Rect2(x - 150, HAND_Y + 118, 300, 34), 24)
		badges[is_hero] = _badge(x)
	preview = _label(Rect2(405, 455, 470, 120), 17)
	_make_bag()
	_make_buttons()
	_make_peek()
	_make_relics()
	_make_vignette()
	fx = Control.new()
	fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fx)
	_make_audio()

# --- Construcción ---

func _label(rect: Rect2, font_size: int, parent: Node = self) -> Label:
	var l := Label.new()
	l.position = rect.position
	l.size = rect.size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.1))
	l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func _box(color: Color, radius := 6) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(8)
	return s

func _bar(pos: Vector2, height: float, color: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.add_theme_stylebox_override("background", _box(Color(0.1, 0.08, 0.12, 0.85), 4))
	b.add_theme_stylebox_override("fill", _box(color, 4))
	b.position = pos
	add_child(b)
	b.size = Vector2(340, height)
	return b

func _make_info(pos: Vector2, is_hero: bool) -> Dictionary:
	var info := {"name": _label(Rect2(pos, Vector2(340, 30)), 22)}
	info.hp = _bar(pos + Vector2(0, 34), 24, Color(0.8, 0.2, 0.22))
	info.hp_text = _label(Rect2(pos + Vector2(0, 33), Vector2(340, 24)), 16)
	if is_hero:
		info.mp = _bar(pos + Vector2(0, 64), 20, Color(0.2, 0.45, 0.85))
		info.mp_text = _label(Rect2(pos + Vector2(0, 62), Vector2(340, 22)), 15)
		info.extra = _label(Rect2(pos + Vector2(0, 88), Vector2(340, 24)), 17)
	else:
		info.extra = _label(Rect2(pos + Vector2(-20, 62), Vector2(380, 48)), 15)
		info.extra.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.extra.modulate = GOLD
	return info

## Cuadro rojo con el multiplicador, como las fichas de un juego de cartas.
func _badge(x: float) -> Label:
	var l := _label(Rect2(x - 110, HAND_Y - 40, 220, 36), 26)
	l.add_theme_stylebox_override("normal", _box(MULT_RED, 8))
	l.size = Vector2(0, 0)
	l.hide()
	return l

func _button(text: String, id: String, width: float, color: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(width, 58)
	b.add_theme_font_size_override("font_size", 18)
	b.add_theme_stylebox_override("normal", _box(color))
	b.add_theme_stylebox_override("hover", _box(color.lightened(0.15)))
	b.add_theme_stylebox_override("pressed", _box(color.darkened(0.2)))
	b.add_theme_stylebox_override("disabled", _box(Color(0.2, 0.19, 0.23, 0.9)))
	b.set_meta("id", id)
	return b

func _make_buttons() -> void:
	var row := HBoxContainer.new()
	row.position = Vector2(0, 638)
	row.size = Vector2(1280, 60)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	add_child(row)
	var defs := [["hit", "Pedir", Color(0.16, 0.48, 0.3)], ["stand", "Plantarse", Color(0.65, 0.25, 0.2)],
		["double", "Doblar", Color(0.78, 0.45, 0.12)]]
	for id in Spells.LIST:
		defs.append([id, Spells.LIST[id].name, Color(0.2, 0.3, 0.55)])
	for d in defs:
		var b := _button(d[1], d[0], 150, d[2])
		b.disabled = true
		b.pressed.connect(func(): action_chosen.emit(d[0]))
		if Spells.LIST.has(d[0]):
			b.tooltip_text = Spells.LIST[d[0]].info
		if d[0] == "double":
			b.tooltip_text = "Solo con tus 2 primeras cartas: recibes 1 carta más y te plantas.\nPegas x2... pero si pierdes el choque, el monstruo también pega x2."
		row.add_child(b)
		buttons[d[0]] = b

## Mochila: los consumibles como cartas, arriba al centro.
func _make_bag() -> void:
	var title := _label(Rect2(440, 146, 400, 22), 15)
	title.text = "Mochila (clic para usar)"
	title.modulate = Color(0.85, 0.9, 1)
	bag = HBoxContainer.new()
	bag.position = Vector2(240, 172)
	bag.size = Vector2(800, ItemCard.SIZE.y)
	bag.alignment = BoxContainer.ALIGNMENT_CENTER
	bag.add_theme_constant_override("separation", 8)
	add_child(bag)

## Reliquias: íconos pequeños debajo de tu vida (pasa el mouse para ver qué hacen).
func _make_relics() -> void:
	relic_row = HBoxContainer.new()
	relic_row.position = Vector2(24, 140)
	relic_row.add_theme_constant_override("separation", 4)
	add_child(relic_row)

func _fill_relics() -> void:
	for c in relic_row.get_children():
		c.queue_free()
	for id in GameState.relics:
		relic_row.add_child(_relic_icon(id, 30))

func _relic_icon(id: String, size: float) -> TextureRect:
	var icon := TextureRect.new()
	icon.texture = Relics.icon(id)
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.custom_minimum_size = Vector2(size, size)
	icon.size = Vector2(size, size)
	icon.tooltip_text = "%s: %s" % [Relics.LIST[id].name, Relics.LIST[id].info]
	return icon

func _make_vignette() -> void:
	vignette = ColorRect.new()
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
uniform float strength = 0.0;
void fragment() {
	float d = length(UV - vec2(0.5)) * 1.45;
	COLOR = vec4(0.75, 0.0, 0.05, smoothstep(0.55, 1.0, d) * strength);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	vignette.material = mat
	add_child(vignette)

func _process(delta: float) -> void:
	clock += delta
	if vignette:
		vignette.material.set_shader_parameter("strength", danger * (0.7 + 0.3 * sin(clock * 5.0)))

func _make_peek() -> void:
	peek_box = VBoxContainer.new()
	peek_box.position = Vector2(598, 296)
	add_child(peek_box)
	peek_box.hide()

func _make_audio() -> void:
	music = AudioStreamPlayer.new()
	music.volume_db = -12
	music.bus = "Music"
	add_child(music)
	for id in ["cardPlace1", "cardSlide1", "chipsCollide1", "dieThrow1"]:
		var p := AudioStreamPlayer.new()
		p.stream = load("res://assets/audio/%s.ogg" % id)
		p.bus = "SFX"
		add_child(p)
		sfx[id] = p

func play_music(id: String, loop := true) -> void:
	var stream: AudioStreamMP3 = load("res://assets/audio/%s.mp3" % id)
	if music.stream == stream and music.playing:
		return
	stream.loop = loop
	music.stream = stream
	music.play()

func _sound(id: String, pitch := 1.0) -> void:
	sfx[id].pitch_scale = pitch
	sfx[id].play()

# --- Lo que usa battle.gd ---

func setup_fight(hero: Combatant, enemy: Combatant, data: Dictionary) -> void:
	background.texture = load("res://assets/backgrounds/%s.png" % data.background)
	hero_view.setup(hero.look, HERO_FEET)
	enemy_view.setup(data, ENEMY_FEET)
	play_music(data.music)
	clear_hands()
	refresh(hero, enemy, null, {})
	lock()

func say(text: String) -> void:
	message.text = text

## Pinta barras, botones, mochila y, si es tu turno (hand), cuánto pegarías.
## bust_chance: probabilidad de pasarse si pide (solo quien cuenta cartas; -1 = no mostrar).
## usable: id de consumible -> si se puede usar ahora.
## can_double: si se puede doblar la apuesta ahora.
func refresh(hero: Combatant, enemy: Combatant, hand: Hand, used: Dictionary, bust_chance := -1.0, usable := {}, can_double := false) -> void:
	_fill_info(hero_info, hero)
	_fill_info(enemy_info, enemy)
	hero_info.extra.text = "Vidas %d/%d   Monedas %d%s" % [GameState.lives, GameState.MAX_LIVES, GameState.money, "   Escudo puesto" if hero.shield else ""]
	enemy_info.extra.text = enemy.look.get("rule", "")
	danger = clampf((0.35 - float(hero.hp) / hero.max_hp) / 0.35, 0.0, 1.0) if hero.hp > 0 else 1.0
	_fill_relics()
	for id in Spells.LIST:
		var cost := Spells.cost(id, hero)
		buttons[id].text = "%s\n%d MP" % [Spells.LIST[id].name, cost]
		buttons[id].disabled = hero.mp < cost or used.has(id) or (id == "vision" and (peek_box.visible or hero.sees_next))
	buttons.hit.disabled = false
	buttons.stand.disabled = false
	buttons.double.disabled = not can_double
	_fill_bag(usable if hand else {})
	preview.text = ""
	if hand:
		var m := Damage.multiplier_for(hero, hand, used.has("insure"))
		set_badge(true, "x%s" % num(m))
		var bonus := 1.0
		if not hand.is_bust():
			bonus = pow(Enchants.LIST.fire.mult, Enchants.count(hand, "fire"))
		var base := hero.attack * m * bonus
		preview.text = "Si te plantas: %d × %s%s = %d\nGanas el choque (×%s): %d\nPierdes el choque (×0.5): %d" % [
			hero.attack, num(m), (" × fuego %s" % num(bonus)) if bonus != 1.0 else "", roundi(base),
			num(hero.clash_win), roundi(base * hero.clash_win), roundi(base * Damage.CLASH_LOSE)]
		if bust_chance >= 0.0:
			preview.text += "\nSi pides: %d%% de pasarte" % roundi(bust_chance * 100)
		if can_double:
			preview.text += "\nDoblar: 1 carta y todo x2 (su golpe también si pierdes)"
		if not Settings.hints:  # Opciones → ayudas en combate
			preview.text = ""

func _fill_info(info: Dictionary, who: Combatant) -> void:
	info.name.text = "%s   ATQ %d" % [who.name, who.attack]
	info.hp.max_value = who.max_hp
	info.hp.value = who.hp
	info.hp_text.text = "%d / %d" % [who.hp, who.max_hp]
	if info.has("mp"):
		info.mp.max_value = who.max_mp
		info.mp.value = who.mp
		info.mp_text.text = "%d / %d MP" % [who.mp, who.max_mp]

func _fill_bag(usable: Dictionary) -> void:
	for c in bag.get_children():
		c.queue_free()
	bag_cards.clear()
	for id in Items.LIST:
		var count: int = GameState.items.get(id, 0)
		if count <= 0:
			continue
		var card := ItemCard.create(id, count)
		card.disabled = not usable.get(id, false)
		card.pressed.connect(func(): action_chosen.emit("item:" + id))
		bag.add_child(card)
		bag_cards[id] = card

func lock() -> void:
	for b in buttons.values():
		b.disabled = true
	for c in bag_cards.values():
		c.disabled = true

func clear_hands() -> void:
	for is_hero in hands:
		for c in hands[is_hero].get_children():
			c.queue_free()
		totals[is_hero].text = ""
		badges[is_hero].hide()
		shown[is_hero] = 0

## Dibuja la mano. Las primeras `hidden` cartas van boca abajo. La carta nueva entra deslizándose.
func show_hand(is_hero: bool, hand: Hand, hidden := 0) -> void:
	var box: Control = hands[is_hero]
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()
	var n := hand.cards.size()
	var step := minf(CardView.SIZE.x + 6, 300.0 / n)
	var center := HERO_FEET.x if is_hero else ENEMY_FEET.x
	var start := center - (step * (n - 1) + CardView.SIZE.x) / 2
	for i in n:
		var view := CardView.create(hand.cards[i], i < hidden)
		view.set_meta("card", hand.cards[i])
		view.set_meta("hidden", i < hidden)
		view.position = Vector2(start + step * i, HAND_Y)
		box.add_child(view)
		if i >= shown.get(is_hero, 0):
			view.modulate.a = 0.0
			view.position.y -= 30
			var t: Tween = view.create_tween()
			t.tween_property(view, "position:y", HAND_Y, 0.15)
			t.parallel().tween_property(view, "modulate:a", 1.0, 0.15)
	shown[is_hero] = n
	_show_total(is_hero, hand, hidden)
	_sound("cardPlace1")

func _show_total(is_hero: bool, hand: Hand, hidden: int) -> void:
	var l: Label = totals[is_hero]
	if hidden > 0:
		var seen := Hand.new()
		seen.cards = hand.cards.slice(hidden)
		l.text = "?" if seen.cards.is_empty() else "%d + ?" % seen.total()
		l.modulate = Color.WHITE
		return
	l.text = "%d / %d" % [hand.total(), hand.limit] if is_hero else str(hand.total())
	l.modulate = Color(1, 0.45, 0.4) if hand.is_bust() else Color.WHITE

## Da vuelta las cartas ocultas del monstruo, una por una.
func reveal(hand: Hand) -> void:
	for view in hands[false].get_children():
		if not view.get_meta("hidden", false):
			continue
		view.set_meta("hidden", false)
		var t: Tween = view.create_tween()
		t.tween_property(view, "scale:x", 0.0, 0.12)
		t.tween_callback(func():
			view.texture = CardView.face(view.get_meta("card"))
			view.show_enchant(view.get_meta("card")))
		t.tween_property(view, "scale:x", 1.0, 0.12)
		_sound("cardSlide1")
		await t.finished
	_show_total(false, hand, 0)

func set_badge(is_hero: bool, text: String, color := MULT_RED) -> void:
	var l: Label = badges[is_hero]
	l.text = " %s " % text
	l.add_theme_stylebox_override("normal", _box(color, 8))
	l.size = Vector2.ZERO
	l.reset_size()
	var x := HERO_FEET.x if is_hero else ENEMY_FEET.x
	l.position = Vector2(x - l.size.x / 2, HAND_Y - l.size.y - 6)
	l.pivot_offset = l.size / 2
	l.show()

func show_peek(card: Dictionary) -> void:
	hide_peek()
	var l := Label.new()
	l.text = "Próxima"
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	peek_box.add_child(l)
	peek_box.add_child(CardView.create(card))
	peek_box.show()
	_sound("cardSlide1")

func hide_peek() -> void:
	for c in peek_box.get_children():
		peek_box.remove_child(c)
		c.queue_free()
	peek_box.hide()

# --- Animaciones ---

func _pop(node: Control, to := 1.0, time := 0.22) -> Tween:
	node.pivot_offset = node.size / 2
	node.scale = Vector2.ZERO
	var t := node.create_tween()
	t.tween_property(node, "scale", Vector2.ONE * to * 1.25, time * 0.6).set_ease(Tween.EASE_OUT)
	t.tween_property(node, "scale", Vector2.ONE * to, time * 0.4)
	return t

## Texto grande en el centro que aparece y se va.
func play_banner(text: String, color := GOLD, hold := 0.9) -> void:
	var l := _label(Rect2(0, 286, 1280, 90), 64, fx)
	l.text = text
	l.modulate = color
	_pop(l)
	_sound("dieThrow1")
	burst(Vector2(640, 330), color, 30)
	shake(6.0, 0.25)
	await get_tree().create_timer(hold).timeout
	var t := l.create_tween()
	t.tween_property(l, "modulate:a", 0.0, 0.25)
	t.tween_callback(l.queue_free)

## El consumible sale de la mochila como carta, va al centro, se desintegra
## y sus pedazos vuelan hacia el personaje, que brilla del color del objeto.
func play_item_card(id: String) -> void:
	var from: Control = bag_cards.get(id)
	var card := ItemCard.create(id)
	card.disabled = false
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.add_child(card)
	card.global_position = from.global_position if from else CENTER
	if from:
		from.modulate.a = 0.3
	_sound("cardSlide1")
	var big := 1.8
	var target := CENTER - ItemCard.SIZE / 2
	var t := card.create_tween()
	t.tween_property(card, "position", target, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(card, "scale", Vector2.ONE * big, 0.3)
	t.parallel().tween_property(card, "rotation", deg_to_rad(-6), 0.3)
	t.tween_property(card, "rotation", deg_to_rad(6), 0.12)
	t.tween_property(card, "rotation", 0.0, 0.1)
	t.tween_property(card, "modulate", Color(2, 2, 2), 0.1)
	await t.finished
	var label := _label(Rect2(0, CENTER.y + 95, 1280, 40), 26, fx)
	label.text = Items.LIST[id].name + "!"
	label.modulate = Items.color(id).lightened(0.5)
	_pop(label)
	# Se desintegra en pedazos que vuelan al personaje
	var col := Items.color(id)
	var center := card.global_position + ItemCard.SIZE * big / 2
	var piece := ItemCard.SIZE * big / Vector2(6, 8)
	var aim := hero_view.global_position + Vector2(0, -90)
	card.queue_free()
	_sound("chipsCollide1", 1.3)
	for row in 8:
		for c in 6:
			var r := ColorRect.new()
			r.color = [col, col.lightened(0.35), Color.WHITE, GOLD].pick_random()
			r.size = piece
			r.pivot_offset = piece / 2
			r.position = center - ItemCard.SIZE * big / 2 + Vector2(c, row) * piece
			r.mouse_filter = Control.MOUSE_FILTER_IGNORE
			fx.add_child(r)
			var burst := r.position + Vector2(randf_range(-60, 60), randf_range(-60, 40))
			var end := aim + Vector2(randf_range(-30, 30), randf_range(-40, 40))
			var pt := r.create_tween()
			pt.tween_property(r, "position", burst, 0.18).set_ease(Tween.EASE_OUT)
			pt.tween_interval(randf_range(0.0, 0.12))
			pt.tween_property(r, "position", end, 0.3).set_ease(Tween.EASE_IN)
			pt.parallel().tween_property(r, "scale", Vector2.ONE * 0.2, 0.3)
			pt.parallel().tween_property(r, "rotation", randf_range(-3, 3), 0.3)
			pt.tween_callback(r.queue_free)
	await get_tree().create_timer(0.55).timeout
	# El personaje lo consume
	var glow := hero_view.create_tween()
	glow.tween_property(hero_view, "modulate", col.lightened(0.6) * 1.6, 0.12)
	glow.tween_property(hero_view, "modulate", Color.WHITE, 0.35)
	_sound("cardPlace1", 1.4)
	await hero_view.bounce()
	var lt := label.create_tween()
	lt.tween_property(label, "modulate:a", 0.0, 0.3)
	lt.tween_callback(label.queue_free)

## Regalo (blackjack natural): la carta aparece en el centro y vuela a la mochila.
func play_gift(id: String) -> void:
	var card := ItemCard.create(id)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.position = CENTER - ItemCard.SIZE / 2
	fx.add_child(card)
	_pop(card, 1.6, 0.3)
	var label := _label(Rect2(0, CENTER.y + 90, 1280, 40), 26, fx)
	label.text = "¡Te regalan: %s!" % Items.LIST[id].name
	label.modulate = GOLD
	_sound("cardSlide1")
	await get_tree().create_timer(1.0).timeout
	var t := card.create_tween()
	t.tween_property(card, "position", bag.global_position + Vector2(bag.size.x / 2, 0), 0.35).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(card, "scale", Vector2.ONE * 0.6, 0.35)
	t.parallel().tween_property(label, "modulate:a", 0.0, 0.35)
	await t.finished
	card.queue_free()
	label.queue_free()
	_sound("cardPlace1")

## Monedas ganadas: suben desde el centro hacia el contador.
func play_coins(amount: int) -> void:
	var l := _label(Rect2(0, CENTER.y + 40, 1280, 60), 44, fx)
	l.text = "+%d monedas" % amount
	l.modulate = GOLD
	_pop(l)
	_sound("chipsCollide1", 1.5)
	await get_tree().create_timer(0.8).timeout
	var t := l.create_tween()
	t.tween_property(l, "position:y", l.position.y - 60, 0.4).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(l, "modulate:a", 0.0, 0.4)
	t.tween_callback(l.queue_free)
	await t.finished

## Choque: se comparan las manos y cada uno recibe su multiplicador.
func play_clash(hero_hand: Hand, foe_hand: Hand, result: int) -> void:
	var a := "Te pasaste" if hero_hand.is_bust() else str(hero_hand.total())
	var b := "Se pasó" if foe_hand.is_bust() else str(foe_hand.total())
	preview.text = ""
	var l := _label(Rect2(0, 440, 1280, 70), 52, fx)
	l.text = "%s   vs   %s" % [a, b]
	_pop(l)
	_sound("chipsCollide1")
	await get_tree().create_timer(0.6).timeout
	var verdict := _label(Rect2(0, 505, 1280, 50), 34, fx)
	verdict.text = ["¡Pierdes el choque!", "Empate", "¡Ganas el choque!"][result + 1]
	verdict.modulate = [MULT_RED.lightened(0.3), Color.WHITE, WIN_GREEN.lightened(0.3)][result + 1]
	_pop(verdict)
	_sound("dieThrow1")
	if result != 0:
		set_badge(true, "×%s" % num(Damage.clash_mult(result)), WIN_GREEN if result > 0 else MULT_RED)
		set_badge(false, "×%s" % num(Damage.clash_mult(-result)), WIN_GREEN if result < 0 else MULT_RED)
		_pop(badges[true])
		_pop(badges[false])
	await get_tree().create_timer(1.1).timeout
	var t := l.create_tween()
	t.tween_property(l, "modulate:a", 0.0, 0.25)
	t.parallel().tween_property(verdict, "modulate:a", 0.0, 0.25)
	t.tween_callback(l.queue_free)
	t.tween_callback(verdict.queue_free)
	await t.finished

## El cálculo del daño, ficha por ficha: [Ataque 14] × [Mano 19 x1.35] × [Choque x1.5] = 28
func play_calc(attacker_name: String, breakdown: Dictionary) -> void:
	preview.text = ""
	var title := _label(Rect2(0, 286, 1280, 30), 22, fx)
	title.text = "Daño de %s" % attacker_name
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6)
	row.position = Vector2(0, 318)
	row.size = Vector2(1280, 64)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.add_child(row)
	var steps: Array = breakdown.steps
	for i in steps.size():
		if i > 0:
			var x := _label(Rect2(), 26, row)
			x.text = "×"
		var is_mult := i > 0
		var value: float = steps[i][1]
		var color := CHIP_BLUE
		if is_mult:
			color = MULT_RED if value < 1.0 else (WIN_GREEN if steps[i][0] == "Choque" else Color(0.75, 0.3, 0.2))
			match steps[i][0]:
				"Escudo": color = Color(0.35, 0.45, 0.6)
				"Doblar": color = Color(0.85, 0.5, 0.1)
				"Fuego": color = Enchants.color("fire").darkened(0.25)
				"Hielo": color = Enchants.color("ice").darkened(0.45)
		var chip := _chip("%s\n%s" % [steps[i][0], ("x" + num(value)) if is_mult else str(int(value))], color, 18)
		row.add_child(chip)
		await get_tree().process_frame
		_pop(chip)
		_sound("chipsCollide1", 0.9 + i * 0.15)
		await get_tree().create_timer(0.32).timeout
	var eq := _label(Rect2(), 30, row)
	eq.text = "="
	var total := _chip(str(breakdown.total), GOLD.darkened(0.25) if breakdown.total > 0 else Color(0.3, 0.3, 0.35), 32)
	row.add_child(total)
	await get_tree().process_frame
	_pop(total, 1.0, 0.3)
	_sound("dieThrow1")
	await get_tree().create_timer(0.8).timeout
	var t := row.create_tween()
	t.tween_property(row, "modulate:a", 0.0, 0.25)
	t.parallel().tween_property(title, "modulate:a", 0.0, 0.25)
	t.tween_callback(row.queue_free)
	t.tween_callback(title.queue_free)

func _chip(text: String, color: Color, font_size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.1))
	l.add_theme_constant_override("outline_size", 6)
	var s := _box(color, 8)
	s.set_content_margin_all(6)
	s.content_margin_left = 10
	s.content_margin_right = 10
	l.add_theme_stylebox_override("normal", s)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

## 1.5 → "1.5", 1.35 → "1.35", 2.0 → "2"
func num(v: float) -> String:
	return ("%.2f" % v).trim_suffix("0").trim_suffix("0").trim_suffix(".")

func play_attack(by_hero: bool, dmg: int, critical: bool) -> void:
	var attacker := hero_view if by_hero else enemy_view
	var target := enemy_view if by_hero else hero_view
	attacker.lunge(1.0 if by_hero else -1.0)
	await get_tree().create_timer(0.2).timeout
	_sound("dieThrow1" if critical else "chipsCollide1")
	target.flash()
	burst(target.home + Vector2(0, -90), Color(1, 0.85, 0.4) if critical else Color(1, 1, 1), 26 if critical else 12)
	if critical:
		# Cámara lenta, destello y temblor fuerte
		Engine.time_scale = 0.25
		flash(Color(1, 0.95, 0.7, 0.75), 0.35)
		shake(18.0, 0.5)
		await get_tree().create_timer(0.35, true, false, true).timeout
		Engine.time_scale = 1.0
	else:
		shake(clampf(dmg / 3.0, 3.0, 10.0), 0.25)
		if not by_hero:
			flash(Color(1, 0.1, 0.1, 0.25), 0.2)
	var l := _label(Rect2(target.home + Vector2(-100, -230), Vector2(200, 60)), 52 if critical else 36, fx)
	l.text = "-%d" % dmg
	l.modulate = Color(1, 0.8, 0.2) if critical else Color.WHITE
	var t := create_tween()
	t.tween_property(l, "position:y", l.position.y - 40, 0.8)
	t.parallel().tween_property(l, "modulate:a", 0.0, 0.8).set_ease(Tween.EASE_IN)
	t.tween_callback(l.queue_free)
	await get_tree().create_timer(0.5).timeout

## El ataque no llega: el atacante embiste y el otro salta a un lado.
func play_dodge(by_hero: bool) -> void:
	var attacker := hero_view if by_hero else enemy_view
	var target := enemy_view if by_hero else hero_view
	attacker.lunge(1.0 if by_hero else -1.0)
	await get_tree().create_timer(0.1).timeout
	_sound("cardSlide1")
	await target.hop(1.0 if by_hero else -1.0)

func die(is_hero: bool) -> void:
	var view := hero_view if is_hero else enemy_view
	shake(12.0, 0.5)
	flash(Color(1, 1, 1, 0.5), 0.3)
	burst(view.home + Vector2(0, -80), Color(0.75, 0.5, 1.0) if not is_hero else Color(0.9, 0.2, 0.2), 60, 1.2)
	await view.die()

# --- Efectos de pantalla ---

## Sacude toda la pantalla.
func shake(strength: float, time: float) -> void:
	var t := create_tween()
	var steps := int(time / 0.04)
	for i in steps:
		var fade := 1.0 - float(i) / steps
		t.tween_property(self, "offset", Vector2(randf_range(-1, 1), randf_range(-1, 1)) * strength * fade, 0.04)
	t.tween_property(self, "offset", Vector2.ZERO, 0.04)

## Destello de color en toda la pantalla.
func flash(color: Color, time: float) -> void:
	var r := ColorRect.new()
	r.color = color
	r.size = Vector2(1280, 720)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.add_child(r)
	var t := r.create_tween()
	t.tween_property(r, "modulate:a", 0.0, time)
	t.tween_callback(r.queue_free)

## Explosión de chispas en un punto.
func burst(at: Vector2, color: Color, amount := 20, life := 0.7) -> void:
	var p := CPUParticles2D.new()
	p.position = at
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = amount
	p.lifetime = life
	p.spread = 180.0
	p.initial_velocity_min = 120.0
	p.initial_velocity_max = 360.0
	p.gravity = Vector2(0, 500)
	p.scale_amount_min = 4.0
	p.scale_amount_max = 9.0
	var ramp := Gradient.new()
	ramp.set_color(0, color)
	ramp.set_color(1, Color(color, 0.0))
	p.color_ramp = ramp
	add_child(p)
	p.emitting = true
	get_tree().create_timer(life + 0.3).timeout.connect(p.queue_free)

## Te curas (Colmillo vampiro): número verde sobre el héroe.
func play_heal(amount: int) -> void:
	var l := _label(Rect2(hero_view.home + Vector2(-100, -260), Vector2(200, 50)), 34, fx)
	l.text = "+%d" % amount
	l.modulate = Color(0.4, 1, 0.5)
	burst(hero_view.home + Vector2(0, -90), Color(0.4, 1, 0.5), 14)
	var glow := hero_view.create_tween()
	glow.tween_property(hero_view, "modulate", Color(0.6, 1.6, 0.7), 0.12)
	glow.tween_property(hero_view, "modulate", Color.WHITE, 0.3)
	var t := l.create_tween()
	t.tween_property(l, "position:y", l.position.y - 40, 0.8)
	t.parallel().tween_property(l, "modulate:a", 0.0, 0.8).set_ease(Tween.EASE_IN)
	t.tween_callback(l.queue_free)
	await get_tree().create_timer(0.6).timeout

## Carta de rayo: un relámpago cae sobre el monstruo.
func play_bolt(dmg: int) -> void:
	var top := enemy_view.home + Vector2(randf_range(-30, 30), -520)
	var bottom := enemy_view.home + Vector2(0, -60)
	var bolt := Line2D.new()
	bolt.width = 9.0
	bolt.default_color = Enchants.color("bolt")
	var pts := PackedVector2Array([top])
	for k in range(1, 7):
		pts.append(top.lerp(bottom, k / 7.0) + Vector2(randf_range(-28, 28), 0))
	pts.append(bottom)
	bolt.points = pts
	add_child(bolt)
	var core := Line2D.new()
	core.width = 3.0
	core.default_color = Color.WHITE
	core.points = pts
	bolt.add_child(core)
	flash(Color(1, 1, 0.75, 0.6), 0.25)
	shake(10.0, 0.3)
	_sound("dieThrow1", 1.4)
	enemy_view.flash()
	burst(bottom, Enchants.color("bolt"), 24)
	var l := _label(Rect2(enemy_view.home + Vector2(-100, -230), Vector2(200, 60)), 40, fx)
	l.text = "-%d" % dmg
	l.modulate = Enchants.color("bolt")
	var t := bolt.create_tween()
	t.tween_property(bolt, "modulate:a", 0.0, 0.35)
	t.tween_callback(bolt.queue_free)
	var lt := l.create_tween()
	lt.tween_property(l, "position:y", l.position.y - 40, 0.8)
	lt.parallel().tween_property(l, "modulate:a", 0.0, 0.8).set_ease(Tween.EASE_IN)
	lt.tween_callback(l.queue_free)
	await get_tree().create_timer(0.8).timeout

## El monstruo se levanta (Esqueleto).
func play_revive() -> void:
	enemy_view.play("stand")
	enemy_view.modulate = Color(1, 1, 1, 0)
	var t := enemy_view.create_tween()
	t.tween_property(enemy_view, "modulate", Color(0.6, 1.5, 1.8), 0.5)
	t.tween_property(enemy_view, "modulate", Color.WHITE, 0.3)
	burst(enemy_view.home + Vector2(0, -60), GLOW_BLUE, 40, 1.0)
	shake(8.0, 0.4)
	_sound("dieThrow1", 0.7)
	await play_banner("¡REVIVE!", GLOW_BLUE, 0.8)

const GLOW_BLUE := Color(0.45, 0.9, 1.0)

## Reliquia ganada: aparece grande en el centro y vuela a tu fila de reliquias.
func play_relic(id: String) -> void:
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.size = Vector2(96, 96)
	holder.position = CENTER - holder.size / 2 - Vector2(0, 40)
	fx.add_child(holder)
	var glow := ColorRect.new()
	glow.color = Color(Relics.color(id), 0.35)
	glow.size = Vector2(96, 96)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(glow)
	var icon := _relic_icon(id, 96)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(icon)
	_pop(holder, 1.0, 0.35)
	flash(Color(1, 0.9, 0.5, 0.4), 0.4)
	burst(CENTER - Vector2(0, 40), GOLD, 40, 1.0)
	_sound("dieThrow1")
	var title := _label(Rect2(0, CENTER.y + 20, 1280, 44), 34, fx)
	title.text = "¡Reliquia: %s!" % Relics.LIST[id].name
	title.modulate = GOLD
	var info := _label(Rect2(0, CENTER.y + 62, 1280, 30), 22, fx)
	info.text = Relics.LIST[id].info
	await get_tree().create_timer(1.8).timeout
	var t := holder.create_tween()
	t.tween_property(holder, "position", relic_row.global_position, 0.4).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(holder, "scale", Vector2.ONE * 0.3, 0.4)
	t.parallel().tween_property(title, "modulate:a", 0.0, 0.3)
	t.parallel().tween_property(info, "modulate:a", 0.0, 0.3)
	await t.finished
	holder.queue_free()
	title.queue_free()
	info.queue_free()
	_fill_relics()

## La runa entra en la carta: destello del color del encanto.
func play_enchant(index: int, type: String) -> void:
	var views: Array = hands[true].get_children()
	if index >= views.size():
		return
	var view: Control = views[index]
	var color := Enchants.color(type)
	var t := view.create_tween()
	t.tween_property(view, "scale", Vector2.ONE * 1.3, 0.15).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(view, "modulate", color * 1.8, 0.15)
	t.tween_property(view, "scale", Vector2.ONE, 0.2)
	t.parallel().tween_property(view, "modulate", Color.WHITE, 0.3)
	burst(view.global_position + CardView.SIZE / 2, color, 30)
	_sound("chipsCollide1", 1.6)
	await t.finished

## Elige una carta de tu mano para encantarla. Devuelve su posición en la mano.
func choose_card(hand: Hand, enchant: Dictionary) -> int:
	overlay = ColorRect.new()
	overlay.color = Color(0.05, 0.04, 0.08, 0.8)
	overlay.size = Vector2(1280, 720)
	add_child(overlay)
	_label(Rect2(0, 170, 1280, 60), 44, overlay).text = "Runa de %s" % enchant.name.to_lower()
	var info := _label(Rect2(0, 232, 1280, 40), 22, overlay)
	info.text = "Elige qué carta encantar. %s (para toda la partida)." % enchant.info
	info.modulate = Color(enchant.color)
	var row := HBoxContainer.new()
	row.position = Vector2(0, 300)
	row.size = Vector2(1280, 150)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	overlay.add_child(row)
	for i in hand.cards.size():
		var card: Dictionary = hand.cards[i]
		var b := Button.new()
		b.custom_minimum_size = CardView.SIZE + Vector2(16, 16)
		b.flat = true
		var view := CardView.create(card)
		view.position = Vector2(8, 8)
		b.add_child(view)
		b.disabled = card.has("enchant") or card.rank == "JOKER"
		if b.disabled:
			b.modulate = Color(1, 1, 1, 0.4)
		b.mouse_entered.connect(func(): b.scale = Vector2.ONE * 1.08)
		b.mouse_exited.connect(func(): b.scale = Vector2.ONE)
		b.pressed.connect(func(): overlay_chosen.emit(str(i)))
		row.add_child(b)
	var chosen: String = await overlay_chosen
	overlay.queue_free()
	return int(chosen)

func choose_reward(gold: int) -> String:
	var text := "Recuperas 50 de vida y toda la magia"
	if gold > 0:
		text += ", y ganas %d monedas" % gold
	return await _show_overlay("¡Combate ganado!", text + ". Elige una mejora:", Spells.REWARDS)

## El Comodín: elige cuánto vale.
func choose_joker() -> int:
	var options := {}
	for v in range(1, 12):
		options[str(v)] = str(v)
	return int(await _show_overlay("Comodín", "¿Cuánto quieres que valga?", options, 70))

func show_end(title: String, text: String, button: String) -> void:
	play_music("victory", false) if title != "Derrota" and title != "GAME OVER" else music.stop()
	await _show_overlay(title, text, {"ok": button})

func _show_overlay(title: String, text: String, options: Dictionary, width := 260) -> String:
	overlay = ColorRect.new()
	overlay.color = Color(0.05, 0.04, 0.08, 0.8)
	overlay.size = Vector2(1280, 720)
	add_child(overlay)
	_label(Rect2(0, 200, 1280, 70), 52, overlay).text = title
	_label(Rect2(0, 285, 1280, 40), 22, overlay).text = text
	var row := HBoxContainer.new()
	row.position = Vector2(0, 370)
	row.size = Vector2(1280, 60)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20 if width > 100 else 8)
	overlay.add_child(row)
	for id in options:
		var b := _button(options[id], id, width, Color(0.2, 0.3, 0.55))
		b.pressed.connect(func(): overlay_chosen.emit(id))
		row.add_child(b)
	var chosen: String = await overlay_chosen
	overlay.queue_free()
	return chosen
