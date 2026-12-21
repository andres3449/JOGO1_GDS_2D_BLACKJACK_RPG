class_name Enchants
extends RefCounted
## Cartas especiales: cartas del mazo encantadas. El encanto dura toda la partida
## (GameState.enchants) y solo sirve cuando la carta está en TU mano.
## Algunas vienen encantadas al empezar; las runas encantan más.
##   fire / ice: cuentan al calcular el daño (si no te pasaste).
##   gold / bolt: se activan al sacar la carta.

const LIST := {
	"fire": {"name": "Fuego", "info": "Con esta carta en tu mano pegas x1.3", "color": "ff6a2a", "mult": 1.3},
	"ice": {"name": "Hielo", "info": "Con esta carta en tu mano el monstruo pega x0.6", "color": "7fd6ff", "mult": 0.6},
	"gold": {"name": "Oro", "info": "Al sacarla ganas 6 monedas", "color": "ffd34a", "gold": 6},
	"bolt": {"name": "Rayo", "info": "Al sacarla, un rayo le quita 6 de vida al monstruo", "color": "f5f066", "damage": 6},
}

const START_COUNT := 4  ## Cartas encantadas al azar al empezar cada partida

static func key(card: Dictionary) -> String:
	return "%s%s" % [card.rank, card.suit]

static func color(id: String) -> Color:
	return Color(LIST[id].color)

static func icon(id: String) -> Texture2D:
	return load("res://assets/items/rune_%s.png" % id)

## Encantos de una partida nueva: uno de cada tipo en cartas al azar.
static func random_start() -> Dictionary:
	var result := {}
	var types := LIST.keys()
	while result.size() < START_COUNT:
		var card := {"suit": Deck.SUITS.pick_random(), "rank": Deck.RANKS.pick_random()}
		if not result.has(key(card)):
			result[key(card)] = types[result.size() % types.size()]
	return result

## Cuántas cartas con el encanto `id` hay en la mano.
static func count(hand: Hand, id: String) -> int:
	return hand.cards.filter(func(c): return c.get("enchant", "") == id).size()
