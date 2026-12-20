extends CanvasLayer
## Todo lo que se ve y se oye. Avisa con señales qué botón tocó el jugador.

signal action_chosen(action: String)
signal overlay_chosen(id: String)

const HERO_FEET := Vector2(300, 415)
const ENEMY_FEET := Vector2(980, 415)
const HAND_Y := 440.0

var background: TextureRect
var hero_view: FighterView
var enemy_view: FighterView
var hero_info: Dictionary
var enemy_info: Dictionary
var message: Label
var preview: Label
var peek_box: VBoxContainer
var buttons := {}
var hands := {}
var totals := {}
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
	hero_info = _make_info(Vector2(24, 20), true)
	enemy_info = _make_info(Vector2(916, 20), false)
	message = _label(Rect2(340, 100, 600, 40), 24)
	for is_hero in [true, false]:
		hands[is_hero] = Control.new()
		add_child(hands[is_hero])
		var x := HERO_FEET.x if is_hero else ENEMY_FEET.x
		totals[is_hero] = _label(Rect2(x - 150, HAND_Y + 118, 300, 34), 24)
	preview = _label(Rect2(490, 470, 300, 80), 20)
	_make_buttons()
	_make_peek()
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

func _make_info(pos: Vector2, with_mp: bool) -> Dictionary:
	var info := {"name": _label(Rect2(pos, Vector2(340, 30)), 22)}
	info.hp = _bar(pos + Vector2(0, 34), 24, Color(0.8, 0.2, 0.22))
	info.hp_text = _label(Rect2(pos + Vector2(0, 33), Vector2(340, 24)), 16)
	if with_mp:
		info.mp = _bar(pos + Vector2(0, 64), 20, Color(0.2, 0.45, 0.85))
		info.mp_text = _label(Rect2(pos + Vector2(0, 62), Vector2(340, 22)), 15)
	return info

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
	var defs := [["hit", "Pedir", Color(0.16, 0.48, 0.3)], ["stand", "Plantarse", Color(0.65, 0.25, 0.2)]]
	for id in Spells.LIST:
		defs.append([id, "%s\n%d MP" % [Spells.LIST[id].name, Spells.LIST[id].cost], Color(0.2, 0.3, 0.55)])
	defs.append(["potion", "Poción", Color(0.5, 0.36, 0.14)])
	for d in defs:
		var b := _button(d[1], d[0], 160, d[2])
		b.disabled = true
		b.pressed.connect(func(): action_chosen.emit(d[0]))
		if Spells.LIST.has(d[0]):
			b.tooltip_text = Spells.LIST[d[0]].info
		row.add_child(b)
		buttons[d[0]] = b

func _make_peek() -> void:
	peek_box = VBoxContainer.new()
	peek_box.position = Vector2(598, 290)
	add_child(peek_box)
	peek_box.hide()

func _make_audio() -> void:
	music = AudioStreamPlayer.new()
	music.volume_db = -12
	add_child(music)
	for id in ["cardPlace1", "cardSlide1", "chipsCollide1", "dieThrow1"]:
		var p := AudioStreamPlayer.new()
		p.stream = load("res://assets/audio/%s.ogg" % id)
		add_child(p)
		sfx[id] = p

func play_music(id: String, loop := true) -> void:
	var stream: AudioStreamMP3 = load("res://assets/audio/%s.mp3" % id)
	if music.stream == stream and music.playing:
		return
	stream.loop = loop
	music.stream = stream
	music.play()

# --- Lo que usa battle.gd ---

func setup_fight(hero: Combatant, enemy: Combatant, data: Dictionary) -> void:
	background.texture = load("res://assets/backgrounds/%s.png" % data.background)
	hero_view.setup(hero.look, HERO_FEET)
	enemy_view.setup(data, ENEMY_FEET)
	play_music(data.music)
	clear_hands()
	refresh(hero, enemy, null, {}, 0)
	lock()

func say(text: String) -> void:
	message.text = text

## bust_chance: probabilidad de pasarse si pide (solo quien cuenta cartas; -1 = no mostrar).
func refresh(hero: Combatant, enemy: Combatant, hand: Hand, used: Dictionary, potions: int, bust_chance := -1.0) -> void:
	_fill_info(hero_info, hero)
	_fill_info(enemy_info, enemy)
	for id in Spells.LIST:
		var cost := Spells.cost(id, hero)
		buttons[id].text = "%s\n%d MP" % [Spells.LIST[id].name, cost]
		buttons[id].disabled = hero.mp < cost or used.has(id) or (id == "vision" and (peek_box.visible or hero.sees_next))
	buttons.hit.disabled = false
	buttons.stand.disabled = false
	buttons.potion.text = "Poción\nquedan %d" % potions
	buttons.potion.disabled = potions <= 0 or hero.hp == hero.max_hp
	preview.text = ""
	if hand:
		preview.text = "Si te plantas:\n%d de daño (x%.2f)" % [Damage.amount_for(hero, hand), Damage.multiplier_for(hero, hand)]
		if bust_chance >= 0.0:
			preview.text += "\nSi pides: %d%% de pasarte" % roundi(bust_chance * 100)

func _fill_info(info: Dictionary, who: Combatant) -> void:
	info.name.text = "%s   ATQ %d" % [who.name, who.attack]
	info.hp.max_value = who.max_hp
	info.hp.value = who.hp
	info.hp_text.text = "%d / %d" % [who.hp, who.max_hp]
	if info.has("mp"):
		info.mp.max_value = who.max_mp
		info.mp.value = who.mp
		info.mp_text.text = "%d / %d MP" % [who.mp, who.max_mp]

func lock() -> void:
	for b in buttons.values():
		b.disabled = true

func clear_hands() -> void:
	for is_hero in hands:
		for c in hands[is_hero].get_children():
			c.queue_free()
		totals[is_hero].text = ""

func show_hand(is_hero: bool, hand: Hand) -> void:
	var box: Control = hands[is_hero]
	for c in box.get_children():
		c.queue_free()
	var n := hand.cards.size()
	var step := minf(CardView.SIZE.x + 6, 300.0 / n)
	var center := HERO_FEET.x if is_hero else ENEMY_FEET.x
	var start := center - (step * (n - 1) + CardView.SIZE.x) / 2
	for i in n:
		var view := CardView.create(hand.cards[i])
		view.position = Vector2(start + step * i, HAND_Y)
		box.add_child(view)
	totals[is_hero].text = "%d / %d" % [hand.total(), hand.limit]
	totals[is_hero].modulate = Color(1, 0.45, 0.4) if hand.is_bust() else Color.WHITE
	sfx.cardPlace1.play()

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
	sfx.cardSlide1.play()

func hide_peek() -> void:
	for c in peek_box.get_children():
		peek_box.remove_child(c)
		c.queue_free()
	peek_box.hide()

func play_attack(by_hero: bool, dmg: int, critical: bool) -> void:
	var attacker := hero_view if by_hero else enemy_view
	var target := enemy_view if by_hero else hero_view
	attacker.lunge(1.0 if by_hero else -1.0)
	await get_tree().create_timer(0.2).timeout
	(sfx.dieThrow1 if critical else sfx.chipsCollide1).play()
	target.flash()
	var l := _label(Rect2(target.home + Vector2(-100, -230), Vector2(200, 60)), 52 if critical else 36)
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
	sfx.cardSlide1.play()
	await target.hop(1.0 if by_hero else -1.0)

func die(is_hero: bool) -> void:
	await (hero_view if is_hero else enemy_view).die()

func choose_reward() -> String:
	return await _show_overlay("¡Combate ganado!", "Recuperas 50 de vida y toda la magia. Elige una mejora:", Spells.REWARDS)

func show_end(title: String, text: String, button: String) -> void:
	play_music("victory", false) if title != "Derrota" else music.stop()
	await _show_overlay(title, text, {"ok": button})

func _show_overlay(title: String, text: String, options: Dictionary) -> String:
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
	row.add_theme_constant_override("separation", 20)
	overlay.add_child(row)
	for id in options:
		var b := _button(options[id], id, 260, Color(0.2, 0.3, 0.55))
		b.pressed.connect(func(): overlay_chosen.emit(id))
		row.add_child(b)
	var chosen: String = await overlay_chosen
	overlay.queue_free()
	return chosen
