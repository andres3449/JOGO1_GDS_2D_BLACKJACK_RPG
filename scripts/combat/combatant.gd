class_name Combatant
extends RefCounted
## Datos de alguien que pelea (héroe o enemigo). No sabe nada de dibujo.

var name: String
var max_hp: int
var hp: int
var attack: int
var max_mp := 10
var mp := 6
var mp_regen := 2
var look := {}  ## Sprite y animaciones, para la UI
# Habilidades de los personajes (ver scripts/data/heroes.gd)
var spell_discount := 0
var counts_cards := false
var sees_next := false
var dodge := 0.0
var triple_bonus := 1.0
var shield := false     ## Escudo puesto: el próximo golpe hace la mitad
var crit_at := 21       ## Desde qué total es crítico (el Trébol lo baja a 20)
var clash_win := 1.5    ## Multiplicador al ganar el choque (Dado cargado, Ogro)
# Reglas de los monstruos (ver scripts/data/enemies.gd)
var stand_at := 17
var hidden := 1
var bust_mult := 0.0
var crit_mult := 2.0
var wins_ties := false
var revive := 0         ## Revive una vez con esta vida (Esqueleto)

func _init(p_name: String, p_hp: int, p_attack: int) -> void:
	name = p_name
	max_hp = p_hp
	hp = p_hp
	attack = p_attack

static func from_hero(data: Dictionary) -> Combatant:
	var c := Combatant.new(data.name, data.hp, data.attack)
	c.max_mp = data.max_mp
	c.mp = data.mp
	c.mp_regen = data.mp_regen
	c.spell_discount = data.get("spell_discount", 0)
	c.counts_cards = data.get("counts_cards", false)
	c.sees_next = data.get("sees_next", false)
	c.dodge = data.get("dodge", 0.0)
	c.triple_bonus = data.get("triple_bonus", 1.0)
	c.look = data
	return c

static func from_enemy(data: Dictionary) -> Combatant:
	var c := Combatant.new(data.name, data.hp, data.attack)
	c.stand_at = data.stand_at
	c.hidden = data.get("hidden", 1)
	c.bust_mult = data.get("bust_mult", 0.0)
	c.crit_mult = data.get("crit_mult", 2.0)
	c.wins_ties = data.get("wins_ties", false)
	c.dodge = data.get("dodge", 0.0)
	c.clash_win = data.get("clash_win", Damage.CLASH_WIN)
	c.revive = data.get("revive", 0)
	c.look = data
	return c

func take_damage(value: int) -> void:
	hp = maxi(hp - value, 0)

func heal(value: int) -> void:
	hp = mini(hp + value, max_hp)

func gain_mp(value: int) -> void:
	mp = mini(mp + value, max_mp)

func is_dead() -> bool:
	return hp <= 0
