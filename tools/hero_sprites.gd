extends SceneTree
## Dibuja, píxel por píxel, los sprites de los personajes jugables.
## Para volver a crearlos después de cambiar algo aquí:
##   godot --headless --path . -s tools/hero_sprites.gd
##   godot --headless --path . --import
## Combate: assets/sprites/<Nombre>.png, cuadros de 48x48.
##   Filas: quieto (4), ataque (4), golpe recibido (2), derrota (1).
## Mapa: assets/world/<Nombre>.png, cuadros de 16x16, mismo orden que Gunnar.png:
##   fila 0 quieto (norte, este, sur, oeste); filas 1-4 caminar (2 cuadros) en ese orden.
## Todos miran a la derecha, hacia el enemigo.
## Consumibles: assets/items/<id>.png, íconos de 16x16.

const F := 48
const OUTLINE := Color("1b1420")
const WHITE := Color("fafafa")
const DARK := Color("2a1a14")

var cur: Image   ## Cuadro que se está dibujando
var dx := 0      ## Corrimiento de todo lo que se dibuja
var dy := 0

func _init() -> void:
	_battle_sheet("Leonardo", _leonardo, true)
	_battle_sheet("Cachanqui", _cachanqui, false)
	_battle_sheet("Tung", _tung, true)
	_world_sheet("Leonardo", _w_leonardo)
	_world_sheet("Cachanqui", _w_cachanqui)
	_world_sheet("Tung", _w_tung)
	_item_icons()
	_relic_icons()
	_chest_sheet()
	_battle_sheet("Slime", _slime, false)
	_battle_sheet("Golem", _golem, true)
	_battle_sheet("Troll", _troll, true)
	_battle_sheet("Dragon", _dragon, true)
	_battle_sheet("Bat", _bat, false)
	_battle_sheet("Skeleton", _skeleton, false)
	_battle_sheet("Ogre", _ogre, true)
	_battle_sheet("Mimic", _mimic, false)
	_app_icon()
	print("Sprites listos")
	quit()

# --- Hojas ---

func _battle_sheet(file: String, draw: Callable, dead_falls: bool) -> void:
	var sheet := Image.create(F * 4, F * 4, false, Image.FORMAT_RGBA8)
	var rows := {"stand": 4, "attack": 4, "hurt": 2}
	var row := 0
	for anim in rows:
		for i in rows[anim]:
			_new_frame(F)
			draw.call(anim, i)
			_outline()
			sheet.blit_rect(cur, Rect2i(0, 0, F, F), Vector2i(i * F, row * F))
		row += 1
	_new_frame(F)
	draw.call("dead", 0)
	if dead_falls:  # Cae de espaldas: lo de arriba queda a la izquierda.
		cur.rotate_90(COUNTERCLOCKWISE)
		_drop_to_floor()
	_outline()
	sheet.blit_rect(cur, Rect2i(0, 0, F, F), Vector2i(0, 3 * F))
	sheet.save_png(ProjectSettings.globalize_path("res://assets/sprites/%s.png" % file))

func _world_sheet(file: String, draw: Callable) -> void:
	var sheet := Image.create(64, 80, false, Image.FORMAT_RGBA8)
	var dirs := ["n", "e", "s", "w"]
	for i in 4:
		_world_frame(draw, dirs[i], -1)
		sheet.blit_rect(cur, Rect2i(0, 0, 16, 16), Vector2i(i * 16, 0))
		for step in 2:
			_world_frame(draw, dirs[i], step)
			sheet.blit_rect(cur, Rect2i(0, 0, 16, 16), Vector2i(step * 16, 16 + i * 16))
	sheet.save_png(ProjectSettings.globalize_path("res://assets/world/%s.png" % file))

## Oeste es el este en espejo.
func _world_frame(draw: Callable, dir: String, step: int) -> void:
	_new_frame(16)
	draw.call("e" if dir == "w" else dir, step)
	if dir == "w":
		cur.flip_x()
	_outline()

func _new_frame(size: int) -> void:
	cur = Image.create(size, size, false, Image.FORMAT_RGBA8)
	dx = 0
	dy = 0

## Borde oscuro alrededor de todo lo dibujado, como en el resto de sprites.
## Lo semitransparente (estelas) no lleva borde.
func _outline() -> void:
	var src := cur.duplicate()
	var w := cur.get_width()
	for y in w:
		for x in w:
			if src.get_pixel(x, y).a > 0.0:
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = Vector2i(x, y) + d
				if n.x >= 0 and n.y >= 0 and n.x < w and n.y < w and src.get_pixelv(n).a > 0.99:
					cur.set_pixel(x, y, OUTLINE)
					break

func _drop_to_floor() -> void:
	var used := cur.get_used_rect()
	var out := Image.create(F, F, false, Image.FORMAT_RGBA8)
	out.blit_rect(cur, used, Vector2i(used.position.x, F - 1 - used.size.y))
	cur = out

# --- Pinceles ---

func p(x: int, y: int, c: Color) -> void:
	x += dx
	y += dy
	if x >= 0 and y >= 0 and x < cur.get_width() and y < cur.get_height():
		cur.set_pixel(x, y, c)

func rect(x: int, y: int, w: int, h: int, c: Color) -> void:
	for j in h:
		for i in w:
			p(x + i, y + j, c)

## Óvalo relleno. Con y_min / y_max se pinta solo una franja.
func oval(cx: float, cy: float, rx: float, ry: float, c: Color, y_min := -99, y_max := 99) -> void:
	for y in range(floori(cy - ry), ceili(cy + ry) + 1):
		if y < y_min or y > y_max:
			continue
		for x in range(floori(cx - rx), ceili(cx + rx) + 1):
			var u := (x - cx) / rx
			var v := (y - cy) / ry
			if u * u + v * v <= 1.0:
				p(x, y, c)

func line(a: Vector2i, b: Vector2i, c: Color, w := 1) -> void:
	var n := maxi(absi(b.x - a.x), absi(b.y - a.y))
	for s in n + 1:
		var t := 0.0 if n == 0 else float(s) / n
		var x := roundi(lerpf(a.x, b.x, t))
		var y := roundi(lerpf(a.y, b.y, t))
		rect(x - ((w - 1) >> 1), y - ((w - 1) >> 1), w, w, c)

func tri(a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	for y in range(floori(minf(a.y, minf(b.y, c.y))), ceili(maxf(a.y, maxf(b.y, c.y))) + 1):
		for x in range(floori(minf(a.x, minf(b.x, c.x))), ceili(maxf(a.x, maxf(b.x, c.x))) + 1):
			var q := Vector2(x, y)
			var d1 := (q - b).cross(a - b)
			var d2 := (q - c).cross(b - c)
			var d3 := (q - a).cross(c - a)
			var neg := d1 < 0 or d2 < 0 or d3 < 0
			var pos := d1 > 0 or d2 > 0 or d3 > 0
			if not (neg and pos):
				p(x, y, col)

func card(x: int, y: int) -> void:
	rect(x, y, 4, 6, WHITE)
	p(x + 1, y + 2, Color("c0392b"))
	p(x + 2, y + 3, Color("c0392b"))
	p(x + 1, y + 3, Color("c0392b"))

# --- Leonardo: el estratega que lanza cartas ---

const SKIN := Color("c98b5e")
const SKIN_D := Color("a56a43")
const SKIN_L := Color("dda578")
const HAIR := Color("16131a")
const HAIR_L := Color("3a3546")
const SHIRT := Color("eef2f7")
const SHIRT_D := Color("bcc8d8")
const PANTS := Color("2c3348")
const PANTS_D := Color("1e2333")
const SHOE := Color("15151b")
const EYE := Color("2b1a12")
const MOUTH := Color("8a4636")
const INSIDE := Color("5a2020")

func _leonardo(anim: String, i: int) -> void:
	var bob := 0
	var lean := 0
	var eyes := "open"
	var mouth := "smile"
	var hand := Vector2i(29, 35)
	var holds := true          # Abanico de cartas en la mano
	var flying := Vector2i(-99, -99)
	match anim:
		"stand":
			bob = [0, 0, 1, 1][i]
			eyes = "blink" if i == 3 else "open"
			hand = Vector2i(29, 35 + bob)
		"attack":
			lean = [-1, 2, 2, 1][i]
			hand = [Vector2i(13, 21), Vector2i(39, 26), Vector2i(37, 31), Vector2i(31, 34)][i]
			mouth = ["flat", "open", "open", "smile"][i]
			holds = i == 0 or i == 3
			if i == 1:
				flying = Vector2i(41, 22)
			elif i == 2:
				flying = Vector2i(43, 20)
		"hurt":
			lean = -2 + i
			eyes = "hurt"
			mouth = "o"
			hand = Vector2i(30, 23 + i * 2)
		"dead":
			eyes = "closed"
			mouth = "flat"
	var tx := lean >> 1
	# Piernas y zapatos (no se mueven)
	rect(18, 37, 4, 8, PANTS_D)
	rect(23, 37, 4, 8, PANTS)
	rect(17, 45, 5, 2, SHOE)
	rect(23, 45, 6, 2, SHOE)
	p(25, 45, Color("3a3a46"))
	# Brazo de atrás
	rect(14 + tx, 26 + bob, 3, 8, SHIRT_D)
	rect(14 + tx, 34 + bob, 3, 2, SKIN_D)
	# Camisa
	rect(16 + tx, 25 + bob, 12, 12, SHIRT)
	rect(25 + tx, 25 + bob, 3, 12, SHIRT_D)
	for y in range(28, 36, 2):
		p(22 + tx, y + bob, SHIRT_D)
	rect(16 + tx, 36 + bob, 12, 1, Color("3b3944"))
	# Cuello y solapas
	rect(20 + tx, 23 + bob, 5, 3, SKIN_D)
	p(19 + tx, 25 + bob, WHITE)
	p(20 + tx, 26 + bob, SHIRT_D)
	p(25 + tx, 25 + bob, WHITE)
	p(24 + tx, 26 + bob, SHIRT_D)
	# Brazo de adelante (manga larga) y mano. Al tomar impulso queda detrás de la cabeza.
	var arm := func():
		var shoulder := Vector2i(26 + tx, 27 + bob)
		var h := hand + Vector2i(tx, 0)
		line(shoulder, h, SHIRT, 3)
		line(shoulder + Vector2i(1, 1), h + Vector2i(1, 0), SHIRT_D)
		rect(h.x - 1, h.y - 1, 3, 3, SKIN)
		if holds:
			card(h.x + 1, h.y - 6)
			card(h.x + 3, h.y - 5)
			rect(h.x - 1, h.y - 1, 3, 3, SKIN)  # el pulgar va por delante
	var behind := hand.x < 20
	if behind:
		arm.call()
	# Cabeza
	var hx := lean
	var hy := bob
	oval(19 + hx, 13 + hy, 6, 7, HAIR)                 # pelo de atrás
	oval(23 + hx, 15 + hy, 8, 8, SKIN)                 # cara
	rect(16 + hx, 18 + hy, 2, 3, SKIN_D)               # sombra de la mandíbula
	oval(22 + hx, 10 + hy, 9, 5.5, HAIR, -99, 11 + hy)  # pelo de arriba
	oval(25 + hx, 6 + hy, 6, 3, HAIR, -99, 9 + hy)      # copete hacia arriba
	rect(28 + hx, 10 + hy, 3, 1, HAIR)
	line(Vector2i(18 + hx, 6 + hy), Vector2i(26 + hx, 4 + hy), HAIR_L)
	rect(22 + hx, 8 + hy, 3, 1, HAIR_L)
	rect(20 + hx, 12 + hy, 2, 3, HAIR)                 # patilla
	rect(18 + hx, 14 + hy, 2, 3, SKIN_D)               # oreja
	p(27 + hx, 18 + hy, SKIN_L)
	p(32 + hx, 16 + hy, SKIN)                          # nariz
	p(32 + hx, 17 + hy, SKIN_D)
	# Cejas gruesas
	rect(23 + hx, 12 + hy, 3, 1, HAIR)
	rect(27 + hx, 12 + hy, 3, 1, HAIR)
	if eyes == "hurt":
		p(23 + hx, 13 + hy, HAIR)
		p(29 + hx, 13 + hy, HAIR)
	# Ojos
	match eyes:
		"open":
			p(24 + hx, 14 + hy, WHITE)
			rect(25 + hx, 14 + hy, 1, 2, EYE)
			p(28 + hx, 14 + hy, WHITE)
			rect(29 + hx, 14 + hy, 1, 2, EYE)
		"blink", "closed":
			rect(24 + hx, 15 + hy, 2, 1, EYE)
			rect(28 + hx, 15 + hy, 2, 1, EYE)
		"hurt":
			for e in [24, 28]:
				p(e + hx, 14 + hy, EYE)
				p(e + 1 + hx, 15 + hy, EYE)
				p(e + hx, 16 + hy, EYE)
	# Boca
	match mouth:
		"smile":
			rect(26 + hx, 20 + hy, 3, 1, MOUTH)
			p(29 + hx, 19 + hy, MOUTH)
		"flat":
			rect(26 + hx, 20 + hy, 3, 1, MOUTH)
		"open":
			rect(26 + hx, 19 + hy, 3, 3, INSIDE)
			rect(26 + hx, 19 + hy, 3, 1, WHITE)
		"o":
			rect(27 + hx, 19 + hy, 2, 2, INSIDE)
	if not behind:
		arm.call()
	if flying.x > 0:  # Carta lanzada con estela
		rect(flying.x, flying.y, 6, 4, WHITE)
		p(flying.x + 2, flying.y + 1, Color("c0392b"))
		p(flying.x + 3, flying.y + 2, Color("c0392b"))
		for s in 3:
			rect(flying.x - 4 - s * 4, flying.y + 1 + (s & 1), 3, 1, Color(1, 1, 1, 0.6 - s * 0.15))

# --- Cachanqui: perrita blanca con manchas crema y arnés azul ---

const FUR := Color("f7f4ee")
const FUR_D := Color("d9d1c2")
const TAN := Color("e3b979")
const TAN_L := Color("eccb95")
const HARN := Color("3d91aa")
const HARN_D := Color("2c6f84")
const NOSE := Color("141216")
const PINK := Color("eea2a8")
const TONGUE := Color("e8687e")
const STAIN := Color("b5a597")

func _cachanqui(anim: String, i: int) -> void:
	var by := 0           # cuerpo arriba/abajo
	var hdx := 0          # cabeza adelante
	var hdy := 0          # cabeza abajo
	var legs := "stand"
	var tail := i % 2
	var mouth := "closed"
	var eyes := "open"
	var ears := "up"
	var gx := 0
	var gy := 0
	match anim:
		"stand":
			by = [0, 0, 1, 1][i]
			mouth = "pant" if i >= 2 else "closed"
			eyes = "blink" if i == 1 else "open"
			if i == 2:
				ears = "relaxed"
		"attack":
			legs = ["crouch", "leap", "leap", "stand"][i]
			by = [2, 0, 0, 1][i]
			hdy = [2, 0, 0, 0][i]
			hdx = [0, 1, 2, 0][i]
			gx = [-1, 2, 3, 2][i]
			gy = [0, -7, -4, 0][i]
			tail = 2
			ears = "back" if i < 3 else "up"
			mouth = ["closed", "bite", "bite", "pant"][i]
		"hurt":
			gx = -2 + i
			ears = "back"
			eyes = "hurt"
			tail = 3
		"dead":  # Se echa a dormir
			legs = "fold"
			by = 6
			hdy = 3
			eyes = "closed"
			ears = "relaxed"
			tail = 3
	dx = gx - 2
	dy = gy
	# Cola
	var base := Vector2i(9, 31 + by)
	var tails := [
		[Vector2i(5, 26 + by), Vector2i(7, 22 + by)],
		[Vector2i(4, 28 + by), Vector2i(3, 24 + by)],
		[Vector2i(7, 24 + by), Vector2i(9, 20 + by)],
		[Vector2i(4, 35 + by), Vector2i(3, 39 + by)],
	]
	var t: Array = tails[tail]
	line(base, t[0], FUR, 2)
	line(t[0], t[1], FUR, 2)
	p(t[1].x, t[1].y, TAN_L)
	# Patas de atrás (lejanas, más oscuras)
	match legs:
		"stand":
			rect(13, 38, 3, 8, FUR_D)
			rect(28, 38, 3, 8, FUR_D)
		"crouch":
			rect(13, 41, 3, 5, FUR_D)
			rect(28, 41, 3, 5, FUR_D)
		"leap":
			line(Vector2i(14, 38), Vector2i(8, 43), FUR_D, 3)
			line(Vector2i(28, 37), Vector2i(34, 41), FUR_D, 3)
	# Cuerpo
	oval(19, 34 + by, 11, 6, FUR)
	oval(19, 34 + by, 11, 6, FUR_D, 38 + by)
	oval(12, 36 + by, 5, 4, FUR)                       # muslo
	oval(16, 31 + by, 7, 2.5, TAN)                     # manchas crema del lomo
	oval(23, 31 + by, 3, 2, TAN_L)
	# Arnés
	rect(24, 29 + by, 4, 11, HARN)
	rect(27, 29 + by, 1, 11, HARN_D)
	rect(18, 29 + by, 6, 2, HARN)
	p(21, 29 + by, Color("e0c060"))
	# Patas de adelante (cercanas)
	match legs:
		"stand":
			rect(9, 38, 3, 8, FUR)
			rect(24, 38, 3, 8, FUR)
			p(11, 45, FUR_D)
			p(26, 45, FUR_D)
		"crouch":
			rect(9, 41, 3, 5, FUR)
			rect(24, 41, 3, 5, FUR)
		"leap":
			line(Vector2i(10, 38), Vector2i(4, 42), FUR, 3)
			line(Vector2i(25, 38), Vector2i(32, 43), FUR, 3)
		"fold":
			rect(28, 44, 7, 2, FUR)
			p(34, 45, FUR_D)
	# Cuello
	oval(29, 30 + by, 4, 5, FUR)
	rect(26, 30 + by, 3, 2, HARN)
	# Cabeza
	var hx := 33 + hdx
	var hy := 24 + hdy + by
	match ears:
		"up":  # la oreja de atrás tiene la punta doblada, como en las fotos
			tri(Vector2(hx + 1, hy - 4), Vector2(hx + 5, hy - 4), Vector2(hx + 5, hy - 12), FUR_D)
			p(hx + 6, hy - 11, FUR_D)
			p(hx + 7, hy - 10, TAN_L)
			tri(Vector2(hx - 4, hy - 4), Vector2(hx + 1, hy - 4), Vector2(hx - 2, hy - 12), FUR)
			tri(Vector2(hx - 3, hy - 5), Vector2(hx, hy - 5), Vector2(hx - 2, hy - 10), PINK)
			p(hx - 2, hy - 12, TAN_L)
		"relaxed":
			tri(Vector2(hx + 1, hy - 4), Vector2(hx + 5, hy - 4), Vector2(hx + 3, hy - 11), FUR_D)
			tri(Vector2(hx - 4, hy - 4), Vector2(hx + 1, hy - 4), Vector2(hx - 5, hy - 11), FUR)
			tri(Vector2(hx - 3, hy - 5), Vector2(hx, hy - 5), Vector2(hx - 4, hy - 9), PINK)
		"back":
			tri(Vector2(hx - 2, hy - 4), Vector2(hx + 2, hy - 4), Vector2(hx - 6, hy - 9), FUR_D)
			tri(Vector2(hx - 5, hy - 3), Vector2(hx, hy - 4), Vector2(hx - 10, hy - 7), FUR)
			tri(Vector2(hx - 4, hy - 4), Vector2(hx - 1, hy - 4), Vector2(hx - 8, hy - 6), PINK)
	oval(hx, hy, 6.5, 5.5, FUR)
	p(hx - 1, hy - 6, FUR)                              # pelito parado
	p(hx + 2, hy - 6, FUR)
	oval(hx + 6, hy + 2, 4, 3, FUR)                     # hocico
	p(hx + 5, hy + 5, FUR)                              # barbita
	p(hx + 7, hy + 5, FUR)
	p(hx + 6, hy + 6, FUR_D)
	rect(hx + 9, hy, 2, 2, NOSE)
	p(hx + 9, hy, Color("4a4a52"))
	# Ojo
	match eyes:
		"open":
			rect(hx + 2, hy - 2, 2, 2, NOSE)
			p(hx + 2, hy - 2, WHITE)
			p(hx + 2, hy, STAIN)
			p(hx + 3, hy + 1, STAIN)
			rect(hx + 1, hy - 4, 2, 1, FUR_D)
		"blink":
			rect(hx + 2, hy - 1, 2, 1, NOSE)
		"hurt":
			p(hx + 2, hy - 2, NOSE)
			p(hx + 3, hy - 1, NOSE)
			p(hx + 2, hy, NOSE)
		"closed":
			p(hx + 1, hy - 1, NOSE)
			rect(hx + 2, hy, 2, 1, NOSE)
			p(hx + 4, hy - 1, NOSE)
	# Boca
	match mouth:
		"closed":
			rect(hx + 6, hy + 4, 3, 1, Color("6b5a55"))
		"pant":
			rect(hx + 6, hy + 4, 4, 1, Color("6b5a55"))
			rect(hx + 7, hy + 5, 2, 3, TONGUE)
			p(hx + 7, hy + 7, Color("c94f66"))
		"bite":
			rect(hx + 6, hy + 3, 5, 3, Color("5a2530"))
			p(hx + 7, hy + 3, WHITE)
			p(hx + 9, hy + 3, WHITE)
			p(hx + 8, hy + 5, WHITE)
			p(hx + 7, hy + 5, TONGUE)
	if anim == "attack" and i == 2:  # rayitas del mordisco
		for s in 3:
			p(hx + 13, hy - 1 + s * 3, Color(1, 1, 1, 0.8))
			p(hx + 14, hy - 2 + s * 3, Color(1, 1, 1, 0.5))

# --- Tung Tung Tung Sahur: tronco de madera con su bate ---

const WOOD := Color("a56f3d")
const WOOD_D := Color("7c5029")
const WOOD_L := Color("c48c52")
const RING := Color("d8ad72")
const GRAIN := Color("8a5a2f")
const STICK := Color("6a4424")
const BAT := Color("cf9e63")
const BAT_D := Color("9c6c3a")
const SPARK := Color("ffe066")

func _tung(anim: String, i: int) -> void:
	var b := 0
	var l := 0
	var eyes := "open"
	var mouth := "flat"
	var hand := Vector2i(31, 31)
	var angle := 75.0
	var spark := false
	match anim:
		"stand":  # golpecitos con el bate: tun, tun, tun
			b = [0, 1, 0, 1][i]
			angle = [75.0, 58.0, 75.0, 58.0][i]
			hand = Vector2i(31, 31 - b)
			eyes = "blink" if i == 3 else "open"
		"attack":
			l = [-1, 0, 2, 1][i]
			hand = [Vector2i(27, 14), Vector2i(32, 12), Vector2i(31, 28), Vector2i(32, 30)][i]
			angle = [-120.0, -60.0, 35.0, 60.0][i]
			eyes = "angry" if i < 3 else "open"
			mouth = "open" if i == 1 or i == 2 else "flat"
			spark = i == 2
		"hurt":
			l = -2 + i
			eyes = "hurt"
			mouth = "o"
			hand = Vector2i(30, 30)
			angle = 85.0
		"dead":
			eyes = "x"
			mouth = "o"
	# Piernas de palito
	rect(18, 40, 2, 6, STICK)
	rect(24, 40, 2, 6, STICK)
	rect(18, 45, 4, 2, STICK)
	rect(24, 45, 4, 2, STICK)
	# Brazo de atrás
	line(Vector2i(16 + l, 26 + b), Vector2i(12 + l, 34 + b), STICK, 2)
	# Tronco
	var top := 8 + b
	var h := 41 - top
	rect(15 + l, top, 15, h, WOOD)
	rect(27 + l, top, 3, h, WOOD_D)
	rect(15 + l, top, 2, h, WOOD_L)
	line(Vector2i(18 + l, 12 + b), Vector2i(18 + l, 16 + b), GRAIN)
	line(Vector2i(17 + l, 26 + b), Vector2i(17 + l, 31 + b), GRAIN)
	line(Vector2i(26 + l, 29 + b), Vector2i(26 + l, 37 + b), GRAIN)
	oval(20 + l, 35 + b, 1, 1.5, WOOD_D)
	oval(22 + l, top, 7.5, 2.5, RING)                    # corte de arriba con anillos
	oval(22 + l, top, 4, 1.2, WOOD_L)
	p(22 + l, top, WOOD_D)
	# Ojos grandes mirando al enemigo
	var ey := 15 + b
	match eyes:
		"open", "angry":
			oval(19.5 + l, ey + 0.5, 2, 2, WHITE)
			oval(24.5 + l, ey + 0.5, 2, 2, WHITE)
			rect(20 + l, ey, 2, 2, NOSE)
			rect(25 + l, ey, 2, 2, NOSE)
			if eyes == "angry":
				line(Vector2i(17 + l, ey - 3), Vector2i(21 + l, ey - 2), DARK)
				line(Vector2i(23 + l, ey - 2), Vector2i(27 + l, ey - 3), DARK)
		"blink":
			rect(18 + l, ey + 1, 4, 1, DARK)
			rect(23 + l, ey + 1, 4, 1, DARK)
		"hurt":
			for e in [18, 23]:
				line(Vector2i(e + l, ey - 1), Vector2i(e + 3 + l, ey + 1), DARK)
				line(Vector2i(e + 3 + l, ey + 1), Vector2i(e + l, ey + 3), DARK)
		"x":
			for e in [18, 23]:
				line(Vector2i(e + l, ey - 1), Vector2i(e + 3 + l, ey + 2), DARK)
				line(Vector2i(e + 3 + l, ey - 1), Vector2i(e + l, ey + 2), DARK)
	rect(24 + l, 19 + b, 2, 2, WOOD_D)                   # nariz
	p(24 + l, 19 + b, WOOD_L)
	match mouth:
		"flat":
			rect(19 + l, 23 + b, 7, 1, DARK)
		"open":  # gritando ¡TUNG!
			rect(19 + l, 22 + b, 7, 4, Color("3a1810"))
			rect(20 + l, 22 + b, 5, 1, WHITE)
			rect(21 + l, 24 + b, 3, 1, Color("b04a3a"))
		"o":
			rect(21 + l, 22 + b, 3, 3, Color("3a1810"))
	# Brazo de adelante y bate
	var hnd := hand + Vector2i(l, 0)
	line(Vector2i(28 + l, 25 + b), hnd, STICK, 2)
	var dir := Vector2.from_angle(deg_to_rad(angle))
	for s in 16:
		var w := 2 if s < 5 else (3 if s < 10 else 4)
		var q := Vector2(hnd) + dir * s
		rect(roundi(q.x) - ((w - 1) >> 1), roundi(q.y) - ((w - 1) >> 1), w, w, BAT if s < 14 else BAT_D)
	var knob := Vector2(hnd) - dir * 2
	rect(roundi(knob.x), roundi(knob.y), 2, 2, BAT_D)
	rect(hnd.x - 1, hnd.y - 1, 3, 3, STICK)
	if spark:
		var tip := Vector2(hnd) + dir * 16
		var c := Vector2i(roundi(tip.x), roundi(tip.y))
		for s in [Vector2i(0, -3), Vector2i(0, 3), Vector2i(-3, 0), Vector2i(3, 0)]:
			line(c + s / 3, c + s, SPARK)
		p(c.x, c.y, WHITE)
		p(c.x + 2, c.y - 2, WHITE)
		p(c.x - 2, c.y + 2, SPARK)

# --- Mapa (16x16): mismo estilo, versión chiquita ---

func _legs(step: int, a: int, b: int, y: int, color: Color) -> void:
	# step -1: quieto; 0 y 1: una pierna adelante y la otra atrás
	rect(a, y, 2, 3 if step != 0 else 2, color)
	rect(b, y, 2, 3 if step != 1 else 2, color)

func _w_leonardo(dir: String, step: int) -> void:
	match dir:
		"s":
			rect(5, 1, 6, 3, HAIR)
			p(4, 2, HAIR)
			p(11, 2, HAIR)
			rect(5, 4, 6, 4, SKIN)
			rect(5, 4, 6, 1, HAIR)
			p(6, 5, EYE)
			p(9, 5, EYE)
			p(7, 7, MOUTH)
			p(8, 7, MOUTH)
		"n":
			rect(5, 1, 6, 6, HAIR)
			p(4, 2, HAIR)
			p(11, 2, HAIR)
			rect(6, 7, 4, 1, SKIN_D)
		"e":
			rect(5, 1, 6, 3, HAIR)
			rect(5, 4, 2, 3, HAIR)
			rect(7, 4, 4, 4, SKIN)
			p(11, 5, SKIN)
			p(9, 5, EYE)
			p(9, 7, MOUTH)
	rect(4, 8, 8, 4, SHIRT)
	rect(10, 8, 2, 4, SHIRT_D)
	if dir == "e":
		var swing := 0 if step < 0 else (1 if step == 0 else -1)
		rect(7 + swing, 8, 2, 3, SHIRT_D)
		p(7 + swing, 11, SKIN)
		rect(5, 12, 6, 1, PANTS)
		if step >= 0:
			_legs(step, 5, 9, 13, PANTS)
		else:
			rect(6, 12, 4, 3, PANTS)
	else:
		p(3, 9, SHIRT)
		p(3, 10, SHIRT)
		p(3, 11, SKIN)
		p(12, 9, SHIRT_D)
		p(12, 10, SHIRT_D)
		p(12, 11, SKIN)
		rect(5, 12, 6, 1, PANTS)
		_legs(step, 5, 9, 13, PANTS)
	if dir == "s":
		p(7, 9, SHIRT_D)
		p(7, 10, SHIRT_D)

func _w_cachanqui(dir: String, step: int) -> void:
	match dir:
		"e":
			p(2, 8, FUR)
			p(1, 7, FUR)
			oval(7, 10, 5, 2.5, FUR)
			rect(4, 8, 4, 1, TAN)
			rect(9, 8, 1, 4, HARN)
			var up := [0, 0] if step < 0 else ([1, 0] if step == 0 else [0, 1])
			for x in [3, 9]:
				rect(x, 12, 1, 3 - up[0], FUR_D)
			for x in [5, 11]:
				rect(x, 12, 1, 3 - up[1], FUR)
			oval(11, 7, 2.5, 2.5, FUR)
			p(10, 4, FUR)
			p(10, 3, FUR)
			p(12, 4, FUR_D)
			p(12, 3, FUR_D)
			p(13, 2, FUR_D)
			p(14, 8, FUR)
			p(14, 7, NOSE)
			p(12, 6, NOSE)
		"s":
			rect(6, 10, 5, 3, FUR)
			rect(6, 10, 5, 1, HARN)
			oval(8, 7, 3, 2.5, FUR)
			tri(Vector2(5, 5), Vector2(7, 5), Vector2(5, 2), FUR)
			tri(Vector2(9, 5), Vector2(11, 5), Vector2(11, 2), FUR_D)
			p(7, 7, NOSE)
			p(9, 7, NOSE)
			p(8, 9, NOSE)
			_legs(step, 6, 9, 12, FUR)
		"n":
			rect(5, 8, 6, 5, FUR)
			rect(6, 9, 4, 2, TAN)
			rect(5, 8, 6, 1, HARN)
			oval(8, 6, 3, 2.5, FUR)
			tri(Vector2(5, 5), Vector2(7, 5), Vector2(5, 2), FUR)
			tri(Vector2(9, 5), Vector2(11, 5), Vector2(11, 2), FUR_D)
			p(8, 13, FUR)
			p(9, 13, FUR)
			_legs(step, 5, 9, 12, FUR_D)

func _w_tung(dir: String, step: int) -> void:
	_legs(step, 5, 9, 12, STICK)
	rect(5, 2, 6, 11, WOOD)
	rect(10, 2, 1, 11, WOOD_D)
	rect(5, 2, 1, 11, WOOD_L)
	rect(5, 1, 6, 1, RING)
	match dir:
		"s":
			rect(5, 4, 2, 2, WHITE)
			rect(8, 4, 2, 2, WHITE)
			p(6, 5, NOSE)
			p(9, 5, NOSE)
			rect(6, 8, 4, 1, DARK)
			rect(12, 3, 2, 8, BAT)
			rect(12, 9, 2, 2, STICK)
		"e":
			rect(7, 4, 2, 2, WHITE)
			rect(9, 4, 2, 2, WHITE)
			p(8, 5, NOSE)
			p(10, 5, NOSE)
			rect(8, 8, 3, 1, DARK)
			line(Vector2i(11, 10), Vector2i(14, 4), BAT, 2)
			rect(11, 9, 2, 2, STICK)
		"n":
			rect(7, 5, 1, 3, GRAIN)
			rect(2, 3, 2, 8, BAT)
			rect(2, 9, 2, 2, STICK)

# --- Íconos de consumibles (16x16) ---

func _item_icons() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/items"))
	for id in ["potion", "lupa", "trap", "shield", "elixir", "smoke", "joker", "shuffle", "rune_fire", "rune_ice", "rune_gold", "rune_bolt"]:
		_new_frame(16)
		call("_icon_" + id)
		_outline()
		cur.save_png(ProjectSettings.globalize_path("res://assets/items/%s.png" % id))

func _icon_potion() -> void:
	oval(8, 10, 4.5, 4.5, Color("d6354a"))
	oval(8, 11.5, 3.5, 2.5, Color("a82536"))
	rect(7, 3, 3, 3, Color("e8e2d8"))
	rect(7, 2, 3, 1, Color("8a5a2f"))
	p(6, 8, WHITE)
	p(6, 9, Color("f08090"))

func _icon_lupa() -> void:
	line(Vector2i(10, 10), Vector2i(14, 14), Color("7c5029"), 2)
	oval(6.5, 6.5, 5, 5, Color("3a3a46"))
	oval(6.5, 6.5, 3.5, 3.5, Color("9fd3ff"))
	p(5, 4, WHITE)
	p(4, 5, WHITE)

func _icon_trap() -> void:
	rect(4, 1, 9, 13, WHITE)
	rect(5, 2, 7, 11, Color("f3dede"))
	rect(7, 3, 3, 6, Color("c0392b"))
	rect(7, 10, 3, 2, Color("c0392b"))

func _icon_shield() -> void:
	rect(3, 2, 11, 7, Color("3d6fd1"))
	tri(Vector2(3, 8), Vector2(13, 8), Vector2(8, 15), Color("3d6fd1"))
	rect(8, 2, 6, 7, Color("2f58ab"))
	tri(Vector2(8, 8), Vector2(13, 8), Vector2(8, 15), Color("2f58ab"))
	rect(7, 4, 3, 7, Color("f2c94c"))
	rect(5, 6, 7, 2, Color("f2c94c"))

func _icon_elixir() -> void:
	tri(Vector2(2, 14), Vector2(14, 14), Vector2(8, 4), Color("4aa3ff"))
	rect(7, 1, 3, 5, Color("cfe6ff"))
	rect(3, 11, 11, 3, Color("2f6fd6"))
	p(6, 10, WHITE)
	p(9, 8, WHITE)
	p(10, 12, Color("9fd3ff"))

func _icon_smoke() -> void:
	oval(7, 10, 5, 5, Color("2c2c34"))
	p(5, 8, Color("6b6b78"))
	p(5, 9, Color("6b6b78"))
	line(Vector2i(10, 6), Vector2i(12, 3), Color("8a5a2f"))
	p(13, 2, SPARK)
	p(14, 1, Color("ff9a3c"))
	p(12, 1, SPARK)

func _icon_joker() -> void:
	rect(3, 1, 10, 14, Color("f5eefa"))
	var star := Color("f2c94c")
	tri(Vector2(8, 3), Vector2(5, 11), Vector2(11, 11), star)
	tri(Vector2(4, 6), Vector2(12, 6), Vector2(8, 13), star)
	p(8, 7, Color("8a3fa8"))
	p(8, 8, Color("8a3fa8"))

func _icon_shuffle() -> void:
	rect(2, 4, 7, 10, Color("3a62b8"))
	rect(7, 2, 7, 10, WHITE)
	rect(9, 5, 3, 3, Color("c0392b"))
	line(Vector2i(3, 2), Vector2i(6, 1), Color("3fbf6a"))
	p(6, 0, Color("3fbf6a"))
	line(Vector2i(10, 14), Vector2i(13, 13), Color("3fbf6a"))
	p(13, 14, Color("3fbf6a"))

# --- Runas (consumibles que encantan cartas) ---

func _rune_stone() -> void:
	oval(8, 8, 6.5, 7, Color("6b6f7a"))
	oval(8, 8, 5, 5.5, Color("858a96"))
	p(4, 4, Color("a3a8b3"))

func _icon_rune_fire() -> void:
	_rune_stone()
	tri(Vector2(8, 2), Vector2(4, 12), Vector2(12, 12), Color("ff6a2a"))
	tri(Vector2(8, 6), Vector2(6, 12), Vector2(10, 12), Color("ffd34a"))

func _icon_rune_ice() -> void:
	_rune_stone()
	var c := Color("bff0ff")
	line(Vector2i(8, 3), Vector2i(8, 13), c)
	line(Vector2i(4, 5), Vector2i(12, 11), c)
	line(Vector2i(12, 5), Vector2i(4, 11), c)
	p(8, 8, WHITE)

func _icon_rune_gold() -> void:
	_rune_stone()
	oval(8, 8, 4, 4, Color("ffd34a"))
	oval(8, 8, 2.5, 2.5, Color("e0a82a"))
	p(7, 6, WHITE)

func _icon_rune_bolt() -> void:
	_rune_stone()
	var c := Color("fff26a")
	line(Vector2i(10, 2), Vector2i(6, 8), c, 2)
	line(Vector2i(6, 8), Vector2i(10, 8), c, 2)
	line(Vector2i(10, 8), Vector2i(6, 14), c, 2)

# --- Reliquias (16x16) ---

func _relic_icons() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/relics"))
	for id in ["trebol", "escudo", "bolsa", "dado", "vampiro", "guante", "corazon", "reloj", "herradura", "ojo"]:
		_new_frame(16)
		call("_relic_" + id)
		_outline()
		cur.save_png(ProjectSettings.globalize_path("res://assets/relics/%s.png" % id))

func _relic_trebol() -> void:
	var g := Color("3fa34d")
	line(Vector2i(8, 9), Vector2i(10, 15), Color("2c7a37"), 2)
	oval(8, 4.5, 3, 3, g)
	oval(4.5, 8, 3, 3, g)
	oval(11.5, 8, 3, 3, g)
	oval(8, 8, 2, 2, Color("56c466"))
	p(7, 3, Color("8fe39a"))

func _relic_escudo() -> void:
	oval(8, 8, 7, 7, Color("e0b23c"))
	oval(8, 8, 5.5, 5.5, Color("3a62b8"))
	oval(8, 8, 2, 2, Color("e0b23c"))
	p(5, 5, Color("7d9be0"))

func _relic_bolsa() -> void:
	oval(8, 10, 6, 5, Color("9c6a3a"))
	oval(8, 11, 4.5, 3.5, Color("b8814a"))
	rect(6, 3, 5, 3, Color("9c6a3a"))
	rect(6, 5, 5, 1, Color("5a3a1c"))
	oval(8, 11, 2, 2, Color("ffd34a"))

func _relic_dado() -> void:
	rect(2, 2, 12, 12, Color("f0f0f5"))
	rect(10, 2, 4, 12, Color("c8c8d4"))
	rect(2, 11, 12, 3, Color("c8c8d4"))
	var pip := Color("c0392b")
	for c in [Vector2i(4, 4), Vector2i(7, 7), Vector2i(10, 10), Vector2i(10, 4), Vector2i(4, 10)]:
		rect(c.x, c.y, 2, 2, pip)

func _relic_vampiro() -> void:
	tri(Vector2(2, 2), Vector2(7, 2), Vector2(4.5, 13), WHITE)
	tri(Vector2(9, 2), Vector2(14, 2), Vector2(11.5, 13), WHITE)
	rect(2, 1, 12, 2, Color("9c1f3a"))
	oval(11.5, 14, 1.5, 1.5, Color("d62a4a"))

func _relic_guante() -> void:
	var m := Color("8a90a0")
	rect(3, 6, 10, 7, m)
	rect(3, 3, 2, 4, m)
	rect(6, 2, 2, 5, m)
	rect(9, 2, 2, 5, m)
	rect(12, 4, 2, 4, m)
	rect(4, 12, 8, 3, Color("5a5f6b"))
	rect(4, 7, 8, 1, Color("b8bdc8"))

func _relic_corazon() -> void:
	var r := Color("d6354a")
	oval(5, 6, 3.5, 3.5, r)
	oval(11, 6, 3.5, 3.5, r)
	tri(Vector2(1.5, 7), Vector2(14.5, 7), Vector2(8, 14), r)
	p(4, 4, Color("ff9aa8"))
	rect(7, 1, 2, 3, Color("7c5029"))

func _relic_reloj() -> void:
	var f := Color("b07a2a")
	rect(3, 1, 10, 2, f)
	rect(3, 13, 10, 2, f)
	tri(Vector2(4, 3), Vector2(12, 3), Vector2(8, 8), Color("d8eef8"))
	tri(Vector2(4, 13), Vector2(12, 13), Vector2(8, 8), Color("d8eef8"))
	tri(Vector2(6, 4), Vector2(10, 4), Vector2(8, 7), Color("f2c94c"))
	tri(Vector2(5, 13), Vector2(11, 13), Vector2(8, 10), Color("f2c94c"))

func _relic_herradura() -> void:
	oval(8, 7, 6, 6, Color("a0a7b4"))
	oval(8, 7, 3, 3, Color(0, 0, 0, 0))
	for y in range(7, 14):
		for x in range(5, 12):
			cur.set_pixel(x, y, Color(0, 0, 0, 0))
	rect(2, 7, 3, 7, Color("a0a7b4"))
	rect(11, 7, 3, 7, Color("a0a7b4"))
	p(3, 9, Color("5a5f6b"))
	p(12, 9, Color("5a5f6b"))
	p(4, 3, WHITE)

func _relic_ojo() -> void:
	oval(8, 8, 7, 4.5, WHITE)
	oval(8, 8, 3.5, 3.5, Color("6a3fb0"))
	oval(8, 8, 1.5, 1.5, Color("1b1420"))
	p(7, 6, WHITE)

# --- Cofre del mapa (16x16: cerrado y abierto) ---

func _chest_sheet() -> void:
	var sheet := Image.create(32, 16, false, Image.FORMAT_RGBA8)
	for open in 2:
		_new_frame(16)
		_chest(open == 1)
		_outline()
		sheet.blit_rect(cur, Rect2i(0, 0, 16, 16), Vector2i(open * 16, 0))
	sheet.save_png(ProjectSettings.globalize_path("res://assets/world/Chest.png"))

func _chest(open: bool) -> void:
	var w := Color("a56f3d")
	var wd := Color("7c5029")
	var m := Color("e0b23c")
	rect(2, 8, 12, 7, w)
	rect(2, 13, 12, 2, wd)
	if open:
		rect(3, 0, 10, 4, wd)
		rect(3, 0, 10, 1, m)
		rect(4, 1, 8, 2, Color("3a2410"))
		rect(2, 5, 12, 4, Color("3a2410"))
		rect(3, 6, 10, 2, Color("ffd34a"))
		p(4, 5, Color("fff3b0"))
		p(7, 5, Color("ffe98a"))
		p(10, 5, Color("fff3b0"))
		p(6, 7, Color("e0a82a"))
		p(11, 7, Color("e0a82a"))
	else:
		rect(2, 4, 12, 4, Color("c48c52"))
		rect(2, 7, 12, 1, m)
		rect(7, 6, 2, 4, m)
		p(7, 8, Color("3a2410"))
	rect(2, 8, 1, 7, m)
	rect(13, 8, 1, 7, m)

# --- Monstruos (48x48, miran a la derecha) ---
# Estilo caricatura, igual que los héroes: colores planos, una sola sombra,
# ojos grandes con pupila y bocas simples.

const PUPIL := Color("141216")
const GUM := Color("3a1810")

## Dos ojos grandes. x: centro del ojo izquierdo; gap: distancia al derecho.
## mood: open, angry, blink, hurt, x.
func _eyes(x: int, y: int, mood: String, gap := 5) -> void:
	for e in [x, x + gap]:
		match mood:
			"x":
				line(Vector2i(e - 1, y - 1), Vector2i(e + 2, y + 2), DARK)
				line(Vector2i(e + 2, y - 1), Vector2i(e - 1, y + 2), DARK)
			"hurt":
				line(Vector2i(e - 1, y - 1), Vector2i(e + 2, y + 1), DARK)
				line(Vector2i(e + 2, y + 1), Vector2i(e - 1, y + 3), DARK)
			"blink":
				rect(e - 1, y + 1, 4, 1, DARK)
			_:
				oval(e + 0.5, y + 0.5, 2, 2, WHITE)
				rect(e + 1, y, 2, 2, PUPIL)
	if mood == "angry":
		line(Vector2i(x - 2, y - 3), Vector2i(x + 2, y - 2), DARK)
		line(Vector2i(x + gap - 1, y - 2), Vector2i(x + gap + 3, y - 3), DARK)

## Boca: smile, flat, frown, open (gritando) u o (sorpresa). x: borde izquierdo.
func _mouth(x: int, y: int, kind: String, w := 5) -> void:
	match kind:
		"smile":
			rect(x + 1, y + 1, w - 2, 1, DARK)
			p(x, y, DARK)
			p(x + w - 1, y, DARK)
		"frown":
			rect(x + 1, y, w - 2, 1, DARK)
			p(x, y + 1, DARK)
			p(x + w - 1, y + 1, DARK)
		"open":
			rect(x, y, w, 3, GUM)
			rect(x + 1, y, w - 2, 1, WHITE)
		"o":
			rect(x + w / 2 - 1, y, 3, 3, GUM)
		_:
			rect(x, y, w, 1, DARK)

## Cara según la animación: enojado al atacar, dolido al recibir, X al morir
## y un parpadeo en el último cuadro de quieto.
func _mood(anim: String, i: int, calm := "open") -> String:
	match anim:
		"attack": return "angry"
		"hurt": return "hurt"
		"dead": return "x"
	return "blink" if i == 3 else calm

## Polvo o chispas de un golpe fuerte alrededor de `c`.
func _bang(c: Vector2i) -> void:
	for s in [Vector2i(0, -4), Vector2i(4, -2), Vector2i(4, 2), Vector2i(-4, -2)]:
		line(c + s / 2, c + s, SPARK)
	p(c.x, c.y, WHITE)

# Slime: una gotita verde que salta.
const SLIME := Color("6fd46b")
const SLIME_D := Color("3f9a4f")
const SLIME_L := Color("d4f8c4")

func _slime(anim: String, i: int) -> void:
	var cx := 24.0
	var w := 14.0
	var h := 18.0
	var lift := 0
	var mouth := "smile"
	match anim:
		"stand":
			w = [14.0, 15.0, 14.0, 13.0][i]
			h = [18.0, 17.0, 18.0, 19.0][i]
		"attack":
			cx += [0.0, 2.0, 8.0, 3.0][i]
			lift = [0, 9, 3, 0][i]
			w = [16.0, 12.0, 13.0, 15.0][i]
			h = [15.0, 21.0, 20.0, 16.0][i]
			mouth = "open" if i == 1 or i == 2 else "frown"
		"hurt":
			cx -= 2
			w = 17.0
			h = 14.0
			mouth = "o"
		"dead":
			w = 18.0
			h = 7.0
			mouth = ""
	var base := 46 - lift
	oval(cx, base, w, h, SLIME_D, -99, base)
	oval(cx - 1, base - 1, w - 1.5, h - 1.5, SLIME, -99, base - 1)
	oval(cx - w * 0.45, base - h * 0.7, 2, 1.5, SLIME_L)
	var ex := int(cx) - 1
	var ey := base - int(h * 0.6)
	_eyes(ex, ey, _mood(anim, i), 6)
	if mouth != "":
		_mouth(ex, ey + 5, mouth, 7)

# Gólem: un bloque de piedra con musgo y un puño enorme.
const STONE := Color("a7acb4")
const STONE_D := Color("737a85")
const STONE_L := Color("cfd3d8")
const MOSS := Color("74b84e")

func _golem(anim: String, i: int) -> void:
	dy = [0, 1, 1, 0][i] if anim == "stand" else 0
	dx = -2 if anim == "hurt" else 0
	var hand := Vector2i(37, 35)
	if anim == "attack":
		dx = [-1, 0, 2, 1][i]
		hand = [Vector2i(33, 27), Vector2i(30, 22), Vector2i(41, 27), Vector2i(39, 31)][i]
	# Brazo y puño de atrás
	rect(8, 22, 5, 10, STONE_D)
	oval(10, 34, 4, 3.5, STONE_D)
	# Piernas
	rect(15, 38, 7, 8, STONE_D)
	rect(26, 38, 7, 8, STONE_D)
	# Cuerpo: un solo bloque, la cabeza es el mismo cuerpo
	rect(12, 14, 24, 26, STONE_D)
	rect(12, 14, 22, 24, STONE)
	rect(14, 17, 4, 2, STONE_L)
	line(Vector2i(15, 33), Vector2i(18, 30), STONE_D)
	line(Vector2i(18, 30), Vector2i(20, 32), STONE_D)
	line(Vector2i(31, 31), Vector2i(32, 34), STONE_D)
	# Musgo arriba
	rect(12, 12, 24, 3, MOSS)
	for x in [14, 20, 21, 29]:
		p(x, 15, MOSS)
	p(21, 16, MOSS)
	# Cara
	_eyes(23, 22, _mood(anim, i), 6)
	var mouth := "flat"
	if anim == "hurt":
		mouth = "o"
	elif anim == "attack":
		mouth = "open" if i == 2 else "frown"
	_mouth(23, 29, mouth, 7)
	# Brazo de adelante y puño
	line(Vector2i(32, 24), hand, STONE_D, 4)
	oval(hand.x, hand.y, 5, 4.5, STONE)
	rect(hand.x - 2, hand.y - 3, 3, 1, STONE_L)
	if anim == "attack" and i == 2:
		_bang(hand + Vector2i(5, -1))

# Trol: azulado, con cresta naranja, narizota y brazos largos.
const TROLL := Color("6fb3c4")
const TROLL_D := Color("4a8695")
const TROLL_L := Color("a8dbe5")
const T_HAIR := Color("f08a3c")
const T_CLOTH := Color("8a5a2f")

func _troll(anim: String, i: int) -> void:
	dy = [0, 1, 1, 0][i] if anim == "stand" else 0
	dx = -2 if anim == "hurt" else 0
	var hand := Vector2i(36, 40)
	if anim == "attack":
		dx = [-1, 0, 2, 1][i]
		hand = [Vector2i(33, 10), Vector2i(37, 6), Vector2i(41, 42), Vector2i(39, 40)][i]
	elif anim == "hurt":
		hand = Vector2i(34, 38)
	# Brazo de atrás, largo hasta el suelo
	line(Vector2i(13, 22), Vector2i(9, 38), TROLL_D, 3)
	oval(9, 40, 3, 3, TROLL_D)
	# Piernas cortas
	rect(15, 39, 6, 6, TROLL_D)
	rect(25, 39, 6, 6, TROLL_D)
	rect(14, 45, 8, 2, TROLL_D)
	rect(24, 45, 9, 2, TROLL_D)
	# Panza
	oval(22, 30, 11, 11, TROLL_D)
	oval(21, 29, 10, 10, TROLL)
	oval(23, 31, 5, 5, TROLL_L)
	rect(11, 36, 22, 4, T_CLOTH)
	# Cabeza
	var hx := 26
	var hy := 13
	tri(Vector2(hx - 6, hy - 4), Vector2(hx - 4, hy - 13), Vector2(hx - 1, hy - 5), T_HAIR)
	tri(Vector2(hx - 2, hy - 5), Vector2(hx + 2, hy - 14), Vector2(hx + 4, hy - 5), T_HAIR)
	oval(hx, hy, 8, 7, TROLL)
	tri(Vector2(hx - 7, hy - 2), Vector2(hx - 13, hy - 7), Vector2(hx - 6, hy + 2), TROLL)
	_eyes(hx, hy - 3, _mood(anim, i), 5)
	oval(hx + 8, hy + 2, 3, 2.5, TROLL_L)
	p(hx + 9, hy + 3, TROLL_D)
	var mouth := "frown"
	if anim == "hurt":
		mouth = "o"
	elif anim == "attack" and (i == 1 or i == 2):
		mouth = "open"
	_mouth(hx - 2, hy + 4, mouth, 6)
	if mouth == "frown":
		p(hx - 2, hy + 3, WHITE)
		p(hx + 3, hy + 3, WHITE)
	# Brazo de adelante con puño
	line(Vector2i(30, 22), hand, TROLL, 3)
	oval(hand.x, hand.y, 4, 4, TROLL)
	p(hand.x - 1, hand.y - 2, TROLL_L)
	if anim == "attack" and i == 2:
		_bang(hand + Vector2i(4, 0))

# Dragón: gordito, rojo, con cuernos, alitas y fuego.
const DRAGON := Color("e0503f")
const DRAGON_D := Color("a8322b")
const WING := Color("f28a6a")
const BELLY := Color("f6d38c")
const BELLY_D := Color("deb26a")
const HORN := Color("f4ead0")
const FIRE := Color("ff9a2e")

func _dragon(anim: String, i: int) -> void:
	dy = [0, -1, -1, 0][i] if anim == "stand" else 0
	dx = -2 if anim == "hurt" else 0
	var flap: int = [0, -3, -5, -2][i] if anim == "stand" else -4
	var fire := 0
	if anim == "attack":
		dx = [-1, 0, 1, 0][i]
		fire = [0, 1, 2, 0][i]
	# Cola con punta
	line(Vector2i(12, 40), Vector2i(5, 42), DRAGON_D, 3)
	tri(Vector2(6, 38), Vector2(6, 46), Vector2(0, 41), DRAGON_D)
	# Ala de atrás (se agita)
	tri(Vector2(13, 26), Vector2(2, 8 + flap), Vector2(20, 19), DRAGON_D)
	tri(Vector2(13, 26), Vector2(4, 10 + flap), Vector2(4, 24), WING)
	tri(Vector2(13, 26), Vector2(4, 10 + flap), Vector2(18, 20), WING)
	# Piernas
	rect(12, 39, 7, 7, DRAGON_D)
	rect(23, 39, 7, 7, DRAGON_D)
	for x in [18, 29]:
		p(x, 45, HORN)
		p(x, 46, HORN)
	# Cuerpo y panza
	oval(20, 31, 11, 10, DRAGON)
	oval(23, 33, 6, 7, BELLY)
	for k in 3:
		rect(19, 30 + k * 3, 9, 1, BELLY_D)
	# Cuello y cabeza
	rect(23, 17, 7, 11, DRAGON)
	var hx := 28
	var hy := 13
	tri(Vector2(hx - 6, hy - 3), Vector2(hx - 10, hy - 12), Vector2(hx - 2, hy - 5), HORN)
	tri(Vector2(hx - 1, hy - 5), Vector2(hx - 1, hy - 13), Vector2(hx + 3, hy - 5), HORN)
	oval(hx, hy, 7, 6, DRAGON)
	oval(hx + 7, hy + 3, 5, 3.5, DRAGON)
	p(hx + 10, hy + 1, DRAGON_D)
	_eyes(hx - 2, hy - 3, _mood(anim, i, "angry"), 5)
	if fire > 0 or anim == "hurt":
		rect(hx + 4, hy + 5, 8, 2, GUM)
		p(hx + 5, hy + 5, WHITE)
		p(hx + 10, hy + 5, WHITE)
	else:
		line(Vector2i(hx + 3, hy + 5), Vector2i(hx + 11, hy + 5), DARK)
		p(hx + 9, hy + 6, WHITE)
	# Bracito
	line(Vector2i(27, 29), Vector2i(31, 32), DRAGON_D, 2)
	# Fuego
	if fire > 0:
		var length := 4 + fire * 3
		var fx := hx + 12 + length / 2
		oval(fx, hy + 6, length / 2.0 + 1, 2 + fire, FIRE)
		oval(fx + 1, hy + 6, length / 2.0 - 1, 1 + fire / 2.0, SPARK)

# Murciélago: una bolita morada con orejas, alas y un colmillo.
const BAT_B := Color("6d4a96")
const BAT_L := Color("a283c9")
const BAT_W := Color("4f3477")

func _bat(anim: String, i: int) -> void:
	var cx := 24
	var cy: int = 22 + [0, -2, -3, -1][i % 4]
	var flap: int = [-10, -3, 6, -3][i % 4]
	match anim:
		"attack":
			cx += [0, 5, 10, 4][i]
			cy += [0, 3, 6, 2][i]
			flap = [-10, 5, 8, -2][i]
		"hurt":
			cx -= 3
			flap = 3
		"dead":
			cy = 41
			flap = 5
	for side in [-1, 1]:
		var root := Vector2(cx + side * 4, cy - 3)
		var tip := Vector2(cx + side * 20, cy - 3 + flap)
		var low := Vector2(cx + side * 5, cy + 5)
		tri(root, tip, low, BAT_W)
		tri(tip, Vector2(cx + side * 13, cy + 5 + flap / 2), low, BAT_W)
	oval(cx, cy, 7, 7, BAT_B)
	oval(cx + 1, cy + 3, 4, 3, BAT_L)
	tri(Vector2(cx - 5, cy - 4), Vector2(cx - 1, cy - 5), Vector2(cx - 4, cy - 12), BAT_B)
	tri(Vector2(cx + 1, cy - 5), Vector2(cx + 5, cy - 4), Vector2(cx + 4, cy - 12), BAT_B)
	_eyes(cx - 1, cy - 3, _mood(anim, i), 5)
	if anim == "attack" and (i == 1 or i == 2):
		_mouth(cx, cy + 2, "open", 5)
	else:
		_mouth(cx, cy + 2, "o" if anim == "hurt" else "smile", 5)
		p(cx + 3, cy + 4, WHITE)
	if anim != "dead":
		rect(cx - 3, cy + 7, 2, 2, BAT_W)
		rect(cx + 2, cy + 7, 2, 2, BAT_W)

# Esqueleto: calavera grande y cuerpito flaco, con espada.
const BONE := Color("f0ecdc")
const BONE_D := Color("bdb6a2")
const STEEL := Color("c8d0de")
const GLOW := Color("6fe0ff")

func _skull(hx: int, hy: int, mood: String, open: bool) -> void:
	oval(hx, hy, 8, 7, BONE)
	rect(hx - 4, hy + 4, 9, 4, BONE)
	if open:
		rect(hx - 3, hy + 6, 7, 2, DARK)
	else:
		for t in 4:
			p(hx - 3 + t * 2, hy + 6, DARK)
	for e in [hx - 1, hx + 5]:
		match mood:
			"x":
				line(Vector2i(e - 1, hy - 2), Vector2i(e + 1, hy), DARK)
				line(Vector2i(e + 1, hy - 2), Vector2i(e - 1, hy), DARK)
			"hurt", "blink":
				rect(e - 1, hy - 1, 3, 1, DARK)
			_:
				oval(e, hy - 1, 2, 2, DARK)
				p(e, hy - 1, GLOW)
	if mood == "angry":
		line(Vector2i(hx - 4, hy - 4), Vector2i(hx, hy - 3), DARK)
		line(Vector2i(hx + 3, hy - 3), Vector2i(hx + 7, hy - 4), DARK)
	p(hx + 2, hy + 2, DARK)

func _skeleton(anim: String, i: int) -> void:
	if anim == "dead":
		line(Vector2i(10, 45), Vector2i(19, 43), BONE, 2)
		line(Vector2i(21, 46), Vector2i(29, 45), BONE, 2)
		rect(24, 41, 7, 2, BONE_D)
		line(Vector2i(4, 46), Vector2i(15, 39), STEEL, 2)
		_skull(37, 40, "x", false)
		return
	dy = [0, 0, 1, 1][i] if anim == "stand" else 0
	dx = -2 if anim == "hurt" else 0
	var lean := 0
	if anim == "attack":
		lean = [-1, 1, 3, 1][i]
	# Piernas de palito
	line(Vector2i(21, 34), Vector2i(19, 45), BONE, 2)
	line(Vector2i(26, 34), Vector2i(28, 45), BONE, 2)
	rect(17, 45, 4, 2, BONE)
	rect(27, 45, 4, 2, BONE)
	rect(19 + lean / 2, 32, 10, 3, BONE_D)
	# Costillas
	line(Vector2i(24 + lean, 21), Vector2i(24, 32), BONE_D, 2)
	rect(19 + lean, 23, 11, 7, BONE)
	rect(20 + lean, 25, 9, 1, BONE_D)
	rect(20 + lean, 27, 9, 1, BONE_D)
	# Brazo de atrás
	line(Vector2i(19 + lean, 23), Vector2i(16 + lean, 31), BONE_D, 2)
	# Calavera
	_skull(25 + lean, 12, _mood(anim, i), anim == "hurt" or (anim == "attack" and i == 2))
	# Brazo de adelante y espada
	var shoulder := Vector2i(29 + lean, 23)
	var hand := Vector2i(33, 29)
	var tip := Vector2i(38, 12)
	if anim == "attack":
		hand = [Vector2i(30, 16), Vector2i(35, 20), Vector2i(36, 29), Vector2i(34, 27)][i]
		tip = [Vector2i(22, 3), Vector2i(47, 13), Vector2i(47, 40), Vector2i(42, 15)][i]
	elif anim == "hurt":
		hand = Vector2i(31, 31)
		tip = Vector2i(40, 39)
	line(shoulder, hand, BONE, 2)
	line(hand, tip, STEEL, 2)
	line(hand, hand - (tip - hand) / 6, Color("8a5a2f"), 2)
	var dir := Vector2(tip - hand).normalized()
	var guard := Vector2(-dir.y, dir.x) * 3
	line(Vector2i(Vector2(hand) + guard), Vector2i(Vector2(hand) - guard), Color("d9a441"))

# Ogro: cabezón verde con colmillos y garrote.
const OGRE := Color("7fb04c")
const OGRE_D := Color("5a8235")
const OGRE_L := Color("a6d06c")
const CLOTH := Color("8a5a2f")
const CLUB := Color("7c5029")
const CLUB_L := Color("a56f3d")
const TUSK := Color("f4ead0")

func _ogre(anim: String, i: int) -> void:
	dy = [0, 1, 1, 0][i] if anim == "stand" else 0
	dx = -2 if anim == "hurt" else 0
	var hand := Vector2i(39, 34)
	var club_top := Vector2i(44, 15)
	if anim == "attack":
		dx = [-1, 0, 3, 1][i]
		hand = [Vector2i(33, 15), Vector2i(37, 11), Vector2i(41, 31), Vector2i(39, 29)][i]
		club_top = [Vector2i(22, 4), Vector2i(45, 3), Vector2i(46, 44), Vector2i(46, 19)][i]
	elif anim == "hurt":
		hand = Vector2i(37, 35)
		club_top = Vector2i(45, 43)
	# Brazo de atrás
	oval(11, 30, 4, 7, OGRE_D)
	# Piernas
	rect(16, 39, 7, 7, OGRE_D)
	rect(27, 39, 7, 7, OGRE_D)
	# Panza
	oval(24, 32, 12, 9, OGRE)
	oval(26, 34, 6, 5, OGRE_L)
	rect(12, 37, 25, 4, CLOTH)
	# Cabeza grande
	var hx := 27
	var hy := 15
	oval(hx - 9, hy, 2, 3, OGRE_D)
	oval(hx, hy, 9, 8, OGRE)
	_eyes(hx - 2, hy - 3, _mood(anim, i), 6)
	rect(hx + 1, hy + 1, 2, 2, OGRE_D)
	var mouth := "frown"
	if anim == "hurt":
		mouth = "o"
	elif anim == "attack" and (i == 1 or i == 2):
		mouth = "open"
	_mouth(hx - 3, hy + 5, mouth, 8)
	if mouth == "frown":
		rect(hx - 3, hy + 3, 1, 2, TUSK)
		rect(hx + 4, hy + 3, 1, 2, TUSK)
	# Brazo de adelante y garrote
	line(Vector2i(34, 25), hand, OGRE, 4)
	line(hand, club_top, CLUB, 3)
	var dir := Vector2(club_top - hand).normalized()
	var head := Vector2(club_top) - dir * 3
	oval(head.x, head.y, 4, 4, CLUB_L)
	oval(hand.x, hand.y, 3, 3, OGRE)
	if anim == "attack" and i == 2:
		_bang(club_top + Vector2i(-2, 0))

# Mímico: un cofre con ojos y lengua.
const M_WOOD := Color("b07a44")
const M_WOOD_D := Color("7c5029")
const M_METAL := Color("e3b04a")

func _mimic(anim: String, i: int) -> void:
	var open := 4
	match anim:
		"stand": open = [3, 5, 6, 4][i]
		"attack": open = [6, 14, 18, 10][i]
		"hurt": open = 1
		"dead": open = 0
	dx = 0
	if anim == "attack":
		dx = [0, 3, 6, 2][i]
	elif anim == "hurt":
		dx = [-3, 2][i]
	var top := 31
	# Caja
	rect(9, top, 30, 15, M_WOOD)
	rect(9, top + 12, 30, 3, M_WOOD_D)
	rect(9, top, 30, 2, M_METAL)
	rect(22, top, 4, 15, M_METAL)
	if anim == "dead":
		rect(9, top - 8, 30, 8, M_WOOD)
		rect(9, top - 1, 30, 1, M_METAL)
		rect(22, top - 8, 4, 8, M_METAL)
		_eyes(29, top - 5, "x", 6)
		oval(36, top + 1, 3, 1.5, TONGUE)
		rect(38, top + 1, 2, 5, TONGUE)
		return
	# Boca abierta (bisagra atrás, a la izquierda)
	var a := Vector2(9, top)
	var b := Vector2(39, top - open)
	tri(a, Vector2(39, top), b, INSIDE)
	# Tapa
	tri(Vector2(9, top - 8), Vector2(39, top - 8 - open), b, M_WOOD)
	tri(Vector2(9, top - 8), b, a, M_WOOD)
	line(Vector2i(9, top - 1), Vector2i(b) + Vector2i(0, -1), M_METAL)
	line(Vector2i(22, top - 8 - open * 13 / 30), Vector2i(22, top - 1 - open * 13 / 30), M_METAL, 3)
	# Dientes
	if open >= 3:
		for k in range(0, 9):
			var x := 13 + k * 3
			var lid_y := roundi(lerpf(a.y, b.y, (x - 9) / 30.0))
			tri(Vector2(x - 1, lid_y), Vector2(x + 1, lid_y), Vector2(x, lid_y + 2), WHITE)
			tri(Vector2(x - 1, top), Vector2(x + 1, top), Vector2(x, top - 2), WHITE)
	# Ojos en la tapa y lengua
	var ex := 29
	_eyes(ex, roundi(lerpf(a.y, b.y, (ex - 9) / 30.0)) - 5, _mood(anim, i, "angry"), 6)
	if open >= 5:
		oval(36, top - 1, 4, 2, TONGUE)
		rect(39, top - 1, 3, 3, TONGUE)
		if anim == "attack" and i == 2:
			rect(41, top - 2, 5, 3, TONGUE)

# --- Ícono del juego (assets/icon.png y assets/icon.ico para Windows) ---

func _app_icon() -> void:
	_new_frame(32)
	var felt := Color("1f6b3a")
	var rim := Color("d9a441")
	rect(2, 1, 28, 30, rim)
	rect(1, 2, 30, 28, rim)
	rect(3, 2, 26, 28, felt)
	rect(2, 3, 28, 26, felt)
	oval(16, 16, 10, 10, Color("267d45"))
	# Carta: As de picas, un poco a la izquierda
	rect(7, 7, 15, 20, Color(0, 0, 0, 0.35))
	rect(6, 5, 15, 20, WHITE)
	rect(6, 5, 15, 1, Color("e6e6ee"))
	var ink := Color("1b1420")
	oval(11.5, 14, 2.5, 2.5, ink)
	oval(15.5, 14, 2.5, 2.5, ink)
	tri(Vector2(9, 13), Vector2(18, 13), Vector2(13.5, 8), ink)
	rect(13, 15, 2, 4, ink)
	rect(11, 18, 6, 1, ink)
	for px in [Vector2i(8, 6), Vector2i(7, 7), Vector2i(9, 7), Vector2i(7, 8), Vector2i(8, 8), Vector2i(9, 8), Vector2i(7, 9), Vector2i(9, 9)]:
		p(px.x, px.y, ink)  # La "A" del As
	# Espada cruzada
	line(Vector2i(27, 3), Vector2i(14, 20), STEEL, 2)
	line(Vector2i(27, 3), Vector2i(17, 16), WHITE)
	line(Vector2i(11, 18), Vector2i(17, 23), rim, 2)
	line(Vector2i(13, 21), Vector2i(9, 26), Color("7c5029"), 2)
	rect(7, 26, 3, 3, rim)
	_outline()
	var big := cur.duplicate()
	big.resize(256, 256, Image.INTERPOLATE_NEAREST)
	big.save_png(ProjectSettings.globalize_path("res://assets/icon.png"))
	var small := cur.duplicate()
	small.resize(48, 48, Image.INTERPOLATE_NEAREST)
	var sizes := [big.save_png_to_buffer(), small.save_png_to_buffer()]
	var f := FileAccess.open(ProjectSettings.globalize_path("res://assets/icon.ico"), FileAccess.WRITE)
	f.store_16(0)
	f.store_16(1)
	f.store_16(sizes.size())
	var offset := 6 + 16 * sizes.size()
	for i in sizes.size():
		var side := 0 if i == 0 else 48  # 0 = 256 en el formato .ico
		f.store_8(side)
		f.store_8(side)
		f.store_8(0)
		f.store_8(0)
		f.store_16(1)
		f.store_16(32)
		f.store_32(sizes[i].size())
		f.store_32(offset)
		offset += sizes[i].size()
	for data in sizes:
		f.store_buffer(data)
	f.close()
