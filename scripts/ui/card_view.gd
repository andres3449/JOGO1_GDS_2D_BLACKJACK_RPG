class_name CardView
extends TextureRect
## Dibuja una carta. Las encantadas llevan un borde que brilla y su runa en la esquina.

const SIZE := Vector2(84, 114)

const BACK := "res://assets/cards/cardBack_red2.png"

## `hidden`: boca abajo. El Comodín no tiene imagen: es un reverso morado con su valor.
static func create(card: Dictionary, hidden := false) -> CardView:
	var view := CardView.new()
	view.pivot_offset = SIZE / 2
	if hidden:
		view.texture = load(BACK)
	elif card.rank == "JOKER":
		view.texture = load(BACK)
		view.self_modulate = Color(0.75, 0.45, 1.0)
		var l := Label.new()
		l.text = "%d" % card.value
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.size = SIZE
		l.add_theme_font_size_override("font_size", 44)
		l.add_theme_color_override("font_color", Color(1, 0.9, 0.4))
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		l.add_theme_constant_override("outline_size", 8)
		view.add_child(l)
	else:
		view.texture = face(card)
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.custom_minimum_size = SIZE
	view.size = SIZE
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not hidden:
		view.show_enchant(card)
	return view

static func face(card: Dictionary) -> Texture2D:
	return load("res://assets/cards/card%s%s.png" % [card.suit, card.rank])

## Borde de color que late y la runa del encanto en la esquina.
func show_enchant(card: Dictionary) -> void:
	var type: String = card.get("enchant", "")
	if type == "" or has_node("Enchant"):
		return
	var color := Enchants.color(type)
	var frame := Panel.new()
	frame.name = "Enchant"
	var box := StyleBoxFlat.new()
	box.bg_color = Color(color, 0.12)
	box.border_color = color
	box.set_border_width_all(4)
	box.set_corner_radius_all(6)
	box.shadow_color = Color(color, 0.6)
	box.shadow_size = 8
	frame.add_theme_stylebox_override("panel", box)
	frame.position = Vector2(-3, -3)
	frame.size = SIZE + Vector2(6, 6)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)
	var icon := TextureRect.new()
	icon.texture = Enchants.icon(type)
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.size = Vector2(30, 30)
	icon.position = Vector2(SIZE.x - 24, -10)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(icon)
	var t := frame.create_tween().set_loops()
	t.tween_property(frame, "modulate:a", 0.45, 0.6)
	t.tween_property(frame, "modulate:a", 1.0, 0.6)
