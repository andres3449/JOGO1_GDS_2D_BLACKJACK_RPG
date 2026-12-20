class_name Hand
extends RefCounted
## Una mano de blackjack. El límite normal es 21, pero un hechizo puede subirlo.

var cards: Array[Dictionary] = []
var limit := 21

func add(card: Dictionary) -> void:
	cards.append(card)

## Suma de la mano. Cada As vale 11, o 1 si con 11 te pasarías.
func total() -> int:
	var sum := 0
	var aces := 0
	for card in cards:
		match card.rank:
			"JOKER":  # Comodín: vale lo que eligió el jugador
				sum += card.value
			"A":
				sum += 11
				aces += 1
			"J", "Q", "K":
				sum += 10
			_:
				sum += int(card.rank)
	while sum > limit and aces > 0:
		sum -= 10
		aces -= 1
	return sum

func is_bust() -> bool:
	return total() > limit
