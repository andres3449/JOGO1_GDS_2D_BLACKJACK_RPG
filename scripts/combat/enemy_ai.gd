class_name EnemyAI
extends RefCounted
## Decide si el enemigo pide otra carta. stand_at alto = más arriesgado.

static func wants_card(enemy: Combatant, hand: Hand) -> bool:
	return hand.total() < enemy.stand_at
