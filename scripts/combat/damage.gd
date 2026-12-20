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

static func is_critical(hand: Hand) -> bool:
	return not hand.is_bust() and hand.total() >= 21

## Con las habilidades del que ataca (por ahora, el bonus de 3 cartas).
static func has_triple(attacker: Combatant, hand: Hand) -> bool:
	return attacker.triple_bonus != 1.0 and hand.cards.size() == 3 and not hand.is_bust()

static func multiplier_for(attacker: Combatant, hand: Hand, insured := false) -> float:
	var m := multiplier(hand, insured)
	return m * attacker.triple_bonus if has_triple(attacker, hand) else m

static func amount_for(attacker: Combatant, hand: Hand, insured := false) -> int:
	return roundi(attacker.attack * multiplier_for(attacker, hand, insured))
