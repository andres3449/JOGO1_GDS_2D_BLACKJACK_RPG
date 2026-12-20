class_name Damage
extends RefCounted
## Convierte una mano en daño. AQUÍ se ajusta el balance del juego.

const CRITICAL := 2.0
const INSURED_BUST := 1.0

static func multiplier(hand: Hand, insured := false) -> float:
	if hand.is_bust():
		return INSURED_BUST if insured else 0.0
	var t := hand.total()
	if t >= 21:
		return CRITICAL
	if t >= 18:
		return {18: 1.25, 19: 1.35, 20: 1.5}[t]
	if t >= 12:
		return 0.5 + (t - 12) * 0.1
	return 0.25

static func amount(attack: int, hand: Hand, insured := false) -> int:
	return roundi(attack * multiplier(hand, insured))
