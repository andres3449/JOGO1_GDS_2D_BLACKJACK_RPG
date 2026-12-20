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
var stand_at := 17
# Habilidades de los personajes (ver scripts/data/heroes.gd)
var max_potions := 2
var spell_discount := 0
var counts_cards := false
var sees_next := false
var dodge := 0.0
var triple_bonus := 1.0
var look := {}  ## Sprite y animaciones, para la UI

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
	c.max_potions = data.potions
	c.spell_discount = data.get("spell_discount", 0)
	c.counts_cards = data.get("counts_cards", false)
	c.sees_next = data.get("sees_next", false)
	c.dodge = data.get("dodge", 0.0)
	c.triple_bonus = data.get("triple_bonus", 1.0)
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
