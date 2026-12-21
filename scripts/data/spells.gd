class_name Spells
extends RefCounted
## Hechizos: alteran tu mano. Su efecto está en battle.gd, _cast().

const LIST := {
	"vision": {"name": "Visión", "cost": 2, "info": "Muestra la próxima carta"},
	"swap": {"name": "Cambio", "cost": 3, "info": "Cambia tu última carta por otra"},
	"limit": {"name": "Límite 23", "cost": 4, "info": "Esta mano aguanta hasta 23"},
	"insure": {"name": "Seguro", "cost": 4, "info": "Si te pasas, pegas x1 en vez de x0"},
}

## Costo para quien lanza el hechizo (algunos personajes pagan menos).
static func cost(id: String, caster: Combatant) -> int:
	return maxi(1, LIST[id].cost - caster.spell_discount)

## Premios al ganar un combate.
const REWARDS := {
	"attack": "+4 de ataque",
	"hp": "+25 de vida máxima",
	"mp": "+1 de magia por turno",
}
