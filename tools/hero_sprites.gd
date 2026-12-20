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
