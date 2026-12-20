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
		# "fps" puede ser un número (todas las animaciones) o {"animación": número}
		var fps = data.get("fps", 6.0)
		frames.set_animation_speed(anim, fps.get(anim, 6.0) if fps is Dictionary else fps)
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
	if sprite_frames.has_animation("hurt"):
		play("hurt")
	var t := create_tween()
	for i in 3:
		t.tween_property(self, "modulate", Color(1, 0.3, 0.3), 0.06)
		t.tween_property(self, "modulate", Color.WHITE, 0.06)
	t.tween_interval(0.15)
	t.tween_callback(_end_hurt)

func _end_hurt() -> void:
	if animation == "hurt":
		play("stand")

## Salto para esquivar, hacia `direction` (1 derecha, -1 izquierda).
func hop(direction: float) -> void:
	var t := create_tween()
	t.tween_property(self, "position", home + Vector2(60 * direction, -50), 0.15).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "position", home + Vector2(60 * direction, 0), 0.12).set_ease(Tween.EASE_IN)
	t.tween_interval(0.25)
	t.tween_property(self, "position", home, 0.2)
	await t.finished

## Saltito en el lugar (al usar un consumible).
func bounce() -> void:
	var t := create_tween()
	t.tween_property(self, "position", home + Vector2(0, -24), 0.12).set_ease(Tween.EASE_OUT)
	t.tween_property(self, "position", home, 0.14).set_ease(Tween.EASE_IN)
	await t.finished

## Para la pantalla de elección: hace su ataque sin moverse del lugar.
func show_off() -> void:
	if not sprite_frames.has_animation("attack") or animation == "attack":
		return
	play("attack")
	await animation_finished
	play("stand")

func die() -> void:
	if sprite_frames.has_animation("dead"):
		play("dead")
		await get_tree().create_timer(0.8).timeout
		return
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.7)
	await t.finished
