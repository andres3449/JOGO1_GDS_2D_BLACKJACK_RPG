class_name Spells
extends RefCounted
## Hechizos: alteran tu mano. Su efecto está en battle.gd, _cast().

const LIST := {
	"vision": {"name": "Visión", "cost": 2, "info": "Muestra la próxima carta"},
	"swap": {"name": "Cambio", "cost": 3, "info": "Cambia tu última carta por otra"},
	"limit": {"name": "Límite 23", "cost": 4, "info": "Esta mano aguanta hasta 23"},
	"insure": {"name": "Seguro", "cost": 4, "info": "Si te pasas, pegas x1 en vez de x0"},
}

## Premios al ganar un combate.
const REWARDS := {
	"attack": "+4 de ataque",
	"hp": "+25 de vida máxima",
	"mp": "+1 de magia por turno",
}
