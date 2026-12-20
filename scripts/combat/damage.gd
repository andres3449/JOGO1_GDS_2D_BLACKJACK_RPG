class_name Damage
extends RefCounted
## Convierte una mano en daño. AQUÍ se ajusta el balance del juego.
## Daño = Ataque × mano × choque × extras (doblar, cartas encantadas) × escudo.

const CRITICAL := 2.0
const INSURED_BUST := 1.0
const CLASH_WIN := 1.5   ## El que saca más alto en el choque
const CLASH_LOSE := 0.5  ## El que saca más bajo
const SHIELD := 0.5
const DOUBLE := 2.0      ## Doblar la apuesta

## Multiplicador de la mano, sin habilidades.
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

## crit_at: desde qué total es crítico (21, o 20 con el Trébol).
static func is_critical(hand: Hand, crit_at := 21) -> bool:
	return not hand.is_bust() and hand.total() >= crit_at

static func is_natural(hand: Hand) -> bool:
	return hand.cards.size() == 2 and hand.total() == 21

static func has_triple(attacker: Combatant, hand: Hand) -> bool:
	return attacker.triple_bonus != 1.0 and hand.cards.size() == 3 and not hand.is_bust()

## Multiplicador de la mano con las habilidades y reglas de quien ataca.
static func multiplier_for(attacker: Combatant, hand: Hand, insured := false) -> float:
	if hand.is_bust():
		return maxf(INSURED_BUST if insured else 0.0, attacker.bust_mult)
	var m := attacker.crit_mult if is_critical(hand, attacker.crit_at) else multiplier(hand)
	return m * attacker.triple_bonus if has_triple(attacker, hand) else m

## Quién gana el choque, visto desde `a`: 1 gana, -1 pierde, 0 empate.
## Pasarse siempre pierde (si los dos se pasan, es empate).
static func clash(a: Hand, b: Hand, b_wins_ties := false) -> int:
	if a.is_bust() and b.is_bust():
		return 0
	if a.is_bust():
		return -1
	if b.is_bust():
		return 1
	if a.total() == b.total():
		return -1 if b_wins_ties else 0
	return 1 if a.total() > b.total() else -1

static func clash_mult(result: int, win := CLASH_WIN) -> float:
	return win if result > 0 else (CLASH_LOSE if result < 0 else 1.0)

## Daño final. Devuelve los pasos para mostrarlos: [[texto, valor], ...] y el total.
## extra: más multiplicadores [[texto, valor], ...] (doblar, fuego, hielo).
static func breakdown(attacker: Combatant, hand: Hand, clash_result: int, insured := false, shielded := false, extra := []) -> Dictionary:
	var steps := [["Ataque", float(attacker.attack)]]
	var m := multiplier_for(attacker, hand, insured)
	var label := "Se pasa" if hand.is_bust() else "Mano %d" % hand.total()
	if has_triple(attacker, hand):
		label += " (3 cartas)"
	steps.append([label, m])
	if m > 0.0:
		steps.append(["Choque" if clash_result != 0 else "Empate", clash_mult(clash_result, attacker.clash_win)])
		steps.append_array(extra)
		if shielded:
			steps.append(["Escudo", SHIELD])
	var total := float(attacker.attack)
	for s in steps.slice(1):
		total *= s[1]
	return {"steps": steps, "total": roundi(total)}
