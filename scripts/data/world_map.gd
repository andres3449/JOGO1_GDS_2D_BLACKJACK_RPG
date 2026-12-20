class_name WorldMap
extends RefCounted
## El mapa del mundo, dibujado con letras. Cada letra es una casilla.
##  ~ agua   . pasto   , camino   T bosque   ^ montaña   O cueva   = puente
##  1 2 3 4 casas   5 pozo   K L castillo (izquierda y derecha)
## Todas las filas deben tener el mismo largo. Los bordes se dibujan solos.

const ROWS := [
	"~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
	"~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
	"~~~~~~~~......TTTTTT..~~................~~~~~~~~",
	"~~~~..........TTTTTT...~~..TTT...........TTT~~~~",
	"~~~~...^^^^^^^TTTTTT...~~.TTTT..........TTTTT~~~",
	"~~~~...^^^^^^^.TTTTT....~~.TTT..........TTTT..~~",
	"~~~~...^^^O^^^...TTT...~~.........KL.....TTT..~~",
	"~~........,......TTT..~~........2.,,.3...TTT..~~",
	"~~........,......TTT..~~..........,,.....T....~~",
	"~~........,,,,,,,,,,,,==,,,,,,,,,,,,,,,.......~~",
	"~~.TTTTT....~~~..TTT..~~..............,.......~~",
	"~~~TTTTT....~~~..TTTT~~....TTTTTT.....,.......~~",
	"~~~~TTT.....~~~..TTTT~~...TTTTTTT.....,.....~~~~",
	"~~~..T...........TTTT~~...TTTTTTT.....,......~~~",
	"~~~..............TTTT.~~..............,......~~~",
	"~~~^^^^^^^^^^^^^^^^^^^~~^^^^^^^^^^^^^^,^^^^^^~~~",
	"~~~^^^^^^^^^^^^^^^^^^^~~^^^^^^^^^^^^^^,^^^^^^~~~",
	"~~~^^^^^^^^^^^^^^^^^^^~~^^^^^^^^^^^^^^,^^^^^^~~~",
	"~~~..TTT..............~~....TT........,......~~~",
	"~~~..TTTTTT............~~.TTTTTT......,......~~~",
	"~~..TTTTTTT............~~.TTTTTT......,..~~~..~~",
	"~~...TTTT...............~~TTTTTT......,..~~~..~~",
	"~~.....................~~.............,..~~~..~~",
	"~~.....1.2.3..........~~.......,,,,,,,,.......~~",
	"~~~~..................~~.......,.............~~~",
	"~~~~~.4..,,,,,,,,,,,,,==,,,,,,,,............~~~~",
	"~~~~~............TT...~~..........TTT.TT....~~~~",
	"~~~~....5...1...TTTT.~~..........TTTTTTT....~~~~",
	"~~~.........TTTTTTTTT~~.........TTTTTTTTT...~~~~",
	"~~~.........TTTTTTTT~~...........TTTTTTTT..~~~~~",
	"~~~..........TTTTTTT~~............TTTTT....~~~~~",
	"~~~~~.........TT.TT.~~...................~~~~~~~",
	"~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
	"~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~",
]

const WALKABLE := ".,="
const START := Vector2i(9, 25)

## Enemigos en el mapa. "foe" es su posición en Enemies.LIST.
const FOES := [
	{"foe": 0, "cell": Vector2i(22, 25), "sprite": "res://assets/world/MiniSlime.png", "region": Rect2(0, 0, 20, 20), "scale": 1.0},
	{"foe": 1, "cell": Vector2i(38, 16), "sprite": "res://assets/world/Golem.png", "region": Rect2(0, 0, 16, 32), "scale": 1.0},
	{"foe": 2, "cell": Vector2i(18, 9), "sprite": "res://assets/world/Goblin.png", "region": Rect2(16, 80, 16, 16), "scale": 1.0},
	{"foe": 3, "cell": Vector2i(10, 7), "sprite": "res://assets/sprites/Dragon.png", "region": Rect2(0, 0, 116, 109), "scale": 0.36},
]

## Personajes. Háblales caminando hacia ellos. "heal" cura todo y repone pociones.
const NPCS := [
	{"cell": Vector2i(10, 24), "sprite": "res://assets/world/lady.png", "heal": true,
		"text": "Posadera: Descansa un poco. ¡Listo, estás como nuevo!"},
	{"cell": Vector2i(7, 26), "sprite": "res://assets/world/Farmer.png",
		"text": "Granjero: Un Slime tapa el puente del este. Recuerda: si te pasas de 21, fallas el golpe."},
	{"cell": Vector2i(36, 8), "sprite": "res://assets/world/King.png", "heal": true,
		"text": "Rey: El Dragón duerme en la cueva del oeste. Toma, recupera fuerzas antes de ir."},
]

static func tile(cell: Vector2i) -> String:
	if cell.y < 0 or cell.y >= ROWS.size() or cell.x < 0 or cell.x >= ROWS[0].length():
		return "~"
	return ROWS[cell.y][cell.x]

static func is_walkable(cell: Vector2i) -> bool:
	return WALKABLE.contains(tile(cell))
