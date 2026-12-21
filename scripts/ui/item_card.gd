class_name ItemCard
extends Button
## Un consumible dibujado como carta: color del objeto, ícono, nombre y cantidad.
## Se usa en la mochila del combate y en las tiendas. Con `relic` dibuja una reliquia.

const SIZE := Vector2(68, 92)

var id: String

static func create(item_id: String, count := 1, card_size := SIZE, relic := false) -> ItemCard:
	var c := ItemCard.new()
	c.id = item_id
	c.custom_minimum_size = card_size
	c.size = card_size
	c.pivot_offset = card_size / 2
	c.focus_mode = FOCUS_NONE
	var data: Dictionary = (Relics.LIST if relic else Items.LIST)[item_id]
	c.tooltip_text = "%s: %s" % [data.name, data.info]
	var col := Relics.color(item_id).darkened(0.35) if relic else Items.color(item_id)
	c.add_theme_stylebox_override("normal", _style(col, Color(1, 0.85, 0.45)))
	c.add_theme_stylebox_override("hover", _style(col.lightened(0.2), Color.WHITE))
	c.add_theme_stylebox_override("pressed", _style(col.darkened(0.15), Color.WHITE))
	c.add_theme_stylebox_override("disabled", _style(col.darkened(0.55), Color(0.4, 0.4, 0.45)))
	var icon := TextureRect.new()
	icon.texture = Relics.icon(item_id) if relic else Items.icon(item_id)
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var side := card_size.x * 0.66
	icon.size = Vector2(side, side)
	icon.position = Vector2((card_size.x - side) / 2, card_size.y * 0.12)
	icon.mouse_filter = MOUSE_FILTER_IGNORE
	c.add_child(icon)
	var title := Label.new()
	title.text = data.get("short", data.name)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.position = Vector2(0, card_size.y * 0.7)
	title.size = Vector2(card_size.x, 20)
	title.add_theme_font_size_override("font_size", int(minf(card_size.x / 5.2, card_size.x * 1.7 / title.text.length())))
	title.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.1))
	title.add_theme_constant_override("outline_size", 5)
	title.mouse_filter = MOUSE_FILTER_IGNORE
	c.add_child(title)
	if count > 1:
		var badge := Label.new()
		badge.text = "x%d" % count
		badge.position = Vector2(card_size.x - 26, -8)
		badge.add_theme_font_size_override("font_size", 16)
		badge.add_theme_color_override("font_color", Color(1, 0.9, 0.5))
		badge.add_theme_color_override("font_outline_color", Color.BLACK)
		badge.add_theme_constant_override("outline_size", 6)
		badge.mouse_filter = MOUSE_FILTER_IGNORE
		c.add_child(badge)
	c.mouse_entered.connect(func():
		if not c.disabled:
			c.create_tween().tween_property(c, "scale", Vector2.ONE * 1.1, 0.08)
	)
	c.mouse_exited.connect(func(): c.create_tween().tween_property(c, "scale", Vector2.ONE, 0.08))
	return c

static func _style(bg: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(3)
	s.set_corner_radius_all(8)
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 4
	return s
