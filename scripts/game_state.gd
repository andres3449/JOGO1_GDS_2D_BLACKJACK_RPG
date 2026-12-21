class_name GameState
extends RefCounted
## Lo que se conserva al pasar del mapa al combate y viceversa.

const DEFAULT_HERO := "leonardo"  ## Si se abre el mapa sin pasar por la elección
const MAX_LIVES := 3                ## Vidas por partida: si pierdes las 3, se acaba el juego

static var hero_id := DEFAULT_HERO
static var hero: Combatant = Combatant.from_hero(Heroes.LIST[DEFAULT_HERO])
static var items := {}                 ## Mochila: id de consumible -> cantidad
static var relics: Array[String] = []  ## Reliquias que tienes (relics.gd)
static var enchants := {}              ## Cartas encantadas: "AHearts" -> "fire" (enchants.gd)
static var money := 0
static var lives := MAX_LIVES
static var shops := []                 ## Por tienda: [{"id": consumible, "sold": bool, "relic": bool}, ...]
static var defeated := {}              ## Índices de Enemies.LIST ya vencidos
static var opened := {}                ## Cofres abiertos (posición en WorldMap.CHESTS)
static var quests := {}                ## Misión -> "active" o "done"
static var stats := {}                 ## Para las misiones: "chests", "casino_wins"
static var current_foe := 0            ## Enemigo del combate actual
static var player_cell := WorldMap.START
static var music_position := 0.0       ## Para retomar la música del mapa

## Empieza de cero con el personaje elegido (por defecto, el mismo de antes).
## Cada partida, cada tienda tiene objetos distintos al azar y otras cartas encantadas.
static func new_game(id := hero_id) -> void:
	hero_id = id
	var data: Dictionary = Heroes.LIST[id]
	hero = Combatant.from_hero(data)
	items = data.get("items", {}).duplicate()
	relics = []
	enchants = Enchants.random_start()
	money = data.get("money", 0)
	lives = MAX_LIVES
	shops = []
	var shop_relics := []
	for s in WorldMap.SHOPS:
		var offers: Array = Items.random(Items.SHOP_SIZE).map(func(item): return {"id": item, "sold": false, "relic": false})
		var relic := Relics.random([], shop_relics)
		shop_relics.append(relic)
		offers.append({"id": relic, "sold": false, "relic": true})
		shops.append(offers)
	defeated = {}
	opened = {}
	quests = {}
	stats = {"chests": 0, "casino_wins": 0}
	player_cell = WorldMap.START
	music_position = 0.0

static func add_item(id: String, count := 1) -> void:
	items[id] = items.get(id, 0) + count

## Gasta uno. Devuelve false si no había.
static func use_item(id: String) -> bool:
	if items.get(id, 0) <= 0:
		return false
	items[id] -= 1
	if items[id] == 0:
		items.erase(id)
	return true

static func has_relic(id: String) -> bool:
	return relics.has(id)

## Las reliquias que mejoran al héroe lo hacen una sola vez, al conseguirlas.
static func add_relic(id: String) -> void:
	if id == "" or relics.has(id):
		return
	relics.append(id)
	match id:
		"guante": hero.attack += 3
		"corazon":
			hero.max_hp += 20
			hero.heal(20)
		"reloj": hero.mp_regen += 1

static func price(offer: Dictionary) -> int:
	return (Relics.LIST if offer.relic else Items.LIST)[offer.id].price

## Compra el objeto `slot` de la tienda `shop`. Devuelve false si no alcanza o ya se vendió.
static func buy(shop: int, slot: int) -> bool:
	var offer: Dictionary = shops[shop][slot]
	if offer.sold or money < price(offer) or (offer.relic and has_relic(offer.id)):
		return false
	money -= price(offer)
	offer.sold = true
	if offer.relic:
		add_relic(offer.id)
	else:
		add_item(offer.id)
	return true

## Un tramo del camino está libre si venciste a algún enemigo de ese tramo
## (hay caminos que se ramifican: basta con uno de los guardianes).
static func stage_done(stage: int) -> bool:
	for f in WorldMap.FOES:
		if f.stage == stage and defeated.has(f.foe):
			return true
	return false

## Abre un cofre y aplica su premio. Devuelve lo que había: {"gold": n}, {"item": id} o {"relic": id}.
static func open_chest(index: int) -> Dictionary:
	opened[index] = true
	stats.chests = stats.get("chests", 0) + 1
	var loot: Dictionary = WorldMap.CHESTS[index].loot.duplicate()
	if loot.has("gold"):
		money += loot.gold
	if loot.has("item"):
		add_item(loot.item)
	if loot.has("relic"):
		if loot.relic == "random" or has_relic(loot.relic):
			loot.relic = Relics.random(relics)
		if loot.relic == "":  # Ya tienes todas: monedas
			loot.erase("relic")
			loot.gold = 50
			money += 50
		else:
			add_relic(loot.relic)
	return loot

## Encanta para siempre una carta: también las copias que salgan del mazo después.
static func enchant(card: Dictionary, type: String) -> void:
	card.enchant = type
	enchants[Enchants.key(card)] = type

# --- Misiones ---

static func quest_done(id: String) -> bool:
	var goal: Dictionary = WorldMap.QUESTS[id].goal
	if goal.has("foe"):
		return defeated.has(goal.foe)
	for stat in goal:
		if stats.get(stat, 0) < goal[stat]:
			return false
	return true

## Cuántos pasos de la misión llevas, para mostrarlo: "1/3".
static func quest_progress(id: String) -> String:
	var goal: Dictionary = WorldMap.QUESTS[id].goal
	if goal.has("foe"):
		return "hecho" if defeated.has(goal.foe) else "pendiente"
	var stat: String = goal.keys()[0]
	return "%d/%d" % [mini(stats.get(stat, 0), goal[stat]), goal[stat]]

## Entrega el premio de una misión cumplida. Devuelve el premio (con la reliquia elegida).
static func claim_quest(id: String) -> Dictionary:
	quests[id] = "done"
	var reward: Dictionary = WorldMap.QUESTS[id].reward.duplicate()
	money += reward.get("gold", 0)
	if reward.has("item"):
		add_item(reward.item)
	if reward.has("relic"):
		if has_relic(reward.relic):
			reward.relic = Relics.random(relics)
		add_relic(reward.relic)
	return reward

## Posadera y Rey: curan vida y magia (los consumibles no se reponen: se compran).
static func rest() -> void:
	hero.hp = hero.max_hp
	hero.mp = hero.max_mp

## Tras perder un combate (si te quedan vidas): vuelves a la aldea curado,
## sin perder mejoras, objetos ni avance.
static func respawn() -> void:
	rest()
	player_cell = WorldMap.START
