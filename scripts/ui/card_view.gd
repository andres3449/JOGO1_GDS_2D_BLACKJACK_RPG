class_name CardView
extends TextureRect
## Dibuja una carta.

const SIZE := Vector2(84, 114)

static func create(card: Dictionary) -> CardView:
	var view := CardView.new()
	view.texture = load("res://assets/cards/card%s%s.png" % [card.suit, card.rank])
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.custom_minimum_size = SIZE
	view.size = SIZE
	return view
