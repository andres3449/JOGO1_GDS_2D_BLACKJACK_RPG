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

func _init(p_name: String, p_hp: int, p_attack: int) -> void:
	name = p_name
	max_hp = p_hp
	hp = p_hp
	attack = p_attack

func take_damage(value: int) -> void:
	hp = maxi(hp - value, 0)

func heal(value: int) -> void:
	hp = mini(hp + value, max_hp)

func gain_mp(value: int) -> void:
	mp = mini(mp + value, max_mp)

func is_dead() -> bool:
	return hp <= 0
