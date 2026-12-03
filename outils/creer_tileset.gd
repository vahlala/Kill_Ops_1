extends SceneTree
## Construit res://assets/tiles/ruines/ruines_tileset.tres à partir de l'atlas dessiné
## par outils/make_tileset.py. Lancer depuis le dossier src :
##   godot --headless -s ../outils/creer_tileset.gd
##
## Ensemble de terrains 0 (mode « Match Sides ») :
##   0 Ruines, 1 Canyon, 2 Temple : sol plein, collision carrée ;
##   3 Plateforme : planches de bois traversables par en dessous (one-way).
## Une tuile de terrain est rangée selon ses voisins : colonne = masque % 4,
## ligne = masque / 4, avec N = 1, E = 2, S = 4, O = 8.

const TEXTURE := "res://assets/tiles/ruines/ruines_tileset.png"
const OUT := "res://assets/tiles/ruines/ruines_tileset.tres"
const TERRAINS := [["Ruines", Color(0.35, 0.55, 0.4)], ["Canyon", Color(0.75, 0.45, 0.25)],
		["Temple", Color(0.85, 0.75, 0.45)], ["Plateforme", Color(0.9, 0.7, 0.2)]]
const SQUARE := [Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)]
const ONE_WAY := [Vector2(-8, -6), Vector2(8, -6), Vector2(8, -2), Vector2(-8, -2)]


func _initialize() -> void:
	var tex: Texture2D = load(TEXTURE)
	var image := tex.get_image()
	var ts := TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)      # couche 1 « Monde »
	ts.set_physics_layer_collision_mask(0, 0)
	ts.add_terrain_set()
	ts.set_terrain_set_mode(0, TileSet.TERRAIN_MODE_MATCH_SIDES)
	for i in TERRAINS.size():
		ts.add_terrain(0)
		ts.set_terrain_name(0, i, TERRAINS[i][0])
		ts.set_terrain_color(0, i, TERRAINS[i][1])

	var src := TileSetAtlasSource.new()
	src.texture = tex
	src.texture_region_size = Vector2i(16, 16)
	ts.add_source(src, 0)

	# toutes les cases non vides de l'atlas deviennent des tuiles
	for row in image.get_height() / 16:
		for col in image.get_width() / 16:
			if not image.get_region(Rect2i(col * 16, row * 16, 16, 16)).is_invisible():
				src.create_tile(Vector2i(col, row))

	# terrains pleins
	for k in 3:
		for mask in 16:
			var data := src.get_tile_data(Vector2i(k * 4 + mask % 4, mask / 4), 0)
			_solid(data)
			data.terrain_set = 0
			data.terrain = k
			_peering(data, mask)
		for v in 2:                                   # variantes de remplissage (plus rares)
			var fill := src.get_tile_data(Vector2i(12 + v, k), 0)
			_solid(fill)
			fill.terrain_set = 0
			fill.terrain = k
			_peering(fill, 15)
			fill.probability = 0.15

	# plateformes : bois (terrain 3), pierre et or (pose manuelle)
	for kind in 3:
		for part in 3:
			var data := src.get_tile_data(Vector2i(kind * 3 + part, 4), 0)
			data.add_collision_polygon(0)
			data.set_collision_polygon_points(0, 0, PackedVector2Array(ONE_WAY))
			data.set_collision_polygon_one_way(0, 0, true)
			if kind == 0:
				data.terrain_set = 0
				data.terrain = 3
				if part > 0:
					data.set_terrain_peering_bit(TileSet.CELL_NEIGHBOR_LEFT_SIDE, 3)
				if part < 2:
					data.set_terrain_peering_bit(TileSet.CELL_NEIGHBOR_RIGHT_SIDE, 3)

	var err := ResourceSaver.save(ts, OUT)
	print("tileset : ", OUT, " -> ", error_string(err), " (", src.get_tiles_count(), " tuiles)")
	quit()


func _solid(data: TileData) -> void:
	data.add_collision_polygon(0)
	data.set_collision_polygon_points(0, 0, PackedVector2Array(SQUARE))


func _peering(data: TileData, mask: int) -> void:
	var sides := [[1, TileSet.CELL_NEIGHBOR_TOP_SIDE], [2, TileSet.CELL_NEIGHBOR_RIGHT_SIDE],
			[4, TileSet.CELL_NEIGHBOR_BOTTOM_SIDE], [8, TileSet.CELL_NEIGHBOR_LEFT_SIDE]]
	for side in sides:
		if mask & side[0]:
			data.set_terrain_peering_bit(side[1], data.terrain)
