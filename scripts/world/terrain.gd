class_name Terrain
extends Node2D
## Dibuja WorldMap. Cada casilla de 16 px se arma con 4 cuartos de 8 px, y cada
## cuarto elige borde, esquina o relleno según sus vecinos (autotile).

const CELL := 16
const SHEET := preload("res://assets/world/punyworld.png")

## block: esquina superior izquierda del bloque 3x3 con bordes, en casillas del tileset.
const WATER := {"block": Vector2i(1, 10), "fill": Vector2i(2, 11), "frames": 4, "step": 4}
const DIRT := {"block": Vector2i(4, 0), "fill": Vector2i(11, 1)}
const CLIFF := {"block": Vector2i(0, 4), "fill": Vector2i(1, 6)}  # relleno de roca
const FOREST := {"block": Vector2i(0, 7), "fill": Vector2i(1, 8)}
const DEEP := {"block": Vector2i(22, 10), "fill": Vector2i(23, 11)}

const OBJECTS := {
	"O": Vector2i(20, 4), "=": Vector2i(12, 32),
	"1": Vector2i(17, 33), "2": Vector2i(15, 34), "3": Vector2i(18, 33), "4": Vector2i(16, 35),
	"5": Vector2i(14, 37), "K": Vector2i(22, 33), "L": Vector2i(23, 33),
	"C": Vector2i(16, 33), "7": Vector2i(14, 33), "S": Vector2i(18, 37),
}

var source := TileSetAtlasSource.new()
var ground: TileMapLayer
var top: TileMapLayer

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	source.texture = SHEET
	source.texture_region_size = Vector2i(8, 8)
	var tiles := TileSet.new()
	tiles.tile_size = Vector2i(8, 8)
	tiles.add_source(source, 0)
	ground = TileMapLayer.new()
	top = TileMapLayer.new()
	for layer in [ground, top]:
		layer.tile_set = tiles
		add_child(layer)
	# El margen evita ver el vacío en los bordes del mapa.
	for y in range(-8, WorldMap.ROWS.size() + 8):
		for x in range(-14, WorldMap.ROWS[0].length() + 14):
			_paint(Vector2i(x, y))

func _is_water(c: Vector2i) -> bool:
	return "~=".contains(WorldMap.tile(c))

func _is_dirt(c: Vector2i) -> bool:
	return ",=".contains(WorldMap.tile(c))

func _is_cliff(c: Vector2i) -> bool:
	return "^O".contains(WorldMap.tile(c))

func _is_forest(c: Vector2i) -> bool:
	return WorldMap.tile(c) == "T"

## Agua rodeada de agua: mar profundo.
func _is_deep(c: Vector2i) -> bool:
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			if not _is_water(c + Vector2i(dx, dy)):
				return false
	return true

func _paint(c: Vector2i) -> void:
	if _is_deep(c):
		_auto(ground, c, DEEP, _is_deep)
	elif _is_water(c):
		_auto(ground, c, WATER, _is_water)
	elif _is_cliff(c):
		_auto(ground, c, CLIFF, _is_cliff)
	elif _is_dirt(c):
		_auto(ground, c, DIRT, _is_dirt)
	else:
		var h := absi(hash(c))
		_whole(ground, c, Vector2i(h % 3, h / 3 % 3) if h % 4 == 0 else Vector2i(0, 0))
	if _is_forest(c):
		_auto(top, c, FOREST, _is_forest)
	elif OBJECTS.has(WorldMap.tile(c)):
		_whole(top, c, OBJECTS[WorldMap.tile(c)])

func _whole(layer: TileMapLayer, c: Vector2i, tile: Vector2i) -> void:
	for q in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		_put(layer, c, q, tile)

func _auto(layer: TileMapLayer, c: Vector2i, kind: Dictionary, same: Callable) -> void:
	for q in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		var d: Vector2i = q * 2 - Vector2i.ONE
		var side: bool = same.call(c + Vector2i(d.x, 0))
		var vert: bool = same.call(c + Vector2i(0, d.y))
		var tile: Vector2i = kind.block + Vector2i.ONE
		if side and vert:
			# El centro del bloque trae las esquinas interiores de agua y camino.
			if same.call(c + d) or not (kind == WATER or kind == DIRT):
				tile = kind.fill
				if kind == WATER:
					_put(layer, c, q, Vector2i(8, 11))
					continue
		else:
			tile += Vector2i(0 if side else d.x, 0 if vert else d.y)
		_put(layer, c, q, tile, kind.get("frames", 1), kind.get("step", 0))

func _put(layer: TileMapLayer, c: Vector2i, q: Vector2i, tile: Vector2i, frames := 1, step := 0) -> void:
	var at := tile * 2 + q
	if not source.has_tile(at):
		source.create_tile(at)
		if frames > 1:
			source.set_tile_animation_columns(at, 1)
			source.set_tile_animation_separation(at, Vector2i(0, step * 2 - 1))
			source.set_tile_animation_frames_count(at, frames)
			for i in frames:
				source.set_tile_animation_frame_duration(at, i, 0.25)
	layer.set_cell(c * 2 + q, 0, at)
