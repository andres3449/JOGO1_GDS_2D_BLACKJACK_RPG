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
	# Mano y multiplicadores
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
	check("natural", Damage.is_natural(hand(["A", "Q"])), true)
	check("21 de 3 no es natural", Damage.is_natural(hand(["7", "7", "7"])), false)
	var joker := hand(["K"])
	joker.add({"suit": "Joker", "rank": "JOKER", "value": 9})
	check("comodín", joker.total(), 19)
	# Mazo
	var d := Deck.new()
	var seen := {}
	for i in 52:
		var p := d.peek()
		var c := d.draw()
		check("peek", p, c)
		seen[c.suit + c.rank] = true
	check("52 únicas", seen.size(), 52)
	var d2 := Deck.new()
	check("con 11 nunca te pasas", d2.bust_chance(hand(["5", "6"])), 0.0)
	check("con 20 casi siempre", d2.bust_chance(hand(["K", "Q"])) > 0.85, true)
	var table := [{"suit": "Hearts", "rank": "K"}, {"suit": "Spades", "rank": "2"}]
	d2.reshuffle(table)
	check("barajar deja fuera lo de la mesa", d2.cards.size(), 50)
	check("barajar quita la K", d2.cards.has(table[0]), false)
	# Choque
	check("19 le gana a 17", Damage.clash(hand(["K", "9"]), hand(["K", "7"])), 1)
	check("17 pierde con 19", Damage.clash(hand(["K", "7"]), hand(["K", "9"])), -1)
	check("empate", Damage.clash(hand(["K", "8"]), hand(["Q", "8"])), 0)
	check("dragón gana empates", Damage.clash(hand(["K", "8"]), hand(["Q", "8"]), true), -1)
	check("pasarse pierde", Damage.clash(hand(["K", "Q", "5"]), hand(["4", "5"])), -1)
	check("los dos se pasan", Damage.clash(hand(["K", "Q", "5"]), hand(["K", "Q", "9"])), 0)
	check("ganar x1.5", Damage.clash_mult(1), 1.5)
	check("perder x0.5", Damage.clash_mult(-1), 0.5)
	var leo := Combatant.from_hero(Heroes.LIST.leonardo)
	var b := Damage.breakdown(leo, hand(["K", "9"]), 1)  # ataque × 1.35 × 1.5
	check("cálculo", b.total, roundi(leo.attack * 1.35 * 1.5))
	check("pasos", b.steps.size(), 3)
	check("escudo", Damage.breakdown(leo, hand(["K", "9"]), 1, false, true).total, roundi(leo.attack * 1.35 * 1.5 * 0.5))
	check("pasado pega 0", Damage.breakdown(leo, hand(["K", "Q", "5"]), -1).total, 0)
	# Reglas de monstruos
	var golem := Combatant.from_enemy(Enemies.LIST[1])
	check("gólem se pasa y pega", Damage.multiplier_for(golem, hand(["K", "Q", "5"])), 0.5)
	var troll := Combatant.from_enemy(Enemies.LIST[2])
	check("trol crítico", Damage.multiplier_for(troll, hand(["A", "K"])), 2.5)
	check("dragón esconde 2", Combatant.from_enemy(Enemies.LIST[3]).hidden, 2)
	# Habilidades de personajes
	var tung := Combatant.from_hero(Heroes.LIST.tung)
	check("tung 3 cartas", Damage.multiplier_for(tung, hand(["5", "6", "7"])), 1.25 * tung.triple_bonus)
	check("tung 2 cartas", Damage.multiplier_for(tung, hand(["K", "8"])), 1.25)
	check("tung se pasa", Damage.multiplier_for(tung, hand(["K", "Q", "5"])), 0.0)
	check("descuento", Spells.cost("swap", leo), Spells.LIST.swap.cost - 1)
	check("costo mínimo 1", Spells.cost("vision", Combatant.new("x", 1, 1)) >= 1, true)
	# Dinero, mochila y tiendas
	for id in Heroes.LIST:
		for item in Heroes.LIST[id].items:
			check("%s: %s existe" % [id, item], Items.LIST.has(item), true)
	GameState.new_game("leonardo")
	check("dinero inicial", GameState.money, Heroes.LIST.leonardo.money)
	check("kit inicial", GameState.items.get("lupa", 0), 2)
	check("3 vidas al empezar", GameState.lives, 3)
	GameState.lives = 1
	GameState.new_game("leonardo")
	check("partida nueva repone las vidas", GameState.lives, 3)
	check("monstruos con dibujo nuevo", Enemies.LIST.all(func(e): return e.anims == Enemies.DRAWN), true)
	check("una tienda por lugar", GameState.shops.size(), WorldMap.SHOPS.size())
	for s in GameState.shops:
		var ids := {}
		for offer in s:
			if not offer.relic:
				ids[offer.id] = true
		check("3 objetos distintos", ids.size(), Items.SHOP_SIZE)
		check("y una reliquia", s.filter(func(o): return o.relic).size(), 1)
	check("usar", GameState.use_item("lupa"), true)
	check("queda 1", GameState.items.get("lupa", 0), 1)
	GameState.money = 1000
	check("comprar", GameState.buy(0, 0), true)
	check("ya vendido", GameState.buy(0, 0), false)
	var shop_relic: String = GameState.shops[0][3].id
	check("comprar reliquia", GameState.buy(0, 3), true)
	check("reliquia comprada", GameState.has_relic(shop_relic), true)
	GameState.money = 0
	check("sin plata", GameState.buy(0, 1), false)
	# Doblar, Trébol, Dado y extras
	var hero := Combatant.from_hero(Heroes.LIST.leonardo)
	var doubled := Damage.breakdown(hero, hand(["K", "9"]), 1, false, false, [["Doblar", Damage.DOUBLE]])
	check("doblar x2", doubled.total, roundi(hero.attack * 1.35 * 1.5 * 2))
	check("doblar se ve", doubled.steps[3][0], "Doblar")
	check("pasado y doblado pega 0", Damage.breakdown(hero, hand(["K", "Q", "5"]), -1, false, false, [["Doblar", 2.0]]).total, 0)
	check("20 no es crítico", Damage.multiplier_for(hero, hand(["K", "Q"])), 1.5)
	hero.crit_at = 20
	check("trébol: 20 crítico", Damage.multiplier_for(hero, hand(["K", "Q"])), 2.0)
	hero.clash_win = Relics.DICE_CLASH
	check("dado x1.75", Damage.breakdown(hero, hand(["K", "7"]), 1).steps[2][1], 1.75)
	check("ogro x2", Combatant.from_enemy(Enemies.LIST[6]).clash_win, 2.0)
	check("esqueleto revive", Combatant.from_enemy(Enemies.LIST[5]).revive, 20)
	check("murciélago esquiva", Combatant.from_enemy(Enemies.LIST[4]).dodge, 0.2)
	check("un solo jefe", Enemies.LIST.filter(func(e): return e.get("boss", false)).size(), 1)
	for e in Enemies.LIST:
		check("sprite de %s" % e.name, ResourceLoader.exists("res://assets/sprites/%s.png" % e.sprite), true)
	# Reliquias
	GameState.new_game("leonardo")
	var atk := GameState.hero.attack
	GameState.add_relic("guante")
	GameState.add_relic("guante")
	check("guante +3 una vez", GameState.hero.attack, atk + 3)
	var hp := GameState.hero.max_hp
	GameState.add_relic("corazon")
	check("corazón +20", GameState.hero.max_hp, hp + 20)
	for id in Relics.LIST:
		check("ícono de %s" % id, ResourceLoader.exists("res://assets/relics/%s.png" % id), true)
	# Cartas encantadas y runas
	check("encantos iniciales", GameState.enchants.size(), Enchants.START_COUNT)
	var deck := Deck.new()
	check("el mazo trae las encantadas", deck.cards.filter(func(c): return c.has("enchant")).size(), Enchants.START_COUNT)
	var plain: Dictionary = deck.cards.filter(func(c): return not c.has("enchant"))[0]
	GameState.enchant(plain, "fire")
	deck.refill()
	check("encanto para siempre", deck.cards.filter(func(c): return c.get("enchant", "") == "fire").size(), 2)
	var fire := hand(["K", "8"])
	fire.cards[0].enchant = "fire"
	check("contar fuego", Enchants.count(fire, "fire"), 1)
	for id in Items.LIST:
		check("ícono de %s" % id, ResourceLoader.exists("res://assets/items/%s.png" % id), true)
		if Items.LIST[id].has("rune"):
			check("runa válida %s" % id, Enchants.LIST.has(Items.LIST[id].rune), true)
	# Cofres, tramos y misiones
	var money := GameState.money
	var gold_chest := WorldMap.CHESTS.map(func(c): return c.loot.has("gold")).find(true)
	GameState.open_chest(gold_chest)
	check("cofre con monedas", GameState.money, money + WorldMap.CHESTS[gold_chest].loot.gold)
	var relic_chest := WorldMap.CHESTS.map(func(c): return c.loot.has("relic")).find(true)
	var before := GameState.relics.size()
	check("cofre con reliquia", GameState.open_chest(relic_chest).has("relic"), true)
	check("suma la reliquia", GameState.relics.size(), before + 1)
	check("contador de cofres", GameState.stats.chests, 2)
	check("tramo 1 cerrado", GameState.stage_done(1), false)
	GameState.defeated[5] = true  # Esqueleto: el otro camino
	check("tramo 1 por el esqueleto", GameState.stage_done(1), true)
	check("misión de cofres a medias", GameState.quest_done("cofres"), false)
	GameState.stats.chests = 3
	check("misión de cofres", GameState.quest_done("cofres"), true)
	GameState.claim_quest("cofres")
	check("premio herradura", GameState.has_relic("herradura"), true)
	check("misión del ogro", GameState.quest_done("ogro"), false)
	for q in WorldMap.QUESTS.values():
		if q.reward.has("item"):
			check("premio existe", Items.LIST.has(q.reward.item), true)
	for id in Heroes.LIST:
		for stand in [15, 17]:
			_simulate(id, stand)
	print("PRUEBAS: %d fallas" % failures)
	quit(failures)

## Partida sin hechizos ni más objetos que pociones, sin volver a intentar si pierde
## (en el juego real, al perder vuelves a la aldea con tus mejoras: es más fácil).
## El héroe se planta en `stand`, o en 13 si el monstruo muestra de 2 a 6.
## Camino principal: Slime, Gólem, Trol y Dragón (los opcionales no se simulan).
const PATH := [0, 1, 2, 3]

func _simulate(id: String, stand: int) -> void:
	var reached := [0, 0, 0, 0]
	var rounds := 0
	for g in 2000:
		var hero := Combatant.from_hero(Heroes.LIST[id])
		var potions: int = Heroes.LIST[id].items.get("potion", 0)
		var deck := Deck.new()
		for i in PATH.size():
			var foe := Combatant.from_enemy(Enemies.LIST[PATH[i]])
			deck.refill()
			while true:
				rounds += 1
				if hero.hp <= 40 and potions > 0:
					potions -= 1
					hero.heal(Items.POTION_HEAL)
				var mine := Hand.new()
				var theirs := Hand.new()
				for k in 2:
					mine.add(deck.draw())
					theirs.add(deck.draw())
				var up: Dictionary = theirs.cards[1] if foe.hidden < 2 else {"rank": "K"}
				var weak: bool = up.rank in ["2", "3", "4", "5", "6"]
				_hero_play(hero, deck, mine, 13 if weak else stand)
				while EnemyAI.wants_card(foe, theirs):
					theirs.add(deck.draw())
				var result := Damage.clash(mine, theirs, foe.wins_ties)
				# Ataca primero el que gana el choque (en empate, el héroe).
				if result < 0 and randf() >= hero.dodge:
					hero.take_damage(Damage.breakdown(foe, theirs, -result).total)
					if hero.is_dead(): break
				foe.take_damage(Damage.breakdown(hero, mine, result).total)
				if foe.is_dead(): break
				if result >= 0 and randf() >= hero.dodge:
					hero.take_damage(Damage.breakdown(foe, theirs, -result).total)
				if hero.is_dead(): break
			if hero.is_dead(): break
			reached[i] += 1
			hero.attack += 4
			hero.heal(50)
	print("%-10s planta en %d -> %% que gana cada combate: %s, rondas/partida %.1f" % [id, stand, reached.map(func(x): return x / 20.0), rounds / 2000.0])

func _hero_play(hero: Combatant, deck: Deck, h: Hand, stand: int) -> void:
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
