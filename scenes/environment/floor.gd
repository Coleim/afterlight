@tool
extends TileMapLayer
## Sol isometrique : TileMapLayer en projection isometrique 2:1 (cellule 32x16).
## Les tuiles viennent de res://assets/iso_tileset/spritesheet.png (11x11 tuiles de 32x32).

const SHEET := preload("res://assets/iso_tileset/spritesheet.png")
## Tuiles de la ligne 0 du spritesheet utilisees pour le sol.
const FLOOR_TILES := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0)]

@export var width := 15:
	set(v):
		width = v
		_refresh()
@export var depth := 12:
	set(v):
		depth = v
		_refresh()
@export var variation_seed := 1:
	set(v):
		variation_seed = v
		_refresh()


func _ready() -> void:
	_refresh()


func _refresh() -> void:
	if not is_node_ready():
		return
	tile_set = _make_tileset()
	clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = variation_seed
	for x in width:
		for y in depth:
			set_cell(Vector2i(x, y), 0, FLOOR_TILES[rng.randi() % FLOOR_TILES.size()])


func _make_tileset() -> TileSet:
	var src := TileSetAtlasSource.new()
	src.texture = SHEET
	src.texture_region_size = Vector2i(32, 32)
	var ts := TileSet.new()
	ts.tile_shape = TileSet.TILE_SHAPE_ISOMETRIC
	ts.tile_layout = TileSet.TILE_LAYOUT_DIAMOND_DOWN
	ts.tile_size = Vector2i(32, 16)
	ts.add_source(src, 0)
	for t in FLOOR_TILES:
		src.create_tile(t)
	return ts
