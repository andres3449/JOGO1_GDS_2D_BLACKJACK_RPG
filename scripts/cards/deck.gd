class_name Deck
extends RefCounted
## Mazo de 52 cartas. Una carta es {"suit": "Hearts", "rank": "A"}.
## Las cartas encantadas (GameState.enchants) llevan además "enchant": "fire", etc.

const SUITS := ["Clubs", "Diamonds", "Hearts", "Spades"]
const RANKS := ["A", "2", "3", "4", "5", "6", "7", "8", "9", "10", "J", "Q", "K"]

var cards: Array[Dictionary] = []

func _init() -> void:
	refill()

func refill() -> void:
	cards.clear()
	for suit in SUITS:
		for rank in RANKS:
			var card := {"suit": suit, "rank": rank}
			var enchant: String = GameState.enchants.get(Enchants.key(card), "")
			if enchant != "":
				card.enchant = enchant
			cards.append(card)
	cards.shuffle()

## Baraja un mazo nuevo sin las cartas que ya están en la mesa.
func reshuffle(on_table: Array) -> void:
	refill()
	for c in on_table:
		var i := cards.find(c)
		if i >= 0:
			cards.remove_at(i)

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
