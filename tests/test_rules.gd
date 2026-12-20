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
	# Habilidades de personajes
	var tung := Combatant.from_hero(Heroes.LIST.tung)
	check("tung 3 cartas", Damage.multiplier_for(tung, hand(["5", "6", "7"])), 1.25 * tung.triple_bonus)
	check("tung 2 cartas", Damage.multiplier_for(tung, hand(["K", "8"])), 1.25)
	check("tung se pasa", Damage.multiplier_for(tung, hand(["K", "Q", "5"])), 0.0)
	check("crítico", Damage.is_critical(hand(["A", "K"])), true)
	var leo := Combatant.from_hero(Heroes.LIST.leonardo)
	check("descuento", Spells.cost("swap", leo), Spells.LIST.swap.cost - 1)
	check("costo mínimo 1", Spells.cost("vision", Combatant.new("x", 1, 1)) >= 1, true)
	var d2 := Deck.new()
	check("con 11 nunca te pasas", d2.bust_chance(hand(["5", "6"])), 0.0)
	check("con 20 casi siempre", d2.bust_chance(hand(["K", "Q"])) > 0.85, true)
	for id in Heroes.LIST:
		for stand in [15, 17]:
			_simulate(id, stand)
	print("PRUEBAS: %d fallas" % failures)
	quit(failures)

## Jugador sin hechizos, con pociones, que se planta en `stand` y usa
## las habilidades de su personaje (contar cartas, olfato, esquiva, 3 cartas).
func _simulate(id: String, stand: int) -> void:
	var reached := [0, 0, 0, 0]
	var turns := 0
	for g in 2000:
		var hero := Combatant.from_hero(Heroes.LIST[id])
		var potions := hero.max_potions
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
				foe.take_damage(Damage.amount_for(hero, _hero_play(hero, deck, stand)))
				if foe.is_dead(): break
				var hit := Damage.amount(foe.attack, _play(deck, e.stand_at))
				if randf() >= hero.dodge:
					hero.take_damage(hit)
				if hero.is_dead(): break
			if hero.is_dead(): break
			reached[i] += 1
			hero.attack += 4
			hero.heal(50)
	print("%-10s planta en %d -> %% que gana cada combate: %s, turnos/partida %.1f" % [id, stand, reached.map(func(x): return x / 20.0), turns / 2000.0])

func _play(deck: Deck, stand: int) -> Hand:
	var h := Hand.new()
	while h.cards.size() < 2 or h.total() < stand:
		h.add(deck.draw())
	return h

func _hero_play(hero: Combatant, deck: Deck, stand: int) -> Hand:
	var h := Hand.new()
	h.add(deck.draw())
	h.add(deck.draw())
	while h.total() < 21:
		if hero.sees_next:  # pide solo si la próxima no lo pasa
			var test := Hand.new()
			test.cards = h.cards.duplicate()
			test.add(deck.peek())
			if test.is_bust():
				break
		elif h.total() >= stand and not (hero.counts_cards and deck.bust_chance(h) < 0.3):
			break
		h.add(deck.draw())
	return h
