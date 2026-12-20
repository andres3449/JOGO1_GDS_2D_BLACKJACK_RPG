class_name Casino
extends ColorRect
## Casino de la Aldea: blackjack contra la banca, apostando monedas.
## La banca pide hasta 17. Si ganas te pagan lo apostado (recibes el doble);
## con blackjack natural, 1.5 veces más (recibes x2.5). Empate: recuperas tu apuesta.
## Las ganadas cuentan para la misión del Apostador (GameState.stats.casino_wins).

signal closed

const BETS := [10, 25, 50]
const DEALER_STANDS := 17
const BLACKJACK_PAY := 1.5
const FELT := Color(0.09, 0.36, 0.2)
const GOLD := Color(1, 0.82, 0.3)

var deck := Deck.new()
var player: Hand
var dealer: Hand
var bet := 0
var busy := false
var table: Control
var money_label: Label
var message: Label
var boxes := {}      ## "player"/"dealer" -> Control con las cartas
var totals := {}
var bet_row: HBoxContainer
var play_row: HBoxContainer
var sfx := {}

func _ready() -> void:
	color = Color(0.03, 0.02, 0.06, 0.8)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	table = Panel.new()
	var felt := StyleBoxFlat.new()
	felt.bg_color = FELT
	felt.border_color = Color(0.75, 0.55, 0.2)
	felt.set_border_width_all(6)
	felt.set_corner_radius_all(40)
	table.add_theme_stylebox_override("panel", felt)
	table.position = Vector2(170, 40)
	table.size = Vector2(940, 640)
	add_child(table)
	_label("Casino de la Aldea", Rect2(0, 18, 940, 50), 38).modulate = GOLD
	_label("La banca pide hasta 17   ·   Ganas: recibes x2   ·   Blackjack: x2.5   ·   Empate: recuperas tu apuesta",
		Rect2(0, 68, 940, 24), 16).modulate = Color(0.85, 0.95, 0.85)
	money_label = _label("", Rect2(0, 96, 940, 30), 22)
	_label("Banca", Rect2(0, 132, 940, 26), 20)
	_label("Tú", Rect2(0, 340, 940, 26), 20)
	for who in ["dealer", "player"]:
		var box := Control.new()
		box.position = Vector2(0, 162 if who == "dealer" else 370)
		table.add_child(box)
		boxes[who] = box
		totals[who] = _label("", Rect2(0, (162 if who == "dealer" else 370) + 120, 940, 30), 22)
	message = _label("Elige cuánto apostar", Rect2(0, 520, 940, 36), 26)
	bet_row = _row()
	for amount in BETS:
		bet_row.add_child(_button("Apostar %d" % amount, func(): _start(amount), Color(0.55, 0.38, 0.1)))
	bet_row.add_child(_button("Salir", _leave, Color(0.35, 0.2, 0.25)))
	play_row = _row()
	play_row.add_child(_button("Pedir", _hit, Color(0.16, 0.48, 0.3)))
	play_row.add_child(_button("Plantarse", _stand, Color(0.65, 0.25, 0.2)))
	for id in ["cardPlace1", "chipsCollide1", "dieThrow1"]:
		var p := AudioStreamPlayer.new()
		p.stream = load("res://assets/audio/%s.ogg" % id)
		p.bus = "SFX"
		add_child(p)
		sfx[id] = p
	_show_bets()

func _label(text: String, rect: Rect2, font_size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.position = rect.position
	l.size = rect.size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.08))
	l.add_theme_constant_override("outline_size", 6)
	table.add_child(l)
	return l

func _row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.position = Vector2(0, 568)
	row.size = Vector2(940, 54)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	table.add_child(row)
	return row

func _button(text: String, action: Callable, tint: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(160, 50)
	b.add_theme_font_size_override("font_size", 19)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var s := StyleBoxFlat.new()
		s.bg_color = {"normal": tint, "hover": tint.lightened(0.15), "pressed": tint.darkened(0.2), "disabled": Color(0.2, 0.2, 0.22)}[state]
		s.set_corner_radius_all(6)
		b.add_theme_stylebox_override(state, s)
	b.pressed.connect(action)
	return b

func _sound(id: String, pitch := 1.0) -> void:
	sfx[id].pitch_scale = pitch
	sfx[id].play()

func _show_bets() -> void:
	busy = false
	money_label.text = "Tus monedas: %d" % GameState.money
	bet_row.show()
	play_row.hide()
	for i in BETS.size():
		bet_row.get_child(i).disabled = GameState.money < BETS[i]
	bet_row.get_child(BETS.size()).grab_focus()

func _start(amount: int) -> void:
	if busy or GameState.money < amount:
		return
	busy = true
	bet = amount
	GameState.money -= amount
	money_label.text = "Tus monedas: %d   ·   Apuesta: %d" % [GameState.money, bet]
	bet_row.hide()
	message.text = "Repartiendo..."
	message.modulate = Color.WHITE
	if deck.cards.size() < 15:
		deck.refill()
		for c in deck.cards:  # En el casino las cartas no están encantadas
			c.erase("enchant")
	player = Hand.new()
	dealer = Hand.new()
	for i in 2:
		player.add(_deal_card())
		_show("player")
		await _wait(0.35)
		dealer.add(_deal_card())
		_show("dealer", i == 1)
		await _wait(0.35)
	if Damage.is_natural(player) or Damage.is_natural(dealer):
		await _finish()
		return
	message.text = "¿Pides o te plantas?"
	play_row.show()
	play_row.get_child(0).grab_focus()
	busy = false

func _deal_card() -> Dictionary:
	var card := deck.draw()
	card.erase("enchant")
	return card

func _hit() -> void:
	if busy:
		return
	busy = true
	player.add(_deal_card())
	_show("player")
	await _wait(0.3)
	if player.is_bust() or player.total() == 21:
		await _finish()
		return
	busy = false

func _stand() -> void:
	if busy:
		return
	busy = true
	await _finish()

## La banca da vuelta su carta, pide hasta 17 y se paga la apuesta.
func _finish() -> void:
	play_row.hide()
	_show("dealer")
	await _wait(0.5)
	if not player.is_bust() and not Damage.is_natural(player):
		while dealer.total() < DEALER_STANDS:
			dealer.add(_deal_card())
			_show("dealer")
			await _wait(0.6)
	var payout := 0
	var text := ""
	var p := player.total()
	var d := dealer.total()
	if player.is_bust():
		text = "Te pasaste. Pierdes %d" % bet
	elif Damage.is_natural(player) and not Damage.is_natural(dealer):
		payout = bet + roundi(bet * BLACKJACK_PAY)
		text = "¡BLACKJACK! Ganas %d" % (payout - bet)
	elif Damage.is_natural(dealer) and not Damage.is_natural(player):
		text = "La banca tiene blackjack. Pierdes %d" % bet
	elif dealer.is_bust() or p > d:
		payout = bet * 2
		text = "¡Ganas %d!" % bet
	elif p == d:
		payout = bet
		text = "Empate: recuperas tu apuesta"
	else:
		text = "Gana la banca. Pierdes %d" % bet
	GameState.money += payout
	if payout > bet:
		GameState.stats.casino_wins = GameState.stats.get("casino_wins", 0) + 1
		message.modulate = GOLD
		_sound("chipsCollide1", 1.4)
		_coins()
	elif payout == bet:
		message.modulate = Color.WHITE
	else:
		message.modulate = Color(1, 0.5, 0.45)
		_sound("dieThrow1", 0.8)
	message.text = text
	_show_bets()

## Lluvia de monedas al ganar.
func _coins() -> void:
	var p := CPUParticles2D.new()
	p.position = Vector2(470, 520)
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = 40
	p.lifetime = 1.0
	p.direction = Vector2(0, -1)
	p.spread = 60.0
	p.initial_velocity_min = 250.0
	p.initial_velocity_max = 480.0
	p.gravity = Vector2(0, 700)
	p.scale_amount_min = 5.0
	p.scale_amount_max = 8.0
	p.color = GOLD
	table.add_child(p)
	p.emitting = true
	get_tree().create_timer(1.5).timeout.connect(p.queue_free)

## Dibuja una mano. `hide_second`: la segunda carta de la banca va boca abajo.
func _show(who: String, hide_second := false) -> void:
	var box: Control = boxes[who]
	var hand: Hand = player if who == "player" else dealer
	for c in box.get_children():
		c.queue_free()
	var n := hand.cards.size()
	var step := minf(CardView.SIZE.x + 8, 520.0 / n)
	var start := 470 - (step * (n - 1) + CardView.SIZE.x) / 2
	for i in n:
		var view := CardView.create(hand.cards[i], hide_second and i == 1)
		view.position = Vector2(start + step * i, 0)
		box.add_child(view)
	_sound("cardPlace1")
	var l: Label = totals[who]
	if hide_second:
		var seen := Hand.new()
		seen.add(hand.cards[0])
		l.text = "%d + ?" % seen.total()
	else:
		l.text = str(hand.total())
	l.modulate = Color(1, 0.45, 0.4) if hand.is_bust() else Color.WHITE

func _leave() -> void:
	if busy:
		return
	closed.emit()
	queue_free()

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
