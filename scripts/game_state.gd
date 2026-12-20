class_name GameState
extends RefCounted
## Lo que se conserva al pasar del mapa al combate y viceversa.

const MAX_POTIONS := 2

static var hero: Combatant = _new_hero()
static var potions := MAX_POTIONS
static var defeated := {}              ## Índices de Enemies.LIST ya vencidos
static var current_foe := 0            ## Enemigo del combate actual
static var player_cell := WorldMap.START
static var music_position := 0.0       ## Para retomar la música del mapa

static func _new_hero() -> Combatant:
	return Combatant.new(Enemies.HERO.name, 100, 14)

static func new_game() -> void:
	hero = _new_hero()
	potions = MAX_POTIONS
	defeated = {}
	player_cell = WorldMap.START
	music_position = 0.0

static func rest() -> void:
	hero.hp = hero.max_hp
	hero.mp = hero.max_mp
	potions = MAX_POTIONS

## Tras perder: vuelves a la aldea curado, sin perder mejoras ni avance.
static func respawn() -> void:
	rest()
	player_cell = WorldMap.START
