class_name WorldMap
extends RefCounted
## El mapa del mundo, dibujado con letras. Cada letra es una casilla.
##  ~ agua   . pasto   , camino   T bosque   ^ montaña   O cueva   = puente
##  1 2 3 4 casas   5 pozo   K L castillo (izquierda y derecha)
##  C casino   7 carpa   S letrero
## Todas las filas deben tener el mismo largo. Los bordes se dibujan solos.
## Hay dos pasos por la montaña del este: el del Gólem (x38) y el del Esqueleto (x26).

const ROWS := [
	"~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
	"~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
	"~~~~~~~~......TTTTTT..~~................~~~~~~~~",
	"~~~~..........TTTTTT...~~..TTT...........TTT~~~~",
	"~~~~...^^^^^^^TTTTTT...~~.TTTT..........TTTTTT~~",
	"~~~~...^^^^^^^.TTTTT....~~.TTT..........TT..TT~~",
	"~~~~...^^^O^^^...TTT...~~.........KL....TTT,TT~~",
	"~~........,......TTT..~~........2.,,.3..TTT,TT~~",
	"~~........,......TTT..~~..........,,.......,..~~",
	"~~........,,,,,,,,,,,,==,,,,,,,,,,,,,,,.......~~",
	"~~.TTTTT....~~~..TTT..~~..............,.......~~",
	"~~~T..TT....~~~..TTTT~~....TTTTTT.....,.......~~",
	"~~~~T,T.....~~~..TTTT~~...TTTTTTT.....,.....~~~~",
	"~~~..,...........TTTT~~...TTTTTTT.....,......~~~",
	"~~~..............TTTT.~~..,...........,......~~~",
	"~~~^^^^^^^^^^^^^^^^^^^~~^^,^^^^^^^^^^^,^^^^^^~~~",
	"~~~^^^^^^^^^^^^^^^^^^^~~^^,^^^^^^^^^^^,^^^^^^~~~",
	"~~~^^^^^^^^^^^^^^^^^^^~~^^,^^^^^^^^^^^,^^^^^^~~~",
	"~~~..TTT..............~~..,.TT........,......~~~",
	"~~~..TTTTTT............~~.,TTTTT......,......~~~",
	"~~..TTTTTTT............~~.,TTTTT......,..~~~..~~",
	"~~...TTTT...............~~,TTTTT......,..~~~..~~",
	"~~...........S7C7......~~.,,,,,,......,..~~~..~~",
	"~~.....1.2.3..........~~.......,,,,,,,,.......~~",
	"~~~~..................~~.......,.............~~~",
	"~~~~~.4..,,,,,,,,,,,,,==,,,,,,,,............~~~~",
	"~~~~~............TT...~~..........TTT.TT....~~~~",
	"~~~~....5...1...TTTT.~~..........TTTTTTT....~~~~",
	"~~~.........TTTTTTTTT~~.........TTTT...TT...~~~~",
	"~~~.........TTTTTTTT~~...........TTTT,TTT..~~~~~",
	"~~~..........TTTTTTT~~............TTT,T....~~~~~",
	"~~~~~.........,,.TT.~~...................~~~~~~~",
	"~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
	"~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
]

const WALKABLE := ".,="
const START := Vector2i(9, 25)
const WORLD_SCALE := 0.42  ## Monstruos dibujados por nosotros (48x48) en el mapa

## Enemigos en el mapa. "foe" es su posición en Enemies.LIST.
## "stage": tramo del camino. Para pasar al tramo siguiente basta vencer a UNO
## de los guardianes de ese tramo (el camino se ramifica). -1 = opcional.
## "chest": se ve como un cofre hasta que lo tocas (el Mímico).
const FOES := [
	{"foe": 0, "stage": 0, "cell": Vector2i(22, 25), "sprite": "res://assets/sprites/Slime.png", "region": Rect2(0, 0, 48, 48), "scale": WORLD_SCALE, "flip": true},
	{"foe": 1, "stage": 1, "cell": Vector2i(38, 16), "sprite": "res://assets/sprites/Golem.png", "region": Rect2(0, 0, 48, 48), "scale": WORLD_SCALE, "flip": true},
	{"foe": 5, "stage": 1, "cell": Vector2i(26, 16), "sprite": "res://assets/sprites/Skeleton.png", "region": Rect2(0, 0, 48, 48), "scale": WORLD_SCALE, "flip": true},
	{"foe": 2, "stage": 2, "cell": Vector2i(18, 9), "sprite": "res://assets/sprites/Troll.png", "region": Rect2(0, 0, 48, 48), "scale": WORLD_SCALE, "flip": true},
	{"foe": 3, "stage": 3, "cell": Vector2i(10, 7), "sprite": "res://assets/sprites/Dragon.png", "region": Rect2(0, 0, 48, 48), "scale": 0.6, "flip": true},
	{"foe": 4, "stage": -1, "cell": Vector2i(37, 30), "sprite": "res://assets/sprites/Bat.png", "region": Rect2(0, 0, 48, 48), "scale": WORLD_SCALE, "flip": true},
	{"foe": 6, "stage": -1, "cell": Vector2i(43, 7), "sprite": "res://assets/sprites/Ogre.png", "region": Rect2(0, 0, 48, 48), "scale": WORLD_SCALE, "flip": true},
	{"foe": 7, "stage": -1, "cell": Vector2i(5, 11), "sprite": "res://assets/world/Chest.png", "region": Rect2(0, 0, 16, 16), "scale": 1.0, "chest": true},
]

## Tiendas de Gunnar el mercader: aparece una al despejar el tramo "after".
## Sus 3 objetos y su reliquia se eligen al azar al empezar cada partida (GameState.new_game).
const SHOPS := [
	{"after": 0, "cell": Vector2i(27, 24)},
	{"after": 1, "cell": Vector2i(40, 14)},
	{"after": 2, "cell": Vector2i(15, 8)},
]
const MERCHANT := "res://assets/world/Gunnar.png"

## Cofres. "hidden": no se ve hasta que estás cerca (a 2 pasos o menos).
## loot: {"gold": n}, {"item": id} o {"relic": id o "random"}.
const CHESTS := [
	{"cell": Vector2i(4, 24), "loot": {"item": "potion"}},
	{"cell": Vector2i(30, 2), "loot": {"gold": 30}},
	{"cell": Vector2i(38, 28), "loot": {"relic": "random"}},           # Tras el Murciélago
	{"cell": Vector2i(42, 5), "loot": {"relic": "random"}},            # Tras el Ogro
	{"cell": Vector2i(4, 11), "loot": {"item": "rune_bolt"}, "hidden": true},  # Tras el Mímico
	{"cell": Vector2i(16, 31), "loot": {"gold": 40}, "hidden": true},
	{"cell": Vector2i(8, 2), "loot": {"relic": "random"}, "hidden": true},
	{"cell": Vector2i(45, 21), "loot": {"item": "joker"}, "hidden": true},
]
const CHEST_SPRITE := "res://assets/world/Chest.png"  ## Cerrado (0,0) y abierto (16,0)

## Misiones de los aldeanos. goal: {"foe": n} o un contador de GameState.stats.
const QUESTS := {
	"cofres": {"title": "Cofres perdidos", "goal": {"chests": 3}, "reward": {"relic": "herradura"},
		"offer": "Granjero: Mi abuelo escondió cofres por todo el reino. ¿Abres 3? Algunos no se ven hasta que estás al lado.",
		"thanks": "Granjero: ¡Lo lograste! Toma la herradura de la suerte de mi abuelo."},
	"murcielago": {"title": "El murciélago", "goal": {"foe": 4}, "reward": {"gold": 40, "item": "rune_fire"},
		"offer": "Leñadora: Un murciélago anida en el bosque del sureste y no me deja trabajar. ¿Lo echas?",
		"thanks": "Leñadora: ¡Por fin silencio! Toma monedas y esta runa de fuego."},
	"casino": {"title": "Racha de suerte", "goal": {"casino_wins": 2}, "reward": {"gold": 20, "item": "rune_gold"},
		"offer": "Apostador: ¿Te atreves con el casino? Gana 2 manos y te doy algo que brilla.",
		"thanks": "Apostador: ¡Tienes buena mano! Esta runa de oro es tuya."},
	"ogro": {"title": "El ogro del rincón", "goal": {"foe": 6}, "reward": {"gold": 60},
		"offer": "Caballero: Un ogro guarda un tesoro en el rincón del noreste. Yo no me atrevo... ¿y tú?",
		"thanks": "Caballero: ¡Venciste al ogro! El reino te lo agradece: 60 monedas."},
}

## Personajes. Háblales caminando hacia ellos. "heal" cura vida y magia.
## "quest": da esa misión. "casino": abre el casino. "tint": color del sprite.
const NPCS := [
	{"cell": Vector2i(10, 24), "sprite": "res://assets/world/lady.png", "heal": true,
		"text": "Posadera: Descansa un poco. ¡Listo, estás como nuevo!"},
	{"cell": Vector2i(7, 26), "sprite": "res://assets/world/Farmer.png", "quest": "cofres",
		"text": "Granjero: Un Slime tapa el puente del este. Recuerda: si te pasas de 21, fallas el golpe."},
	{"cell": Vector2i(14, 26), "sprite": "res://assets/world/Farmer.png", "quest": "murcielago", "tint": "f0b070",
		"text": "Leñadora: Al este hay dos pasos por la montaña. El del esqueleto es más corto..."},
	{"cell": Vector2i(15, 23), "sprite": "res://assets/world/Gunnar.png", "casino": true, "tint": "b080ff",
		"text": "Crupier: ¡Bienvenido al Casino de la Aldea!"},
	{"cell": Vector2i(18, 23), "sprite": "res://assets/world/lady.png", "quest": "casino", "tint": "90d0ff",
		"text": "Apostador: La casa gana empates... no, mentira, en empate te devuelven la apuesta."},
	{"cell": Vector2i(36, 8), "sprite": "res://assets/world/King.png", "heal": true,
		"text": "Rey: El Dragón duerme en la cueva del oeste. Toma, recupera fuerzas antes de ir."},
	{"cell": Vector2i(30, 8), "sprite": "res://assets/world/King.png", "quest": "ogro", "tint": "a0b0c0",
		"text": "Caballero: Dicen que hay un cofre escondido en la esquina más alta del oeste."},
]

static func tile(cell: Vector2i) -> String:
	if cell.y < 0 or cell.y >= ROWS.size() or cell.x < 0 or cell.x >= ROWS[0].length():
		return "~"
	return ROWS[cell.y][cell.x]

static func is_walkable(cell: Vector2i) -> bool:
	return WALKABLE.contains(tile(cell))
