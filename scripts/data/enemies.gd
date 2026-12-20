class_name Enemies
extends RefCounted
## Lista de combates, en orden. Agrega otro diccionario para sumar un enemigo.
## Animación: [x, y, ancho, alto, cuadros] dentro de la imagen.

const HERO := {
	"name": "Gunnar", "sprite": "Gunnar", "scale": 4.0, "flip": true,
	"anims": {"stand": [0, 0, 45, 40, 4], "attack": [0, 120, 45, 40, 3], "dead": [180, 40, 45, 40, 1]},
}

const LIST := [
	{"name": "Slime", "hp": 45, "attack": 11, "stand_at": 14, "background": "back1", "music": "battle",
		"sprite": "Slime", "scale": 3.5, "anims": {"stand": [0, 0, 40, 42, 1]}},
	{"name": "Gólem", "hp": 75, "attack": 16, "stand_at": 16, "background": "back2", "music": "battle",
		"sprite": "Golem", "scale": 4.0, "anims": {"stand": [0, 0, 48, 56, 4], "attack": [0, 168, 48, 56, 3]}},
	{"name": "Trol", "hp": 100, "attack": 20, "stand_at": 17, "background": "back6", "music": "battle",
		"sprite": "Troll", "scale": 2.8, "anims": {"stand": [0, 0, 80, 95, 1]}},
	{"name": "Dragón", "hp": 150, "attack": 23, "stand_at": 17, "background": "back5", "music": "boss",
		"sprite": "Dragon", "scale": 2.8, "anims": {"stand": [0, 0, 116, 109, 4], "attack": [0, 109, 116, 109, 4]}},
]
