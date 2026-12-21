extends SceneTree
## Comprueba que el mapa se pueda terminar, que los tramos bloqueen en orden,
## que el camino se ramifique y que cofres, tiendas y aldeanos se alcancen.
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
	var cells := {}
	for who in WorldMap.FOES + WorldMap.NPCS + WorldMap.SHOPS + WorldMap.CHESTS:
		check("casilla libre %s" % who.cell, WorldMap.is_walkable(who.cell))
		check("casilla sin repetir %s" % who.cell, not cells.has(who.cell))
		cells[who.cell] = true
	var stages := WorldMap.FOES.map(func(f): return f.stage).filter(func(s): return s >= 0)
	var last: int = stages.max()
	for s in range(0, last + 1):
		# Con los tramos anteriores despejados se llega a los guardianes de este tramo, no a los siguientes.
		var touched := _reach(_beaten_until(s))
		for f in WorldMap.FOES:
			if f.stage >= s:
				check("tramo %d: enemigo %d %s" % [s, f.foe, "alcanzable" if f.stage == s else "cerrado"],
					touched.has(f.cell) == (f.stage == s))
	# El camino se ramifica: basta con UNO de los guardianes del tramo 1.
	var guards := WorldMap.FOES.filter(func(f): return f.stage == 1)
	check("dos caminos en el tramo 1", guards.size() == 2)
	for g in guards:
		var beaten := _beaten_until(1)
		beaten[g.cell] = true
		var troll: Dictionary = WorldMap.FOES.filter(func(f): return f.stage == 2)[0]
		check("venciendo solo a %d se llega al tramo 2" % g.foe, _reach(beaten).has(troll.cell))
	for s in WorldMap.SHOPS:
		check("se llega a la tienda %s al despejar su tramo" % s.cell, _reach(_beaten_until(s.after + 1)).has(s.cell))
	var all := _reach(_beaten_until(99, true))
	for f in WorldMap.FOES:
		if f.stage < 0:
			check("opcional alcanzable %d" % f.foe, _reach(_beaten_until(99)).has(f.cell))
	for n in WorldMap.NPCS:
		check("se puede hablar en %s" % n.cell, all.has(n.cell))
		if n.has("quest"):
			check("misión existe %s" % n.quest, WorldMap.QUESTS.has(n.quest))
	for c in WorldMap.CHESTS:
		check("se llega al cofre %s" % c.cell, all.has(c.cell))
	check("hay casino", WorldMap.NPCS.any(func(n): return n.get("casino", false)))
	check("el casino está en el mapa", WorldMap.ROWS.any(func(r): return r.contains("C")))
	print("MAPA: %d fallas" % failures)
	quit(failures)

## Casillas de enemigos vencidos: todos los de tramos menores que `stage`
## (y los opcionales si `optional`).
func _beaten_until(stage: int, optional := false) -> Dictionary:
	var beaten := {}
	for f in WorldMap.FOES:
		if (f.stage >= 0 and f.stage < stage) or (optional and f.stage < 0):
			beaten[f.cell] = true
	return beaten

## Casillas que se pueden pisar o tocar desde el inicio.
func _reach(beaten: Dictionary) -> Dictionary:
	var blocked := {}
	for f in WorldMap.FOES:
		if not beaten.has(f.cell):
			blocked[f.cell] = true
	for n in WorldMap.NPCS + WorldMap.SHOPS + WorldMap.CHESTS:  # No deben cerrar el camino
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
