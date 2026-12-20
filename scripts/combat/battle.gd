extends Node2D
## Director del combate: controla los turnos. Pide a la UI que muestre cosas
## y espera sus botones; las reglas viven en Hand, Damage y EnemyAI.

const POTION_HEAL := 40

@onready var ui = $UI

var hero := GameState.hero
var enemy: Combatant
var deck := Deck.new()
var potions := GameState.potions
var pause := 0.6  ## Segundos entre acciones. Más bajo = combate más rápido.

func _ready() -> void:
	_run_game()

func _run_game() -> void:
	var foe := GameState.current_foe
	var won: bool = await _fight(Enemies.LIST[foe])
	GameState.potions = potions
	if not won:
		await ui.show_end("Derrota", "Caíste ante: %s. Despiertas en la aldea." % enemy.name, "Continuar")
		GameState.respawn()
	elif foe == Enemies.LIST.size() - 1:
		await ui.show_end("¡Victoria!", "Venciste al Dragón", "Jugar otra vez")
		GameState.new_game()
		get_tree().change_scene_to_file("res://scenes/select.tscn")
		return
	else:
		GameState.defeated[foe] = true
		_apply_reward(await ui.choose_reward())
	get_tree().change_scene_to_file("res://scenes/world.tscn")

func _fight(data: Dictionary) -> bool:
	enemy = Combatant.new(data.name, data.hp, data.attack)
	enemy.stand_at = data.stand_at
	deck.refill()
	ui.setup_fight(hero, enemy, data)
	ui.say("¡Aparece %s!" % enemy.name)
	await _wait(1.5)
	while true:
		await _hero_turn()
		if enemy.is_dead():
			await ui.die(false)
			return true
		await _enemy_turn()
		if hero.is_dead():
			await ui.die(true)
			return false
		hero.gain_mp(hero.mp_regen)
	return false

func _hero_turn() -> void:
	var hand := Hand.new()
	var used := {}
	ui.clear_hands()
	for i in 2:
		hand.add(deck.draw())
		ui.show_hand(true, hand)
		await _wait(0.5)
	ui.say("Tu turno: ¿pides o te plantas?")
	_sniff()
	while not hand.is_bust() and hand.total() < hand.limit:
		var chance := deck.bust_chance(hand) if hero.counts_cards else -1.0
		ui.refresh(hero, enemy, hand, used, potions, chance)
		var action: String = await ui.action_chosen
		ui.lock()
		match action:
			"hit":
				hand.add(deck.draw())
				ui.hide_peek()
				_sniff()
			"stand":
				break
			"potion":
				potions -= 1
				hero.heal(POTION_HEAL)
				ui.say("Recuperas %d de vida" % POTION_HEAL)
			_:
				_cast(action, hand, used)
		ui.show_hand(true, hand)
	ui.lock()
	ui.hide_peek()
	await _resolve(hero, enemy, hand, used.has("insure"))

func _cast(id: String, hand: Hand, used: Dictionary) -> void:
	hero.mp -= Spells.cost(id, hero)
	ui.say(Spells.LIST[id].info)
	match id:
		"vision":
			ui.show_peek(deck.peek())
		"swap":
			hand.cards.pop_back()
			hand.add(deck.draw())
			ui.hide_peek()
			_sniff()
		"limit":
			hand.limit = 23
			used[id] = true
		"insure":
			used[id] = true

## Olfato de Cachanqui: muestra la próxima carta sin gastar magia.
func _sniff() -> void:
	if hero.sees_next:
		ui.show_peek(deck.peek())

func _enemy_turn() -> void:
	var hand := Hand.new()
	ui.clear_hands()
	ui.refresh(hero, enemy, null, {}, potions)
	ui.lock()
	ui.say("Turno de %s" % enemy.name)
	while hand.cards.size() < 2 or EnemyAI.wants_card(enemy, hand):
		hand.add(deck.draw())
		ui.show_hand(false, hand)
		await _wait(1.0)
	await _resolve(enemy, hero, hand, false)

func _resolve(attacker: Combatant, target: Combatant, hand: Hand, insured: bool) -> void:
	var mult := Damage.multiplier_for(attacker, hand, insured)
	var dmg := Damage.amount_for(attacker, hand, insured)
	var crit := Damage.is_critical(hand)
	await _wait(0.6)
	if mult == 0.0:
		ui.say("%s se pasa con %d: ¡falla!" % [attacker.name, hand.total()])
	elif randf() < target.dodge:
		ui.say("%s saca %d... ¡pero %s lo esquiva!" % [attacker.name, hand.total(), target.name])
		await ui.play_dodge(attacker == hero)
	else:
		target.take_damage(dmg)
		var prefix := "¡CRÍTICO! " if crit else ""
		if Damage.has_triple(attacker, hand):
			prefix += "¡TUNG TUNG TUNG! "
		ui.say("%s%s saca %d: x%.2f, %d de daño" % [prefix, attacker.name, hand.total(), mult, dmg])
		await ui.play_attack(attacker == hero, dmg, crit)
	ui.refresh(hero, enemy, null, {}, potions)
	ui.lock()
	await _wait(2.0)

func _apply_reward(id: String) -> void:
	match id:
		"attack": hero.attack += 4
		"hp": hero.max_hp += 25
		"mp": hero.mp_regen += 1
	hero.heal(50)
	hero.mp = hero.max_mp

func _wait(factor: float) -> void:
	await get_tree().create_timer(pause * factor).timeout
