class_name Items
extends RefCounted
## Consumibles: se usan en tu turno, como cartas. Su efecto está en battle.gd, _use_item().
## Ícono: assets/items/<id>.png (lo dibuja tools/hero_sprites.gd). "color" es el de su carta.

const LIST := {
	"potion": {"name": "Poción", "info": "Cura 40 de vida", "price": 20, "color": "c23a4b"},
	"lupa": {"name": "Lupa", "info": "Revela las cartas ocultas del monstruo", "price": 15, "color": "2f8f8a"},
	"trap": {"name": "Trampa", "info": "El monstruo recibe una carta extra: ¡puede pasarse!", "price": 25, "color": "8c2f39"},
	"shield": {"name": "Escudo", "info": "El próximo golpe que recibas hace la mitad de daño", "price": 20, "color": "3a62b8"},
	"elixir": {"name": "Elixir", "info": "Recupera 5 de magia", "price": 15, "color": "5a46b0"},
	"smoke": {"name": "Humo", "info": "Huyes del combate y vuelves al mapa", "price": 10, "color": "5b5f6b"},
	"joker": {"name": "Comodín", "info": "Una carta que vale lo que elijas, del 1 al 11", "price": 35, "color": "8a3fa8"},
	"shuffle": {"name": "Barajar", "info": "Vuelve a barajar el mazo", "price": 10, "color": "2f7d47"},
	# Runas: encantan para siempre una carta de tu mano (ver enchants.gd)
	"rune_fire": {"name": "Runa de fuego", "short": "R. Fuego", "info": "Encanta una carta de tu mano: con ella pegas x1.3", "price": 30, "color": "c4471a", "rune": "fire"},
	"rune_ice": {"name": "Runa de hielo", "short": "R. Hielo", "info": "Encanta una carta de tu mano: con ella el monstruo pega x0.6", "price": 30, "color": "2f86b0", "rune": "ice"},
	"rune_gold": {"name": "Runa de oro", "short": "R. Oro", "info": "Encanta una carta de tu mano: al sacarla ganas 6 monedas", "price": 25, "color": "b08a1c", "rune": "gold"},
	"rune_bolt": {"name": "Runa de rayo", "short": "R. Rayo", "info": "Encanta una carta de tu mano: al sacarla, un rayo quita 6 de vida", "price": 30, "color": "8f8a1c", "rune": "bolt"},
}

const POTION_HEAL := 40
const ELIXIR_MP := 5
const SHOP_SIZE := 3  ## Objetos al azar en cada tienda

static func color(id: String) -> Color:
	return Color(LIST[id].color)

static func icon(id: String) -> Texture2D:
	return load("res://assets/items/%s.png" % id)

## Tantos objetos distintos al azar como pida `count`.
static func random(count: int) -> Array:
	var ids := LIST.keys()
	ids.shuffle()
	return ids.slice(0, count)
