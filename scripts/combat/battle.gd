extends Node2D
## Director del combate: controla los turnos. Pide a la UI que muestre cosas
## y espera sus botones; las reglas viven en Hand, Deck, Damage y EnemyAI.
## Cada ronda, como en el blackjack:
##   1. Reparto: 2 cartas para ti y 2 para el monstruo (con cartas boca abajo).
##   2. Tu turno: pides, te plantas, doblas, lanzas hechizos o usas consumibles.
##   3. Turno del monstruo: da vuelta sus cartas y pide hasta su número.
##   4. Choque: el que saca más alto pega x1.5 y el otro x0.5.
##   5. Ataca primero el que ganó el choque (en empate, tú) y, si sigue vivo, el otro.

const NATURAL_CHANCE := 0.5          ## Blackjack natural: probabilidad de cada premio
const NATURAL_GOLD := Vector2i(10, 25)

@onready var ui = $UI

var hero := GameState.hero
var enemy: Combatant
var deck := Deck.new()
var pause: float = Settings.pause()  ## Segundos entre acciones (Opciones → velocidad del combate)
var hero_hand: Hand
var foe_hand: Hand
var face_down := 0   ## Cartas del monstruo todavía boca abajo
var fled := false
var round_number := 0

func _ready() -> void:
	_run_game()

func _run_game() -> void:
	var foe := GameState.current_foe
	var data: Dictionary = Enemies.LIST[foe]
	var result: String = await _fight(data)
	match result:
		"lose":
			GameState.lives -= 1
			if GameState.lives <= 0:
				await ui.show_end("GAME OVER", "Caíste ante: %s y no te quedan vidas. Se acabó la partida." % enemy.name, "Volver al inicio")
				GameState.new_game()
				get_tree().change_scene_to_file("res://scenes/title.tscn")
				return
			var left := "Te queda 1 vida" if GameState.lives == 1 else "Te quedan %d vidas" % GameState.lives
			await ui.show_end("Derrota", "Caíste ante: %s. Despiertas en la aldea. %s." % [enemy.name, left], "Continuar")
			GameState.respawn()
		"win":
			if data.get("boss", false):
				GameState.defeated[foe] = true
				Ending.won = true
				get_tree().change_scene_to_file("res://scenes/ending.tscn")
				return
			GameState.defeated[foe] = true
			var gold: int = data.get("gold", 0)
			if GameState.has_relic("bolsa"):
				gold = roundi(gold * Relics.GOLD_BONUS)
			GameState.money += gold
			if data.get("relic", false):
				var relic := Relics.random(GameState.relics)
				if relic != "":
					GameState.add_relic(relic)
					await ui.play_relic(relic)
			_apply_reward(await ui.choose_reward(gold))
	get_tree().change_scene_to_file("res://scenes/world.tscn")

## Devuelve "win", "lose" o "flee".
func _fight(data: Dictionary) -> String:
	enemy = Combatant.from_enemy(data)
	deck.refill()
	hero.crit_at = 20 if GameState.has_relic("trebol") else 21
	hero.clash_win = Relics.DICE_CLASH if GameState.has_relic("dado") else Damage.CLASH_WIN
	if GameState.has_relic("escudo"):
		hero.shield = true
	ui.setup_fight(hero, enemy, data)
	ui.say("¡Aparece %s!" % enemy.name)
	await _wait(1.5)
	while true:
		var result: String = await _round()
		if result != "":
			return result
	return "lose"

func _round() -> String:
	round_number += 1
	hero_hand = Hand.new()
	foe_hand = Hand.new()
	face_down = enemy.hidden
	if round_number == 1 and GameState.has_relic("ojo"):
		face_down = 0
	var used := {}
	ui.clear_hands()
	ui.refresh(hero, enemy, null, {})
	ui.lock()
	ui.say("Repartiendo...")
	for i in 2:
		await _hero_draw()
		await _wait(0.5)
		foe_hand.add(deck.draw())
		ui.show_hand(false, foe_hand, face_down)
		await _wait(0.5)
	if round_number == 1 and GameState.has_relic("ojo"):
		ui.say("Ojo del tahúr: ves sus cartas")
		await _wait(0.8)
	if enemy.is_dead() and not await _revive():
		await ui.die(false)
		return "win"
	if Damage.is_natural(hero_hand):
		await _natural()
	await _hero_turn(used)
	if fled:
		return "flee"
	if enemy.is_dead() and not await _revive():
		await ui.die(false)
		return "win"
	await _foe_turn()
	var result := Damage.clash(hero_hand, foe_hand, enemy.wins_ties)
	await ui.play_clash(hero_hand, foe_hand, result)
	# El que gana el choque ataca primero; en empate, tú.
	var turns := [[hero, enemy, hero_hand, result], [enemy, hero, foe_hand, -result]]
	if result < 0:
		turns.reverse()
		ui.say("%s gana el choque: ataca primero" % enemy.name)
		await _wait(0.9)
	for t in turns:
		await _attack(t[0], t[1], t[2], t[3], used)
		if enemy.is_dead() and not await _revive():
			await ui.die(false)
			return "win"
		if hero.is_dead():
			await ui.die(true)
			return "lose"
	hero.gain_mp(hero.mp_regen)
	return ""

## El Esqueleto se levanta una vez. Devuelve true si revivió.
func _revive() -> bool:
	if enemy.revive <= 0:
		return false
	enemy.hp = enemy.revive
	enemy.revive = 0
	await ui.die(false)
	ui.say("¡%s se vuelve a armar!" % enemy.name)
	await ui.play_revive()
	ui.refresh(hero, enemy, null, {})
	ui.lock()
	await _wait(0.8)
	return true

## Saca una carta para ti. Las encantadas de oro y rayo hacen efecto al salir.
func _hero_draw() -> void:
	var card := deck.draw()
	hero_hand.add(card)
	ui.show_hand(true, hero_hand)
	await _enchant_effect(card)

func _enchant_effect(card: Dictionary) -> void:
	match card.get("enchant", ""):
		"gold":
			var gold: int = Enchants.LIST.gold.gold
			GameState.money += gold
			await ui.play_coins(gold)
		"bolt":
			var dmg: int = Enchants.LIST.bolt.damage
			enemy.take_damage(dmg)
			ui.say("¡Carta de rayo! %s pierde %d de vida" % [enemy.name, dmg])
			await ui.play_bolt(dmg)
			ui.refresh(hero, enemy, null, {})
			ui.lock()

## Blackjack natural (21 con las 2 primeras): 50% de un consumible gratis
## y, aparte, 50% de monedas. Con la Herradura, siempre los dos.
func _natural() -> void:
	ui.say("¡Blackjack natural!")
	await ui.play_banner("¡BLACKJACK!")
	var chance := 1.0 if GameState.has_relic("herradura") else NATURAL_CHANCE
	var lucky := false
	if randf() < chance:
		var gift: String = Items.LIST.keys().pick_random()
		GameState.add_item(gift)
		await ui.play_gift(gift)
		lucky = true
	if randf() < chance:
		var gold := randi_range(NATURAL_GOLD.x, NATURAL_GOLD.y)
		GameState.money += gold
		await ui.play_coins(gold)
		lucky = true
	if not lucky:
		ui.say("¡Blackjack! Esta vez no hubo regalo.")
		await _wait(1.0)

func _hero_turn(used: Dictionary) -> void:
	ui.say("Tu turno: ¿pides, te plantas o doblas?")
	_sniff()
	while not hero_hand.is_bust() and hero_hand.total() < hero_hand.limit and not enemy.is_dead():
		var chance := deck.bust_chance(hero_hand) if hero.counts_cards else -1.0
		ui.refresh(hero, enemy, hero_hand, used, chance, _usable(), _can_double(used))
		var action: String = await ui.action_chosen
		ui.lock()
		if action.begins_with("item:"):
			await _use_item(action.trim_prefix("item:"))
			if fled:
				return
		else:
			match action:
				"hit":
					ui.hide_peek()
					await _hero_draw()
					_sniff()
				"stand":
					break
				"double":
					used.double = true
					ui.hide_peek()
					await ui.play_banner("¡DOBLAS!", Color(1, 0.55, 0.25), 0.5)
					await _hero_draw()
					break
				_:
					await _cast(action, used)
		ui.show_hand(true, hero_hand)
	ui.lock()
	ui.hide_peek()
	ui.refresh(hero, enemy, hero_hand, used)
	ui.lock()
	if hero_hand.is_bust():
		ui.say("Te pasas con %d" % hero_hand.total())
	await _wait(0.8)

## Doblar: solo con tus 2 primeras cartas y sin haber usado Límite 23.
func _can_double(used: Dictionary) -> bool:
	return hero_hand.cards.size() == 2 and not used.has("double") and not used.has("limit")

## Olfato de Cachanqui: muestra la próxima carta sin gastar magia.
func _sniff() -> void:
	if hero.sees_next:
		ui.show_peek(deck.peek())

func _cast(id: String, used: Dictionary) -> void:
	hero.mp -= Spells.cost(id, hero)
	ui.say(Spells.LIST[id].info)
	match id:
		"vision":
			ui.show_peek(deck.peek())
		"swap":
			hero_hand.cards.pop_back()
			ui.hide_peek()
			await _hero_draw()
			_sniff()
		"limit":
			hero_hand.limit = 23
			used[id] = true
		"insure":
			used[id] = true

## Qué consumibles tienen sentido ahora (una poción con la vida llena, no).
func _usable() -> Dictionary:
	var plain := hero_hand.cards.any(func(c): return not c.has("enchant") and c.rank != "JOKER")
	var usable := {
		"potion": hero.hp < hero.max_hp,
		"lupa": face_down > 0,
		"trap": true,
		"shield": not hero.shield,
		"elixir": hero.mp < hero.max_mp,
		"smoke": true,
		"joker": true,
		"shuffle": true,
	}
	for id in Items.LIST:
		if Items.LIST[id].has("rune"):
			usable[id] = plain
	return usable

func _use_item(id: String) -> void:
	await ui.play_item_card(id)
	GameState.use_item(id)
	if Items.LIST[id].has("rune"):
		await _use_rune(Items.LIST[id].rune)
		return
	match id:
		"potion":
			hero.heal(Items.POTION_HEAL)
			ui.say("Recuperas %d de vida" % Items.POTION_HEAL)
		"lupa":
			await ui.reveal(foe_hand)
			face_down = 0
			ui.say("%s tiene %d" % [enemy.name, foe_hand.total()])
		"trap":
			foe_hand.add(deck.draw())
			ui.show_hand(false, foe_hand, face_down)
			ui.hide_peek()
			_sniff()
			ui.say("¡%s recibe una carta extra!" % enemy.name)
		"shield":
			hero.shield = true
			ui.say("Escudo puesto: el próximo golpe hará la mitad")
		"elixir":
			hero.gain_mp(Items.ELIXIR_MP)
			ui.say("Recuperas %d de magia" % Items.ELIXIR_MP)
		"smoke":
			fled = true
			ui.say("¡Huyes entre el humo!")
			await ui.play_banner("¡HUYES!", Color(0.8, 0.8, 0.85))
		"joker":
			var value: int = await ui.choose_joker()
			hero_hand.add({"suit": "Joker", "rank": "JOKER", "value": value})
			ui.hide_peek()
			_sniff()
			ui.say("El Comodín vale %d" % value)
		"shuffle":
			deck.reshuffle(hero_hand.cards + foe_hand.cards)
			ui.hide_peek()
			_sniff()
			ui.say("Mazo barajado")

## Runa: eliges una carta de tu mano y queda encantada toda la partida.
func _use_rune(type: String) -> void:
	var index: int = await ui.choose_card(hero_hand, Enchants.LIST[type])
	var card: Dictionary = hero_hand.cards[index]
	GameState.enchant(card, type)
	ui.show_hand(true, hero_hand)
	await ui.play_enchant(index, type)
	ui.say("¡%s encantada con %s! %s" % [_card_name(card), Enchants.LIST[type].name, Enchants.LIST[type].info])
	await _enchant_effect(card)

func _card_name(card: Dictionary) -> String:
	var suits := {"Hearts": "corazones", "Diamonds": "diamantes", "Clubs": "tréboles", "Spades": "picas"}
	return "%s de %s" % [card.rank, suits.get(card.suit, card.suit)]

func _foe_turn() -> void:
	ui.say("Turno de %s" % enemy.name)
	await _wait(0.5)
	if face_down > 0:
		await ui.reveal(foe_hand)
		face_down = 0
		await _wait(0.6)
	while EnemyAI.wants_card(enemy, foe_hand):
		foe_hand.add(deck.draw())
		ui.show_hand(false, foe_hand)
		await _wait(0.9)
	if not foe_hand.is_bust():
		ui.set_badge(false, "x%s" % ui.num(Damage.multiplier_for(enemy, foe_hand)))
		ui.say("%s se planta con %d" % [enemy.name, foe_hand.total()])
	else:
		ui.say("%s se pasa con %d" % [enemy.name, foe_hand.total()])
	await _wait(0.9)

## Multiplicadores extra de esta ronda: doblar y cartas encantadas.
func _extras(by_hero: bool, clash: int, used: Dictionary) -> Array:
	var extra := []
	var doubled := used.has("double")
	var clean := not hero_hand.is_bust()
	if by_hero:
		if doubled:
			extra.append(["Doblar", Damage.DOUBLE])
		if clean:
			for i in Enchants.count(hero_hand, "fire"):
				extra.append(["Fuego", Enchants.LIST.fire.mult])
	else:
		if doubled and clash > 0:  # Doblaste y perdiste el choque: él también pega x2
			extra.append(["Doblar", Damage.DOUBLE])
		if clean:
			for i in Enchants.count(hero_hand, "ice"):
				extra.append(["Hielo", Enchants.LIST.ice.mult])
	return extra

func _attack(attacker: Combatant, target: Combatant, hand: Hand, clash: int, used: Dictionary) -> void:
	var by_hero := attacker == hero
	var shielded := target.shield and not by_hero
	var insured := by_hero and used.has("insure")
	var b := Damage.breakdown(attacker, hand, clash, insured, shielded, _extras(by_hero, clash, used))
	await ui.play_calc(attacker.name, b)
	if b.total <= 0:
		ui.say("%s falla: se pasó" % attacker.name)
		await _wait(1.2)
		return
	if randf() < target.dodge:
		ui.say("¡%s esquiva el golpe de %s!" % [target.name, attacker.name])
		await ui.play_dodge(by_hero)
		await _wait(1.0)
		return
	if shielded:
		target.shield = false
	target.take_damage(b.total)
	var critical := Damage.is_critical(hand, attacker.crit_at)
	var prefix := ""
	if critical:
		prefix = "¡CRÍTICO! "
	if Damage.has_triple(attacker, hand):
		prefix += "¡TUNG TUNG TUNG! "
	ui.say("%s%s hace %d de daño" % [prefix, attacker.name, b.total])
	await ui.play_attack(by_hero, b.total, critical)
	if by_hero and GameState.has_relic("vampiro") and hero.hp < hero.max_hp:
		var heal := maxi(1, roundi(b.total * Relics.VAMPIRE))
		hero.heal(heal)
		await ui.play_heal(heal)
	ui.refresh(hero, enemy, null, {})
	ui.lock()
	await _wait(1.2)

func _apply_reward(id: String) -> void:
	match id:
		"attack": hero.attack += 4
		"hp": hero.max_hp += 25
		"mp": hero.mp_regen += 1
	hero.heal(50)
	hero.mp = hero.max_mp

func _wait(factor: float) -> void:
	await get_tree().create_timer(pause * factor).timeout
