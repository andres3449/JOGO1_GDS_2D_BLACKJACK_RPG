class_name Enemies
extends RefCounted
## Monstruos. Dónde está cada uno en el mapa: WorldMap.FOES.
## Reglas propias (opcionales); los de más nivel tienen reglas más favorables:
##   stand_at: pide cartas hasta llegar a este número
##   hidden: cuántas de sus 2 primeras cartas están boca abajo (normal 1)
##   bust_mult: si se pasa, igual pega con este multiplicador (normal 0)
##   crit_mult: multiplicador de su 21 (normal 2)
##   wins_ties: gana los empates del choque
##   dodge: probabilidad de esquivar tus golpes
##   clash_win: multiplicador al ganar el choque (normal 1.5)
##   revive: revive una vez con esta vida
##   relic: al vencerlo te da una reliquia.  boss: el jefe final.
##   rule: texto que se muestra en el combate.  gold: monedas que deja.
## Animación: [x, y, ancho, alto, cuadros] dentro de la imagen.
## Los personajes jugables están en heroes.gd.

## Hojas de 48x48 dibujadas por tools/hero_sprites.gd (miran a la derecha: se voltean).
const DRAWN := {"stand": [0, 0, 48, 48, 4], "attack": [0, 48, 48, 48, 4], "hurt": [0, 96, 48, 48, 2], "dead": [0, 144, 48, 48, 1]}

const LIST := [
	{"name": "Slime", "hp": 45, "attack": 11, "stand_at": 14, "gold": 15,
		"rule": "Sin reglas: solo es un Slime.",
		"background": "back1", "music": "battle",
		"sprite": "Slime", "scale": 3.5, "anims": {"stand": [0, 0, 40, 42, 1]}},
	{"name": "Gólem", "hp": 70, "attack": 14, "stand_at": 15, "gold": 25, "bust_mult": 0.5,
		"rule": "Cuerpo de piedra: si se pasa, igual pega x0.5.",
		"background": "back2", "music": "battle",
		"sprite": "Golem", "scale": 4.0, "anims": {"stand": [0, 0, 48, 56, 4], "attack": [0, 168, 48, 56, 3]}},
	{"name": "Trol", "hp": 90, "attack": 17, "stand_at": 18, "gold": 35, "crit_mult": 2.5,
		"rule": "Bruto: arriesga hasta 18 y su 21 pega x2.5.",
		"background": "back6", "music": "battle",
		"sprite": "Troll", "scale": 2.8, "anims": {"stand": [0, 0, 80, 95, 1]}},
	{"name": "Dragón", "hp": 135, "attack": 20, "stand_at": 17, "gold": 0, "hidden": 2, "wins_ties": true, "boss": true,
		"rule": "Ojos de dragón: esconde sus 2 cartas y gana los empates.",
		"background": "back5", "music": "boss",
		"sprite": "Dragon", "scale": 2.8, "anims": {"stand": [0, 0, 116, 109, 4], "attack": [0, 109, 116, 109, 4]}},
	# --- Monstruos nuevos (caminos opcionales y alternativos) ---
	{"name": "Murciélago", "hp": 40, "attack": 10, "stand_at": 13, "gold": 20, "dodge": 0.2,
		"rule": "Vuelo loco: esquiva el 20% de tus golpes.",
		"background": "back6", "music": "battle",
		"sprite": "Bat", "scale": 4.0, "flip": true, "fps": 9.0, "anims": DRAWN},
	{"name": "Esqueleto", "hp": 60, "attack": 14, "stand_at": 16, "gold": 30, "revive": 20,
		"rule": "No muere fácil: revive una vez con 20 de vida.",
		"background": "back2", "music": "battle",
		"sprite": "Skeleton", "scale": 4.2, "flip": true, "anims": DRAWN},
	{"name": "Ogro", "hp": 115, "attack": 18, "stand_at": 17, "gold": 50, "clash_win": 2.0, "relic": true,
		"rule": "Aplastador: si gana el choque pega x2 (no x1.5).",
		"background": "back1", "music": "battle",
		"sprite": "Ogre", "scale": 4.6, "flip": true, "anims": DRAWN},
	{"name": "Mímico", "hp": 60, "attack": 15, "stand_at": 16, "gold": 40, "hidden": 2, "relic": true,
		"rule": "Cofre tramposo: esconde sus 2 cartas.",
		"background": "back6", "music": "battle",
		"sprite": "Mimic", "scale": 3.8, "flip": true, "fps": 7.0, "anims": DRAWN},
]
