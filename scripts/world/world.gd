extends Node2D
## Escena del mapa: coloca terreno, héroe, personajes, enemigos, tiendas y cofres,
## e inicia combates. También abre la tienda, el casino y las misiones.

const ZOOM := 3.0
const HIDDEN_RANGE := 2  ## A cuántos pasos se ve un cofre escondido

var player: Player
var music: AudioStreamPlayer
var status: Label
var quest_label: Label
var dialog: PanelContainer
var dialog_text: Label
var fade: ColorRect
var ui: CanvasLayer
var camera: Camera2D
var actors: Node2D
var shop: Control   ## Ventana de la tienda abierta (o null)
var chest_sprites := {}  ## Posición en WorldMap.CHESTS -> Sprite2D
var hidden_chests := []  ## Los que no se ven hasta acercarse
var sfx: AudioStreamPlayer

func _ready() -> void:
	add_child(Terrain.new())
	actors = Node2D.new()
	actors.y_sort_enabled = true
	add_child(actors)
	player = Player.new()
	player.z_index = 1  # Que el Dragón no lo tape
	actors.add_child(player)
	player.place(GameState.player_cell)
	player.bumped.connect(_on_bumped)
	for f in WorldMap.FOES:
		if not GameState.defeated.has(f.foe):
			var s := _sprite(f.sprite, f.region, f.scale, f.cell)
			s.flip_h = f.get("flip", false)
			actors.add_child(s)
			player.occupied[f.cell] = f
	for n in WorldMap.NPCS:
		var s := _sprite(n.sprite, Rect2(32, 0, 16, 16), 1.0, n.cell)
		if n.has("tint"):
			s.modulate = Color(n.tint)
		actors.add_child(s)
		player.occupied[n.cell] = n
		if n.has("quest") and GameState.quests.get(n.quest, "") == "":
			_mark(s, "!")
		elif n.has("quest") and GameState.quests.get(n.quest) == "active" and GameState.quest_done(n.quest):
			_mark(s, "?")
	for i in WorldMap.SHOPS.size():  # Gunnar el mercader, tras despejar su tramo
		var s: Dictionary = WorldMap.SHOPS[i]
		if GameState.stage_done(s.after):
			actors.add_child(_sprite(WorldMap.MERCHANT, Rect2(32, 0, 16, 16), 1.0, s.cell))
			player.occupied[s.cell] = {"shop": i}
	for i in WorldMap.CHESTS.size():
		var c: Dictionary = WorldMap.CHESTS[i]
		var open: bool = GameState.opened.has(i)
		var s := _sprite(WorldMap.CHEST_SPRITE, Rect2(16 if open else 0, 0, 16, 16), 1.0, c.cell)
		actors.add_child(s)
		chest_sprites[i] = s
		player.occupied[c.cell] = {"text": "El cofre está vacío."} if open else {"chest": i}
		if c.get("hidden", false) and not open:
			s.modulate.a = 0.0
			hidden_chests.append({"sprite": s, "cell": c.cell, "seen": false})
	camera = Camera2D.new()
	camera.zoom = Vector2.ONE * ZOOM
	player.add_child(camera)
	_make_ui()
	music = AudioStreamPlayer.new()
	var stream: AudioStreamOggVorbis = load("res://assets/audio/overworld.ogg")
	stream.loop = true
	music.stream = stream
	music.volume_db = -10
	music.bus = "Music"
	add_child(music)
	music.play(GameState.music_position)
	sfx = AudioStreamPlayer.new()
	sfx.bus = "SFX"
	add_child(sfx)

## Signo sobre un aldeano: "!" tiene misión, "?" ya la cumpliste.
func _mark(s: Sprite2D, text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 16)
	l.add_theme_color_override("font_color", Color(1, 0.85, 0.2))
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 4)
	l.scale = Vector2.ONE * 0.6
	l.position = Vector2(-3, -26)
	s.add_child(l)
	var t := l.create_tween().set_loops()
	t.tween_property(l, "position:y", -29.0, 0.4)
	t.tween_property(l, "position:y", -26.0, 0.4)

## Los cofres escondidos aparecen cuando te acercas.
func _process(_delta: float) -> void:
	for h in hidden_chests:
		var d: Vector2i = h.cell - player.cell
		var near := maxi(absi(d.x), absi(d.y)) <= HIDDEN_RANGE
		if near and not h.seen:
			h.seen = true
			var t: Tween = h.sprite.create_tween()
			t.tween_property(h.sprite, "modulate:a", 1.0, 0.4)
			_sparkle(h.sprite.position, Color(1, 0.9, 0.4), 10)
		elif not near and h.seen:
			h.seen = false
			var t: Tween = h.sprite.create_tween()
			t.tween_property(h.sprite, "modulate:a", 0.0, 0.4)

func _sparkle(at: Vector2, color: Color, amount: int) -> void:
	var p := CPUParticles2D.new()
	p.position = at + Vector2(0, -6)
	p.z_index = 5
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = amount
	p.lifetime = 0.8
	p.direction = Vector2(0, -1)
	p.spread = 70.0
	p.initial_velocity_min = 20.0
	p.initial_velocity_max = 55.0
	p.gravity = Vector2(0, 60)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	p.color = color
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.2).timeout.connect(p.queue_free)

## Pequeño temblor de la cámara.
func _shake(strength: float) -> void:
	var t := create_tween()
	for i in 6:
		t.tween_property(camera, "offset", Vector2(randf_range(-1, 1), randf_range(-1, 1)) * strength * (1.0 - i / 6.0), 0.04)
	t.tween_property(camera, "offset", Vector2.ZERO, 0.04)

func _play(id: String, pitch := 1.0) -> void:
	sfx.stream = load("res://assets/audio/%s.ogg" % id)
	sfx.pitch_scale = pitch
	sfx.play()

func _sprite(path: String, region: Rect2, size: float, cell: Vector2i) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(path)
	s.region_enabled = true
	s.region_rect = region
	s.scale = Vector2.ONE * size
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Los pies quedan en la base de su casilla.
	s.offset = Vector2(0, (8 / size) - region.size.y / 2)
	s.position = Player.center(cell)
	return s

func _make_ui() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	status = _outlined_label(Vector2(20, 14), 20)
	quest_label = _outlined_label(Vector2(900, 14), 18)
	quest_label.size = Vector2(360, 200)
	quest_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_refresh()
	# Ventana azul con borde blanco, como los RPG clásicos.
	dialog = PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.07, 0.1, 0.38, 0.95)
	box.border_color = Color(0.92, 0.93, 0.98)
	box.set_border_width_all(4)
	box.set_corner_radius_all(8)
	box.set_content_margin_all(20)
	dialog.add_theme_stylebox_override("panel", box)
	dialog.position = Vector2(140, 550)
	dialog.custom_minimum_size = Vector2(1000, 130)
	dialog_text = Label.new()
	dialog_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialog_text.add_theme_font_size_override("font_size", 24)
	dialog.add_child(dialog_text)
	dialog.hide()
	ui.add_child(dialog)
	fade = ColorRect.new()
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.color = Color(0, 0, 0, 1)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(fade)
	create_tween().tween_property(fade, "color:a", 0.0, 0.4)

func _outlined_label(pos: Vector2, font_size: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.1))
	l.add_theme_constant_override("outline_size", 8)
	ui.add_child(l)
	return l

func _refresh() -> void:
	var h := GameState.hero
	var bag := []
	for id in GameState.items:
		bag.append("%s x%d" % [Items.LIST[id].name, GameState.items[id]])
	var relics := GameState.relics.map(func(id): return Relics.LIST[id].name)
	status.text = "%s   Vidas %d/%d   Vida %d/%d   Magia %d/%d   Monedas %d\nMochila: %s\nReliquias: %s\nMoverse: flechas o WASD   Salir: Esc" % [
		h.name, GameState.lives, GameState.MAX_LIVES, h.hp, h.max_hp, h.mp, h.max_mp, GameState.money, ", ".join(bag) if bag else "vacía",
		", ".join(relics) if relics else "ninguna"]
	var lines := []
	for id in GameState.quests:
		if GameState.quests[id] == "active":
			var ready := GameState.quest_done(id)
			lines.append("%s: %s%s" % [WorldMap.QUESTS[id].title, GameState.quest_progress(id), "  ¡Vuelve!" if ready else ""])
	quest_label.text = ("Misiones\n" + "\n".join(lines)) if lines else ""
	quest_label.position.x = 1260 - 360

func _say(text: String) -> void:
	dialog_text.text = text + "\n[Enter para cerrar]"
	dialog.show()

func _on_bumped(cell: Vector2i) -> void:
	var who: Dictionary = player.occupied[cell]
	player.active = false
	if who.has("foe"):
		if who.get("chest", false):
			await _mimic(cell)
		_start_battle(who.foe)
		return
	if who.has("shop"):
		_open_shop(who.shop)
		return
	if who.has("chest"):
		_open_chest(who.chest)
		return
	if who.get("casino", false):
		_open_casino()
		return
	if who.has("quest"):
		_talk_quest(who)
		return
	if who.get("heal", false):
		GameState.rest()
		_refresh()
	_say(who.text)

## El "cofre" muerde: tiembla, abre la boca y empieza el combate.
func _mimic(cell: Vector2i) -> void:
	var s: Sprite2D
	for c in actors.get_children():
		if c is Sprite2D and c.position == Player.center(cell):
			s = c
	_say("¡El cofre tiene dientes! ¡Es un Mímico!")
	_play("dieThrow1", 0.7)
	_shake(4.0)
	if s:
		s.texture = load("res://assets/sprites/Mimic.png")
		s.region_rect = Rect2(48 * 2, 48, 48, 48)
		s.scale = Vector2.ONE * WorldMap.WORLD_SCALE
		s.flip_h = true
		s.offset = Vector2(0, (8 / WorldMap.WORLD_SCALE) - 24)
	await get_tree().create_timer(1.2).timeout
	dialog.hide()

func _open_chest(index: int) -> void:
	var s: Sprite2D = chest_sprites[index]
	var loot := GameState.open_chest(index)
	s.region_rect = Rect2(16, 0, 16, 16)
	s.modulate.a = 1.0
	for h in hidden_chests:
		if h.sprite == s:
			hidden_chests.erase(h)
			break
	player.occupied[WorldMap.CHESTS[index].cell] = {"text": "El cofre está vacío."}
	_sparkle(s.position, Color(1, 0.85, 0.3), 24)
	_shake(2.0)
	_play("chipsCollide1", 1.3)
	var pop := s.create_tween()
	pop.tween_property(s, "scale", Vector2(1.3, 0.8), 0.06)
	pop.tween_property(s, "scale", Vector2.ONE, 0.12)
	var text := "¡Abriste un cofre! "
	if loot.has("gold"):
		text += "Encontraste %d monedas." % loot.gold
	if loot.has("item"):
		var item: Dictionary = Items.LIST[loot.item]
		text += "Encontraste: %s. %s." % [item.name, item.info]
	if loot.has("relic"):
		var relic: Dictionary = Relics.LIST[loot.relic]
		text += "¡Reliquia: %s! %s." % [relic.name, relic.info]
	_refresh()
	_say(text)

## Misiones: la primera vez la aceptas; al cumplirla vuelves por el premio.
func _talk_quest(npc: Dictionary) -> void:
	var id: String = npc.quest
	var quest: Dictionary = WorldMap.QUESTS[id]
	var state: String = GameState.quests.get(id, "")
	var text: String = npc.text
	if state == "":
		GameState.quests[id] = "active"
		text = "%s\n(Misión aceptada: %s)" % [quest.offer, quest.title]
		if GameState.quest_done(id):  # Ya estaba hecha (por ejemplo, venciste al monstruo antes)
			text = quest.offer
			state = "active"
	if state == "active" and GameState.quest_done(id):
		var reward := GameState.claim_quest(id)
		var parts := []
		if reward.get("gold", 0) > 0:
			parts.append("%d monedas" % reward.gold)
		if reward.has("item"):
			parts.append(Items.LIST[reward.item].name)
		if reward.has("relic") and reward.relic != "":
			parts.append("reliquia %s (%s)" % [Relics.LIST[reward.relic].name, Relics.LIST[reward.relic].info])
		text = "%s\nRecibes: %s." % [quest.thanks, ", ".join(parts)]
		_sparkle(Player.center(npc.cell), Color(1, 0.85, 0.3), 20)
		_play("chipsCollide1", 1.4)
	elif state == "active":
		text = "%s\n(Misión: %s, %s)" % [npc.text, quest.title, GameState.quest_progress(id)]
	for c in actors.get_children():  # Ya habló con él: quita el signo de su cabeza
		if c is Sprite2D and c.position == Player.center(npc.cell):
			for m in c.get_children():
				m.queue_free()
	_refresh()
	_say(text)

func _open_casino() -> void:
	var casino := Casino.new()
	ui.add_child(casino)
	casino.closed.connect(func():
		_refresh()
		player.active = true)

func _unhandled_input(event: InputEvent) -> void:
	if dialog.visible and (event.is_action_pressed("ui_accept") or (event is InputEventMouseButton and event.pressed)):
		dialog.hide()
		player.active = true

func _start_battle(foe: int) -> void:
	GameState.current_foe = foe
	GameState.player_cell = player.cell
	GameState.music_position = music.get_playback_position()
	_shake(3.0)
	var t := create_tween()
	for i in 2:  # Destellos de "¡encuentro!"
		t.tween_property(fade, "color", Color(1, 1, 1, 0.8), 0.08)
		t.tween_property(fade, "color", Color(1, 1, 1, 0), 0.08)
	t.tween_property(fade, "color", Color(0, 0, 0, 1), 0.35)
	t.parallel().tween_property(music, "volume_db", -40.0, 0.35)
	await t.finished
	get_tree().change_scene_to_file("res://scenes/battle.tscn")

# --- Tienda de Gunnar ---

func _open_shop(index: int) -> void:
	shop = ColorRect.new()
	shop.color = Color(0.03, 0.02, 0.06, 0.75)
	shop.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(shop)
	_fill_shop(index)

func _fill_shop(index: int) -> void:
	for c in shop.get_children():
		c.queue_free()
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", dialog.get_theme_stylebox("panel"))
	panel.position = Vector2(140, 100)
	panel.custom_minimum_size = Vector2(1000, 500)
	shop.add_child(panel)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 18)
	panel.add_child(col)
	col.add_child(_shop_label("Tienda de Gunnar", 34))
	col.add_child(_shop_label("\"¡Antes era héroe, ahora vendo cosas!\"   Tus monedas: %d" % GameState.money, 20))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 30)
	col.add_child(row)
	var offers: Array = GameState.shops[index]
	for slot in offers.size():
		var offer: Dictionary = offers[slot]
		var data: Dictionary = (Relics.LIST if offer.relic else Items.LIST)[offer.id]
		var owned: bool = offer.relic and GameState.has_relic(offer.id) and not offer.sold
		var item := VBoxContainer.new()
		item.alignment = BoxContainer.ALIGNMENT_CENTER
		item.add_theme_constant_override("separation", 8)
		item.custom_minimum_size = Vector2(200, 0)
		if offer.relic:
			var tag := _shop_label("Reliquia", 16)
			tag.modulate = Color(1, 0.82, 0.3)
			item.add_child(tag)
		var card := ItemCard.create(offer.id, 1, Vector2(100, 136), offer.relic)
		card.disabled = offer.sold or owned
		var holder := CenterContainer.new()
		holder.add_child(card)
		item.add_child(holder)
		var info := _shop_label(data.info, 16)
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.custom_minimum_size = Vector2(200, 44)
		item.add_child(info)
		var buy := Button.new()
		buy.add_theme_font_size_override("font_size", 20)
		if offer.sold:
			buy.text = "Vendido"
			buy.disabled = true
		elif owned:
			buy.text = "Ya la tienes"
			buy.disabled = true
		else:
			buy.text = "Comprar: %d" % data.price
			buy.disabled = GameState.money < data.price
		var on_buy := func():
			if GameState.buy(index, slot):
				_play("chipsCollide1", 1.2)
				_refresh()
				_fill_shop(index)
		buy.pressed.connect(on_buy)
		card.pressed.connect(on_buy)
		item.add_child(buy)
		row.add_child(item)
	var leave := Button.new()
	leave.text = "Salir de la tienda"
	leave.add_theme_font_size_override("font_size", 20)
	leave.pressed.connect(_close_shop)
	var center := CenterContainer.new()
	center.add_child(leave)
	col.add_child(center)
	leave.grab_focus()

func _shop_label(text: String, font_size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	return l

func _close_shop() -> void:
	shop.queue_free()
	shop = null
	player.active = true
