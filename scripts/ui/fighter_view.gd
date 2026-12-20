class_name FighterView
extends AnimatedSprite2D
## Sprite animado de un personaje. `position` son sus pies.

var home: Vector2

func setup(data: Dictionary, feet: Vector2) -> void:
	var sheet: Texture2D = load("res://assets/sprites/%s.png" % data.sprite)
	var frames := SpriteFrames.new()
	for anim in data.anims:
		var a: Array = data.anims[anim]
		frames.add_animation(anim)
		frames.set_animation_speed(anim, data.get("fps", 6.0))
		frames.set_animation_loop(anim, anim == "stand")
		for i in a[4]:
			var tex := AtlasTexture.new()
			tex.atlas = sheet
			tex.region = Rect2(a[0] + i * a[2], a[1], a[2], a[3])
			frames.add_frame(anim, tex)
	sprite_frames = frames
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	scale = Vector2.ONE * data.scale
	flip_h = data.get("flip", false)
	centered = false
	var stand: Array = data.anims.stand
	offset = Vector2(-stand[2] / 2.0, -stand[3])
	modulate = Color.WHITE
	home = feet
	position = feet
	play("stand")

func lunge(direction: float) -> void:
	if sprite_frames.has_animation("attack"):
		play("attack")
	var t := create_tween()
	t.tween_property(self, "position", home + Vector2(110 * direction, 0), 0.18)
	t.tween_interval(0.2)
	t.tween_property(self, "position", home, 0.2)
	await t.finished
	play("stand")

func flash() -> void:
	var t := create_tween()
	for i in 3:
		t.tween_property(self, "modulate", Color(1, 0.3, 0.3), 0.06)
		t.tween_property(self, "modulate", Color.WHITE, 0.06)

func die() -> void:
	if sprite_frames.has_animation("dead"):
		play("dead")
		await get_tree().create_timer(0.8).timeout
		return
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.7)
	await t.finished
