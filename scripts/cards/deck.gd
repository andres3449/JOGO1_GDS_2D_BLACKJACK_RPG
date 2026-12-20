class_name Deck
extends RefCounted
## Mazo de 52 cartas. Una carta es {"suit": "Hearts", "rank": "A"}.

const SUITS := ["Clubs", "Diamonds", "Hearts", "Spades"]
const RANKS := ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"]

var cards: Array[Dictionary] = []

func _init() -> void:
	refill()

func refill() -> void:
	cards.clear()
	for suit in SUITS:
		for rank in RANKS:
			cards.append({"suit": suit, "rank": rank})
	cards.shuffle()

func draw() -> Dictionary:
	if cards.is_empty():
		refill()
	return cards.pop_back()

## Mira la próxima carta sin sacarla.
func peek() -> Dictionary:
	if cards.is_empty():
		refill()
	return cards.back()
