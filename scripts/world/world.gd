extends Node2D
## Escena del mapa: coloca terreno, héroe, personajes y enemigos, e inicia combates.

const ZOOM := 3.0

var player: Player
var music: AudioStreamPlayer
var status: Label
var dialog: PanelContainer
var dialog_text: Label
var fade: ColorRect

func _ready() -> void:
	add_child(Terrain.new())
	var actors := Node2D.new()
	actors.y_sort_enabled = true
	add_child(actors)
	player = Player.new()
	player.z_index = 1  # Que el Dragón no lo tape
	actors.add_child(player)
	player.place(GameState.player_cell)
	player.scale = Vector2.ONE * Player.MAP_SCALE
	player.bumped.connect(_on_bumped)
	for f in WorldMap.FOES:
		if not GameState.defeated.has(f.foe):
			actors.add_child(_sprite(f.sprite, f.region, f.scale, f.cell))
			player.occupied[f.cell] = f
	for n in WorldMap.NPCS:
		actors.add_child(_sprite(n.sprite, Rect2(32, 0, 16, 16), 1.0, n.cell))
		player.occupied[n.cell] = n
	var camera := Camera2D.new()
	camera.zoom = Vector2.ONE * ZOOM
	player.add_child(camera)
	_make_ui()
	music = AudioStreamPlayer.new()
	var stream: AudioStreamOggVorbis = load("res://assets/audio/overworld.ogg")
	stream.loop = true
	music.stream = stream
	music.volume_db = -10
	add_child(music)
	music.play(GameState.music_position)

func _sprite(path: String, region: Rect2, size: float, cell: Vector2i) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(path)
	s.region_enabled = true
	s.region_rect = region
	s.scale = Vector2.ONE * size
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# Los pies quedan en la base de su casilla.
	s.offset = Vector2(0, (8 / size) - region.size.y / 2)
	s.position = Player.center(cell)
	return s

func _make_ui() -> void:
	var ui := CanvasLayer.new()
	add_child(ui)
	status = Label.new()
	status.position = Vector2(20, 14)
	status.add_theme_font_size_override("font_size", 20)
	status.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.1))
	status.add_theme_constant_override("outline_size", 8)
	ui.add_child(status)
	_refresh()
	# Ventana azul con borde blanco, como los RPG clásicos.
	dialog = PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.07, 0.1, 0.38, 0.95)
	box.border_color = Color(0.92, 0.93, 0.98)
	box.set_border_width_all(4)
	box.set_corner_radius_all(8)
	box.set_content_margin_all(20)
	dialog.add_theme_stylebox_override("panel", box)
	dialog.position = Vector2(140, 550)
	dialog.custom_minimum_size = Vector2(1000, 130)
	dialog_text = Label.new()
	dialog_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialog_text.add_theme_font_size_override("font_size", 24)
	dialog.add_child(dialog_text)
	dialog.hide()
	ui.add_child(dialog)
	fade = ColorRect.new()
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.color = Color(0, 0, 0, 1)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(fade)
	create_tween().tween_property(fade, "color:a", 0.0, 0.4)

func _refresh() -> void:
	var h := GameState.hero
	status.text = "%s   Vida %d/%d   Magia %d/%d   Pociones %d\nMoverse: flechas o WASD" % [h.name, h.hp, h.max_hp, h.mp, h.max_mp, GameState.potions]

func _on_bumped(cell: Vector2i) -> void:
	var who: Dictionary = player.occupied[cell]
	player.active = false
	if who.has("foe"):
		_start_battle(who.foe)
		return
	if who.get("heal", false):
		GameState.rest()
		_refresh()
	dialog_text.text = who.text + "\n[Enter para cerrar]"
	dialog.show()

func _unhandled_input(event: InputEvent) -> void:
	if dialog.visible and (event.is_action_pressed("ui_accept") or (event is InputEventMouseButton and event.pressed)):
		dialog.hide()
		player.active = true

func _start_battle(foe: int) -> void:
	GameState.current_foe = foe
	GameState.player_cell = player.cell
	GameState.music_position = music.get_playback_position()
	var t := create_tween()
	for i in 2:  # Destellos de "¡encuentro!"
		t.tween_property(fade, "color", Color(1, 1, 1, 0.8), 0.08)
		t.tween_property(fade, "color", Color(1, 1, 1, 0), 0.08)
	t.tween_property(fade, "color", Color(0, 0, 0, 1), 0.35)
	t.parallel().tween_property(music, "volume_db", -40.0, 0.35)
	await t.finished
	get_tree().change_scene_to_file("res://scenes/battle.tscn")
