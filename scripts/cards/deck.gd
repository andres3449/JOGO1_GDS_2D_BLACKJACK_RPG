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

## Probabilidad (0 a 1) de pasarse si la mano pide una carta más.
func bust_chance(hand: Hand) -> float:
	if cards.is_empty():
		refill()
	var busts := 0
	for c in cards:
		var test := Hand.new()
		test.limit = hand.limit
		test.cards = hand.cards.duplicate()
		test.add(c)
		if test.is_bust():
			busts += 1
	return float(busts) / cards.size()

## Mira la próxima carta sin sacarla.
func peek() -> Dictionary:
	if cards.is_empty():
		refill()
	return cards.back()
