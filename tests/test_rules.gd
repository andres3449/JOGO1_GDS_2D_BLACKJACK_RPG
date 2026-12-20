extends SceneTree
## Pruebas de reglas + simulación de balance.
## godot --headless --path . -s tests/test_rules.gd

var failures := 0

func check(label: String, got, expected) -> void:
	if got != expected:
		failures += 1
		print("FALLA %s: %s, esperaba %s" % [label, got, expected])

func hand(ranks: Array, limit := 21) -> Hand:
	var h := Hand.new()
	h.limit = limit
	for r in ranks:
		h.add({"suit": "Hearts", "rank": r})
	return h

func _init() -> void:
	check("A+K", hand(["A", "K"]).total(), 21)
	check("A+A+9", hand(["A", "A", "9"]).total(), 21)
	check("A+K+5", hand(["A", "K", "5"]).total(), 16)
	check("se pasa", hand(["K", "Q", "2"]).is_bust(), true)
	check("límite 23", hand(["K", "Q", "2"], 23).is_bust(), false)
	check("x2", Damage.multiplier(hand(["A", "K"])), 2.0)
	check("x2 con 23", Damage.multiplier(hand(["K", "Q", "3"], 23)), 2.0)
	check("x0", Damage.multiplier(hand(["K", "Q", "2"])), 0.0)
	check("seguro", Damage.multiplier(hand(["K", "Q", "2"]), true), 1.0)
	check("17", Damage.multiplier(hand(["K", "7"])), 1.0)
	check("bajo", Damage.multiplier(hand(["5", "6"])), 0.25)
	var d := Deck.new()
	var seen := {}
	for i in 52:
		var p := d.peek()
		var c := d.draw()
		check("peek", p, c)
		seen[c.suit + c.rank] = true
	check("52 únicas", seen.size(), 52)
	for stand in [13, 15, 17]:
		_simulate(stand)
	print("PRUEBAS: %d fallas" % failures)
	quit(failures)

## Jugador sin hechizos, con pociones, que se planta en `stand`.
func _simulate(stand: int) -> void:
	var reached := [0, 0, 0, 0]
	var turns := 0
	for g in 2000:
		var hero := Combatant.new("h", 100, 14)
		var potions := 2
		var deck := Deck.new()
		for i in Enemies.LIST.size():
			var e: Dictionary = Enemies.LIST[i]
			var foe := Combatant.new(e.name, e.hp, e.attack)
			deck.refill()
			while true:
				turns += 1
				if hero.hp <= 40 and potions > 0:
					potions -= 1
					hero.heal(40)
				foe.take_damage(Damage.amount(hero.attack, _play(deck, stand)))
				if foe.is_dead(): break
				hero.take_damage(Damage.amount(foe.attack, _play(deck, e.stand_at)))
				if hero.is_dead(): break
			if hero.is_dead(): break
			reached[i] += 1
			hero.attack += 4
			hero.heal(50)
	print("planta en %d -> %% que gana cada combate: %s, turnos/partida %.1f" % [stand, reached.map(func(x): return x / 20.0), turns / 2000.0])

func _play(deck: Deck, stand: int) -> Hand:
	var h := Hand.new()
	while h.cards.size() < 2 or h.total() < stand:
		h.add(deck.draw())
	return h
