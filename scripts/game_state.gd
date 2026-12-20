class_name GameState
extends RefCounted
## Lo que se conserva al pasar del mapa al combate y viceversa.

const DEFAULT_HERO := "leonardo"  ## Si se abre el mapa sin pasar por la elección

static var hero_id := DEFAULT_HERO
static var hero: Combatant = Combatant.from_hero(Heroes.LIST[DEFAULT_HERO])
static var potions := hero.max_potions
static var defeated := {}              ## Índices de Enemies.LIST ya vencidos
static var current_foe := 0            ## Enemigo del combate actual
static var player_cell := WorldMap.START
static var music_position := 0.0       ## Para retomar la música del mapa

## Empieza de cero con el personaje elegido (por defecto, el mismo de antes).
static func new_game(id := hero_id) -> void:
	hero_id = id
	hero = Combatant.from_hero(Heroes.LIST[id])
	potions = hero.max_potions
	defeated = {}
	player_cell = WorldMap.START
	music_position = 0.0

static func rest() -> void:
	hero.hp = hero.max_hp
	hero.mp = hero.max_mp
	potions = hero.max_potions

## Tras perder: vuelves a la aldea curado, sin perder mejoras ni avance.
static func respawn() -> void:
	rest()
	player_cell = WorldMap.START
