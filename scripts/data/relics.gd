class_name Relics
extends RefCounted
## Reliquias: objetos pasivos que duran toda la partida. No se gastan.
## Se consiguen en cofres, tiendas, misiones y monstruos opcionales.
## Su efecto está repartido: buscar "has_relic" en battle.gd y GameState.add_relic().
## Ícono: assets/relics/<id>.png (lo dibuja tools/hero_sprites.gd).

const LIST := {
	"trebol": {"name": "Trébol", "info": "Tu 20 también es crítico (x2)", "price": 70, "color": "3fa34d"},
	"escudo": {"name": "Escudo eterno", "short": "Escudo", "info": "Empiezas cada combate con el escudo puesto", "price": 65, "color": "3a62b8"},
	"bolsa": {"name": "Bolsa del avaro", "short": "Bolsa", "info": "Los monstruos dejan 50% más monedas", "price": 55, "color": "c9a13b"},
	"dado": {"name": "Dado cargado", "short": "Dado", "info": "Ganar el choque te da x1.75 en vez de x1.5", "price": 75, "color": "d8d8e0"},
	"vampiro": {"name": "Colmillo vampiro", "short": "Colmillo", "info": "Te curas el 25% del daño que haces", "price": 80, "color": "9c1f3a"},
	"guante": {"name": "Guante de hierro", "short": "Guante", "info": "+3 de ataque", "price": 60, "color": "7a7f8c"},
	"corazon": {"name": "Corazón de roble", "short": "Corazón", "info": "+20 de vida máxima", "price": 60, "color": "c0392b"},
	"reloj": {"name": "Reloj de arena", "short": "Reloj", "info": "+1 de magia por turno", "price": 55, "color": "d9a441"},
	"herradura": {"name": "Herradura", "info": "El blackjack natural siempre da los dos premios", "price": 50, "color": "a0a7b4"},
	"ojo": {"name": "Ojo del tahúr", "short": "Ojo", "info": "En la 1ª ronda de cada combate ves las cartas ocultas", "price": 65, "color": "6a3fb0"},
}

const VAMPIRE := 0.25
const DICE_CLASH := 1.75
const GOLD_BONUS := 1.5

static func color(id: String) -> Color:
	return Color(LIST[id].color)

static func icon(id: String) -> Texture2D:
	return load("res://assets/relics/%s.png" % id)

## Una reliquia al azar que todavía no tengas ("" si ya las tienes todas).
static func random(owned: Array, exclude := []) -> String:
	var ids := LIST.keys().filter(func(id): return not owned.has(id) and not exclude.has(id))
	return "" if ids.is_empty() else ids.pick_random()
