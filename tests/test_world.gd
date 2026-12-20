extends SceneTree
## Comprueba que el mapa se pueda terminar y que los enemigos bloqueen en orden.
## godot --headless --path . -s tests/test_world.gd

var failures := 0

func check(label: String, ok: bool) -> void:
	if not ok:
		failures += 1
		print("FALLA: ", label)

func _init() -> void:
	for row in WorldMap.ROWS:
		check("filas del mismo largo", row.length() == WorldMap.ROWS[0].length())
	check("inicio caminable", WorldMap.is_walkable(WorldMap.START))
	for who in WorldMap.FOES + WorldMap.NPCS:
		check("casilla libre %s" % who.cell, WorldMap.is_walkable(who.cell))
	for i in WorldMap.FOES.size():
		# Con los primeros i vencidos se llega al enemigo i, pero no a los siguientes.
		var touched := _reach(i)
		for j in range(i, WorldMap.FOES.size()):
			check("con %d vencidos, enemigo %d" % [i, j], touched.has(WorldMap.FOES[j].cell) == (j == i))
	var all := _reach(WorldMap.FOES.size())
	for n in WorldMap.NPCS:
		check("se puede hablar en %s" % n.cell, all.has(n.cell))
	print("MAPA: %d fallas" % failures)
	quit(failures)

## Casillas que se pueden pisar o tocar desde el inicio.
func _reach(beaten: int) -> Dictionary:
	var blocked := {}
	for i in range(beaten, WorldMap.FOES.size()):
		blocked[WorldMap.FOES[i].cell] = true
	for n in WorldMap.NPCS:
		blocked[n.cell] = true
	var seen := {WorldMap.START: true}
	var queue: Array[Vector2i] = [WorldMap.START]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for d in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var n: Vector2i = c + d
			if seen.has(n) or not WorldMap.is_walkable(n):
				continue
			seen[n] = true
			if not blocked.has(n):
				queue.append(n)
	return seen
