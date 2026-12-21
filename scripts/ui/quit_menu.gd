extends CanvasLayer
## Menú para salir: Escape lo abre en cualquier pantalla y pausa el juego.
## Se carga solo en todas las escenas (Autoload "QuitMenu" en project.godot).

var box: Control
var no_button: Button

func _ready() -> void:
	layer = 100
	process_mode = PROCESS_MODE_ALWAYS
	box = ColorRect.new()
	box.color = Color(0.03, 0.02, 0.06, 0.75)
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(box)
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.1, 0.38, 0.97)
	style.border_color = Color(0.92, 0.93, 0.98)
	style.set_border_width_all(4)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(30)
	panel.add_theme_stylebox_override("panel", style)
	panel.position = Vector2(390, 240)
	panel.custom_minimum_size = Vector2(500, 220)
	box.add_child(panel)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 30)
	panel.add_child(col)
	var question := Label.new()
	question.text = "¿Quieres salir del juego?"
	question.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	question.add_theme_font_size_override("font_size", 32)
	col.add_child(question)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 30)
	col.add_child(row)
	var yes := _button("Sí", Color(0.65, 0.25, 0.2))
	yes.pressed.connect(func(): get_tree().quit())
	row.add_child(yes)
	no_button = _button("No", Color(0.16, 0.48, 0.3))
	no_button.pressed.connect(close)
	row.add_child(no_button)
	box.hide()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		get_viewport().set_input_as_handled()
		if box.visible:
			close()
		else:
			open()

func open() -> void:
	box.show()
	get_tree().paused = true
	no_button.grab_focus()  # Por si se aprieta Enter sin querer: no sale

func close() -> void:
	box.hide()
	get_tree().paused = false

func _button(text: String, color: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(160, 60)
	b.add_theme_font_size_override("font_size", 24)
	for state in ["normal", "hover", "pressed", "focus"]:
		var s := StyleBoxFlat.new()
		s.bg_color = color.lightened(0.15) if state == "hover" or state == "focus" else color
		s.set_corner_radius_all(8)
		if state == "focus":
			s.border_color = Color.WHITE
			s.set_border_width_all(3)
		b.add_theme_stylebox_override(state, s)
	return b
