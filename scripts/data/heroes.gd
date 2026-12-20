class_name Heroes
extends RefCounted
## Personajes que se pueden elegir al empezar. Agrega otro diccionario para sumar uno.
## Habilidades (opcionales, se combinan como quieras):
##   spell_discount: hechizos cuestan N MP menos (mínimo 1)
##   counts_cards:   ve la probabilidad de pasarse si pide
##   sees_next:      ve siempre la próxima carta (su Visión no hace falta)
##   dodge:          probabilidad de esquivar un ataque (0.2 = 20%)
##   triple_bonus:   multiplica el daño de las manos de exactamente 3 cartas
## "money" y "items" son con lo que empieza (ids de scripts/data/items.gd).
## Sprites: tools/hero_sprites.gd. Animación: [x, y, ancho, alto, cuadros].

const ANIMS := {
	"stand": [0, 0, 48, 48, 4], "attack": [0, 48, 48, 48, 4],
	"hurt": [0, 96, 48, 48, 2], "dead": [0, 144, 48, 48, 1],
}
const FPS := {"stand": 5.0, "attack": 10.0, "hurt": 8.0}

const LIST := {
	"leonardo": {
		"name": "Leonardo", "title": "El Estratega",
		"hp": 100, "attack": 15, "max_mp": 12, "mp": 8, "mp_regen": 2, "money": 60,
		"items": {"potion": 1, "lupa": 2, "shuffle": 1},
		"spell_discount": 1, "counts_cards": true,
		"ability": "Cuenta cartas: ve qué tan probable es pasarse si pide. Sus hechizos cuestan 1 MP menos.",
		"sprite": "Leonardo", "scale": 4.0, "anims": ANIMS, "fps": FPS,
		"world": "res://assets/world/Leonardo.png",
	},
	"cachanqui": {
		"name": "Cachanqui", "title": "La Olfateadora",
		"hp": 75, "attack": 12, "max_mp": 10, "mp": 6, "mp_regen": 2, "money": 30,
		"items": {"potion": 2, "smoke": 1},
		"sees_next": true, "dodge": 0.12,
		"ability": "Olfato: siempre ve la próxima carta. Ágil: esquiva el 12% de los ataques.",
		"sprite": "Cachanqui", "scale": 4.0, "anims": ANIMS, "fps": FPS,
		"world": "res://assets/world/Cachanqui.png",
	},
	"tung": {
		"name": "Tung Tung Tung Sahur", "title": "El Tronco del Bate",
		"hp": 105, "attack": 13, "max_mp": 6, "mp": 3, "mp_regen": 1, "money": 20,
		"items": {"potion": 1, "shield": 2, "trap": 1},
		"triple_bonus": 1.35,
		"ability": "¡Tung tung tung!: con exactamente 3 cartas pega x1.35 más. Casi no usa magia.",
		"sprite": "Tung", "scale": 4.0, "anims": ANIMS, "fps": FPS,
		"world": "res://assets/world/Tung.png",
	},
	"cabezon": {  # Creado por Andrés. Sin "world": en el mapa usa su sprite en chiquito.
		"name": "Cabezón", "title": "El Protagonista",
		"hp": 100, "attack": 14, "max_mp": 10, "mp": 6, "mp_regen": 2, "money": 40,
		"items": {"potion": 2, "joker": 1, "elixir": 1},
		"ability": "Sin trucos: el más equilibrado. Ideal para aprender a jugar.",
		"sprite": "Cabezon", "scale": 2.0, "fps": 7.7,
		"anims": {"stand": [0, 0, 43, 100, 8]},
	},
}
