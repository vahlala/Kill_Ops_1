extends SceneTree
## Générateur des 3 niveaux de Kill Ops 1 (niveau_1.tscn à niveau_3.tscn).
## Lancer depuis le dossier src :
##   godot --headless -s ../outils/generer_niveaux.gd
##
## Chaque niveau est décrit par quelques réglages (longueur, mélange d'ennemis,
## boss...). Le relief est tiré au hasard avec une graine fixe : on obtient donc
## toujours les mêmes niveaux, qu'on peut ensuite retoucher à la main dans Godot.
## Contraintes de saut du joueur (saut de 40 px de haut, ~68 px de long) :
## marches de 2 tuiles maximum, trous de 3 tuiles maximum sans plateforme.

const TILESET := "res://assets/tiles/ruines/ruines_tileset.tres"
const BASE_ROW := 20          # rangée du sol « normal » (y = 320), comme l'ancien niveau
const BOTTOM_ROW := 24
const TOP_ROW := 8            # haut des murs de bord
const ARENA_LEN := 36         # longueur de l'arène du boss (576 px > largeur de l'écran)

const LEVELS := [
	{
		"file": "res://scenes/levels/niveau_1.tscn", "name": "Niveau1", "seed": 11,
		"terrain": 0, "platform": 1, "length": 430, "decor": "ruines", "water": false,
		"enemies": ["fourmi", "fourmi", "essaim", "fourmi", "cracheur", "fourmi", "essaim"],
		"boss": "scarabee", "boss_hp": 40, "decor_tint": Color(0.62, 0.72, 0.66),
	},
	{
		"file": "res://scenes/levels/niveau_2.tscn", "name": "Niveau2", "seed": 22,
		"terrain": 1, "platform": 0, "length": 450, "decor": "canyon", "water": true,
		"enemies": ["fourmi", "cracheur", "essaim", "fourmi", "cracheur", "essaim", "fourmi"],
		"boss": "scarabee", "boss_hp": 55, "decor_tint": Color(0.78, 0.68, 0.62),
	},
	{
		"file": "res://scenes/levels/niveau_3.tscn", "name": "Niveau3", "seed": 33,
		"terrain": 2, "platform": 2, "length": 460, "decor": "temple", "water": false,
		"enemies": ["fourmi", "essaim", "cracheur", "fourmi", "essaim", "cracheur", "cracheur"],
		"boss": "reine", "boss_hp": 60, "decor_tint": Color(0.8, 0.74, 0.64),
	},
]

# Atlas (voir outils/make_tileset.py)
const PLATFORM_ROW := 4
const WATER_SURFACE := Vector2i(0, 5)
const WATER_BODY := Vector2i(1, 5)
const DECOR := {
	"colonne_ruines": [Vector2i(0, 6), Vector2i(0, 7), Vector2i(0, 8)],
	"colonne_temple": [Vector2i(1, 6), Vector2i(1, 7), Vector2i(1, 8)],
	"liane": [Vector2i(2, 6), Vector2i(2, 7), Vector2i(2, 8)],
	"fougere": [Vector2i(3, 6), Vector2i(3, 7)], "touffe": [Vector2i(3, 8), Vector2i(4, 8)],
	"caisse": Vector2i(4, 6), "caisse_metal": Vector2i(4, 7), "gravats": Vector2i(5, 6),
	"torche": [Vector2i(5, 7), Vector2i(5, 8)], "statue": Vector2i(6, 6), "nenuphar": Vector2i(8, 6),
	"aiguille": [Vector2i(9, 6), Vector2i(9, 7)], "glyphes": Vector2i(10, 6),
	"barbele": Vector2i(8, 7), "os": Vector2i(12, 6),
}

const SCENES := {
	"player": "res://scenes/player/player.tscn", "hud": "res://scenes/ui/hud.tscn",
	"pause": "res://scenes/ui/pause_menu.tscn", "arrivee": "res://scenes/objects/arrivee.tscn",
	"killzone": "res://scenes/objects/kill_zone.tscn", "pickup": "res://scenes/objects/pickup.tscn",
	"checkpoint": "res://scenes/objects/checkpoint.tscn",
	"fourmi": "res://scenes/enemies/fourmi.tscn", "essaim": "res://scenes/enemies/essaim.tscn",
	"cracheur": "res://scenes/enemies/cracheur.tscn", "reine": "res://scenes/enemies/reine.tscn",
	"scarabee": "res://scenes/enemies/scarabee.tscn",
}

var rng := RandomNumberGenerator.new()
var heights: Array[int] = []          # rangée du haut du sol par colonne, -1 = trou
var platforms: Array = []             # [x0, longueur, rangée]
var water_cols: Array[int] = []
var torches: Array[Vector2] = []       # pieds des torches (px)
var vines: Array[Vector2] = []         # haut des lianes (px)


func _initialize() -> void:
	for cfg in LEVELS:
		_build_level(cfg)
	quit()


# ============================================================ relief
func _make_terrain(cfg: Dictionary) -> void:
	rng.seed = cfg.seed
	heights.clear()
	platforms.clear()
	water_cols.clear()
	var length: int = cfg.length
	var arena_start := length - ARENA_LEN - 2
	var row := BASE_ROW
	_flat(14, row)                                     # départ tranquille
	while heights.size() < arena_start - 24:
		var roll := rng.randf()
		if cfg.water and roll < 0.28 and rng.randf() < 0.55:
			roll = 0.7                                 # rivière : beaucoup plus de trous d'eau
		if roll < 0.28:
			_flat(rng.randi_range(8, 14), row)
		elif roll < 0.48:                              # marche
			var delta := rng.randi_range(1, 2) * (1 if rng.randf() < 0.5 else -1)
			row = clampi(row + delta, 16, 21)
			_flat(rng.randi_range(6, 12), row)
		elif roll < 0.62:                              # petit trou
			_gap(rng.randi_range(2, 3), cfg.water)
			_flat(rng.randi_range(5, 9), row)
		elif roll < 0.76:                              # grand trou avec plateformes
			var n := rng.randi_range(8, 11)
			var start := heights.size()
			_gap(n, cfg.water)
			var prow := row - rng.randi_range(0, 1)
			platforms.append([start + 3, 3, prow])
			if n >= 10:
				platforms.append([start + n - 4, 2, prow])
			_flat(rng.randi_range(6, 10), row)
		elif roll < 0.88:                              # plateau avec route haute
			var start := heights.size()
			_flat(rng.randi_range(12, 16), row)
			platforms.append([start + 3, 4, row - 2])
			platforms.append([start + 9, 4, row - 4])
		else:                                          # colline
			var up := clampi(row - 2, 16, 21)
			_flat(4, row)
			_flat(rng.randi_range(6, 9), up)
			_flat(4, row)
	# retour au niveau de base avant l'arène (marches de 1)
	while row != BASE_ROW:
		row += 1 if row < BASE_ROW else -1
		_flat(3, row)
	_flat(arena_start - heights.size(), BASE_ROW)
	_flat(length - heights.size(), BASE_ROW)


func _flat(n: int, row: int) -> void:
	for i in n:
		heights.append(row)


func _gap(n: int, water: bool) -> void:
	for i in n:
		if water:
			water_cols.append(heights.size())
		heights.append(-1)


func top_y(x: int) -> float:
	## y (px) du dessus du sol à la colonne x ; le sol le plus proche si c'est un trou.
	for d in 12:
		for xx in [x - d, x + d]:
			if xx >= 0 and xx < heights.size() and heights[xx] >= 0:
				return heights[xx] * 16.0
	return BASE_ROW * 16.0


func is_flat_ground(x: int, half: int) -> bool:
	for xx in range(x - half, x + half + 1):
		if xx < 0 or xx >= heights.size() or heights[xx] != heights[x] or heights[xx] < 0:
			return false
	return true


# ============================================================ tuiles
func _paint(sol: TileMapLayer, decor: TileMapLayer, front: TileMapLayer, cfg: Dictionary) -> void:
	var length: int = cfg.length
	var solid := {}
	for x in length:
		if heights[x] >= 0:
			for y in range(heights[x], BOTTOM_ROW + 1):
				solid[Vector2i(x, y)] = true
	for x in [0, 1, length - 2, length - 1]:           # murs de bord
		for y in range(TOP_ROW, BOTTOM_ROW + 1):
			solid[Vector2i(x, y)] = true
	var k: int = cfg.terrain
	for cell in solid:
		var mask := 0
		if solid.has(cell + Vector2i.UP): mask |= 1
		if solid.has(cell + Vector2i.RIGHT): mask |= 2
		if solid.has(cell + Vector2i.DOWN) or cell.y == BOTTOM_ROW: mask |= 4
		if solid.has(cell + Vector2i.LEFT) or cell.x == 0: mask |= 8
		if cell.x == length - 1: mask |= 2
		var atlas := Vector2i(k * 4 + mask % 4, mask / 4)
		if mask == 15 and rng.randf() < 0.12:
			atlas = Vector2i(12 + rng.randi_range(0, 1), k)
		sol.set_cell(cell, 0, atlas)
	# plateformes une direction
	var pk: int = cfg.platform
	for p in platforms:
		for i in p[1]:
			var part := 1
			if i == 0: part = 0
			if i == p[1] - 1: part = 2
			sol.set_cell(Vector2i(p[0] + i, p[2]), 0, Vector2i(pk * 3 + part, PLATFORM_ROW))
		if cfg.decor != "temple" and rng.randf() < 0.7:     # liane (shader) sous la plateforme
			var vx: int = p[0] + rng.randi_range(0, p[1] - 1)
			vines.append(Vector2(vx * 16, (p[2] + 1) * 16 - 2))
	# nénuphars sur l'eau (l'eau elle-même est un shader, voir _build_ambiance)
	for x in water_cols:
		if rng.randf() < 0.2:
			front.set_cell(Vector2i(x, 21), 0, DECOR.nenuphar)
	_place_decor(decor, front, solid, cfg)


func _free(solid: Dictionary, layer: TileMapLayer, cell: Vector2i) -> bool:
	return not solid.has(cell) and layer.get_cell_source_id(cell) == -1


func _place_decor(decor: TileMapLayer, front: TileMapLayer, solid: Dictionary, cfg: Dictionary) -> void:
	var theme: String = cfg.decor
	var x := 6
	while x < cfg.length - 4:
		var h := heights[x]
		if h < 0:
			x += 1
			continue
		var above := h - 1
		var roll := rng.randf()
		if roll < 0.30:                                       # grand décor du fond
			match theme:
				"ruines":
					if rng.randf() < 0.35 and heights[x + 1] == h and _free(solid, decor, Vector2i(x + 1, above)):
						for dy in 2:
							for dx in 2:
								decor.set_cell(Vector2i(x + dx, above - 1 + dy), 0, DECOR.statue + Vector2i(dx, dy))
					else:
						for j in 3:
							decor.set_cell(Vector2i(x, above - j), 0, DECOR.colonne_ruines[2 - j])
				"temple":
					if rng.randf() < 0.4 and heights[x + 1] == h:
						for dy in 2:
							for dx in 2:
								decor.set_cell(Vector2i(x + dx, above - 1 + dy), 0, DECOR.glyphes + Vector2i(dx, dy))
					else:
						for j in 3:
							decor.set_cell(Vector2i(x, above - j), 0, DECOR.colonne_temple[2 - j])
				"canyon":
					decor.set_cell(Vector2i(x, above), 0, DECOR.aiguille[1])
					decor.set_cell(Vector2i(x, above - 1), 0, DECOR.aiguille[0])
			x += rng.randi_range(5, 9)
			continue
		elif roll < 0.42:                                     # petits objets
			var small: Array = ["caisse", "gravats", "os"]
			if theme == "temple":
				small = ["torche", "caisse_metal", "gravats"]
			elif theme == "canyon":
				small = ["caisse", "barbele", "os"]
			var pick: String = small[rng.randi_range(0, small.size() - 1)]
			if pick == "torche":
				torches.append(Vector2(x * 16 + 8, h * 16))
			else:
				decor.set_cell(Vector2i(x, above), 0, DECOR[pick])
		elif roll < 0.8 and (theme != "temple" or rng.randf() < 0.25):   # végétation (vent)
			var plants: Array = DECOR.touffe + DECOR.fougere
			if _free(solid, front, Vector2i(x, above)):
				front.set_cell(Vector2i(x, above), 0, plants[rng.randi_range(0, plants.size() - 1)])
		x += rng.randi_range(1, 3)


# ============================================================ niveau complet
func _build_level(cfg: Dictionary) -> void:
	_make_terrain(cfg)
	var length: int = cfg.length
	var arena_x0 := length - ARENA_LEN - 2
	var tileset: TileSet = load(TILESET)

	var root := Node2D.new()
	root.name = cfg.name
	root.set_script(load("res://scripts/levels/niveau.gd"))

	# --- parallaxe
	var parallax := _add(root, Node2D.new(), "Parallaxe")
	parallax.z_index = -10
	var pano_tex: Texture2D = load("res://assets/backgrounds/%s/panorama.png" % cfg.decor)
	var pano := _add(parallax, Parallax2D.new(), "Panorama") as Parallax2D
	pano.scroll_scale = Vector2(0.15, 0)
	pano.repeat_size = Vector2(pano_tex.get_width(), 0)
	pano.repeat_times = 2
	var ps := _add(pano, Sprite2D.new(), "Sprite2D") as Sprite2D
	ps.texture = pano_tex
	ps.centered = false
	var mid := _add(parallax, Parallax2D.new(), "Feuillage") as Parallax2D
	mid.scroll_scale = Vector2(0.45, 0)
	mid.repeat_size = Vector2(384, 0)
	mid.repeat_times = 3
	var ms := _add(mid, Sprite2D.new(), "Sprite2D") as Sprite2D
	ms.texture = load("res://assets/backgrounds/%s/milieu.png" % cfg.decor)
	ms.centered = false

	# --- couches de tuiles
	var decor := _add(root, TileMapLayer.new(), "Decor") as TileMapLayer
	decor.tile_set = tileset
	decor.collision_enabled = false
	decor.modulate = cfg.decor_tint
	var sol := _add(root, TileMapLayer.new(), "Sol") as TileMapLayer
	sol.tile_set = tileset
	var front := TileMapLayer.new()          # ajoutée plus bas, devant le joueur
	front.tile_set = tileset
	front.collision_enabled = false
	front.z_index = 10
	var wind := ShaderMaterial.new()                 # plantes qui ondulent au vent
	wind.shader = load("res://assets/shaders/vent.gdshader")
	front.material = wind
	torches.clear()
	vines.clear()
	_paint(sol, decor, front, cfg)
	_build_ambiance(root, cfg)

	# --- objets à ramasser
	var objets := _add(root, Node2D.new(), "Objets")
	var pickup_scene: PackedScene = load(SCENES.pickup)
	var p_index := 0
	var spots := [[10, 2, 120]]                       # [colonne, sorte, quantité]
	for x in range(55, arena_x0 - 10, 58):
		spots.append([x, 0, 50])                      # soin
		spots.append([x + 26, 1, 60])                 # munitions
	spots.append([arena_x0 - 6, 0, 50])
	spots.append([arena_x0 - 4, 1, 80])
	for spot in spots:
		var px: int = _nearest_ground(spot[0])
		var pickup := _instance(objets, pickup_scene, "Objet_%d" % p_index)
		pickup.position = Vector2(px * 16 + 8, heights[px] * 16 - 12)
		pickup.kind = spot[1]
		pickup.amount = spot[2]
		p_index += 1

	# --- points de contrôle
	var checkpoints := _add(root, Node2D.new(), "PointsControle")
	var cp_scene: PackedScene = load(SCENES.checkpoint)
	var cp_index := 1
	for frac in [0.34, 0.67]:
		var cx := _nearest_flat(int(arena_x0 * frac))
		var cp := _instance(checkpoints, cp_scene, "Balise_%d" % cp_index)
		cp.position = Vector2(cx * 16 + 8, heights[cx] * 16)
		cp_index += 1
	var cp_last := _instance(checkpoints, cp_scene, "Balise_Boss")
	cp_last.position = Vector2((arena_x0 - 8) * 16 + 8, BASE_ROW * 16)

	# --- vagues d'ennemis
	var vagues := _add(root, Node2D.new(), "Vagues")
	var spawner_script: Script = load("res://scripts/objects/spawner.gd")
	var enemies: Array = cfg.enemies
	var w_index := 0
	var x := 34
	while x < arena_x0 - 24:
		var kind: String = enemies[w_index % enemies.size()]
		var sx := _nearest_ground(x)
		var sp := Marker2D.new()
		sp.set_script(spawner_script)
		sp.name = "%s_%02d" % [kind.capitalize(), w_index + 1]
		vagues.add_child(sp)
		sp.owner = root
		sp.gizmo_extents = 20.0
		sp.enemy_scene = load(SCENES[kind])
		var ground := heights[sx] * 16.0
		match kind:
			"fourmi":
				sp.position = Vector2(sx * 16 + 8, ground - 12)
				sp.count = 2 if w_index < 6 else 3
				sp.waves = 2
				sp.wave_interval = 4.0
			"essaim":
				sp.position = Vector2(sx * 16 + 8, ground - 144)
				sp.count = 1
				sp.waves = 1 if w_index < 8 else 2
				sp.wave_interval = 8.0
				sp.spacing = Vector2.ZERO
			"cracheur":
				sp.position = Vector2(sx * 16 + 8, ground - 120)
				sp.count = 1 if w_index < 6 else 2
				sp.waves = 2
				sp.wave_interval = 6.0
				sp.spacing = Vector2(48, -16)
		w_index += 1
		x += rng.randi_range(24, 32)

	# --- boss
	var ennemis := _add(root, Node2D.new(), "Ennemis")
	var arena := Rect2(arena_x0 * 16, 96, (length - 2 - arena_x0) * 16, 288)
	var boss := _instance(ennemis, load(SCENES[cfg.boss]), "Boss")
	boss.arena = arena
	boss.max_hp = cfg.boss_hp
	if cfg.boss == "reine":
		boss.position = Vector2(arena.get_center().x + 140, 222)
	else:
		boss.position = Vector2((length - 8) * 16, BASE_ROW * 16 - 17)
		if cfg.boss_hp > 45:                      # niveau 2 : scarabée plus agressif
			boss.walk_speed = 50.0
			boss.attack_delay = 1.8
			boss.plasma_count = 4

	# --- joueur, devant, départ, arrivée, zone mortelle
	_instance(root, load(SCENES.player), "Player")
	front.name = "AvantPlan"
	root.add_child(front)
	front.owner = root
	var depart := _add(root, Marker2D.new(), "Depart") as Marker2D
	depart.position = Vector2(48, heights[3] * 16 - 16)
	var arrivee := _instance(root, load(SCENES.arrivee), "Arrivee")
	arrivee.position = Vector2((length - 5) * 16, BASE_ROW * 16)
	arrivee.locked = true
	var kz := _instance(root, load(SCENES.killzone), "KillZoneBas")
	var kz_shape := CollisionShape2D.new()
	kz_shape.name = "CollisionShape2D"
	kz_shape.shape = WorldBoundaryShape2D.new()
	kz_shape.position = Vector2(0, 420)
	kz.add_child(kz_shape)
	kz_shape.owner = root

	_build_interface(root)
	_instance(root, load(SCENES.hud), "HUD")
	_instance(root, load(SCENES.pause), "PauseMenu")

	var packed := PackedScene.new()
	var err := packed.pack(root)
	if err == OK:
		err = ResourceSaver.save(packed, cfg.file)
	print("%s : %s  (%d colonnes, %d vagues, %d objets, arène x=%d)" % [cfg.file, error_string(err),
			length, w_index, p_index, arena_x0 * 16])
	root.free()


# ============================================================ ambiance en shaders
func _build_ambiance(root: Node, cfg: Dictionary) -> void:
	var theme: String = cfg.decor
	var back := _add(root, Node2D.new(), "AmbianceFond") as Node2D     # derrière le sol
	back.z_index = -1
	var props := _add(root, Node2D.new(), "Accessoires")               # torches, lianes
	var front := _add(root, Node2D.new(), "AmbianceDevant") as Node2D  # eau, brume, rayons, particules
	front.z_index = 9

	# eau : un rectangle par trou rempli d'eau
	var gaps := _water_gaps()
	var water_shader: Shader = load("res://assets/shaders/eau.gdshader")
	var mist_shader: Shader = load("res://assets/shaders/brume.gdshader")
	var fall_shader: Shader = load("res://assets/shaders/cascade.gdshader")
	for i in gaps.size():
		var g: Vector2i = gaps[i]
		var w := (g.y - g.x + 1) * 16 + 2
		var eau := _rect(front, "Eau_%d" % (i + 1), Vector2(g.x * 16 - 1, 22 * 16 - 4), Vector2(w, 76), water_shader)
		eau.material.set_shader_parameter("rect_size", Vector2(w, 76))
		eau.z_index = 1
		var mist := _rect(front, "Brume_%d" % (i + 1), Vector2(g.x * 16 - 24, 22 * 16 - 34), Vector2(w + 48, 44), mist_shader)
		mist.z_index = 2
		if i % 2 == 0 and g.y - g.x >= 5:                  # cascade lointaine qui tombe dans la rivière
			var cx := (g.x + g.y) * 8.0
			_rect(back, "Cascade_%d" % (i + 1), Vector2(cx - 12, 90), Vector2(24, 22 * 16 - 86), fall_shader)

	# torches (temple)
	var torch_scene: PackedScene = load("res://scenes/decor/torche.tscn")
	for i in torches.size():
		var torch := _instance(props, torch_scene, "Torche_%d" % (i + 1))
		torch.position = torches[i]

	# lianes qui se balancent
	var vine_scene: PackedScene = load("res://scenes/decor/liane.tscn")
	for i in vines.size():
		var vine := _instance(props, vine_scene, "Liane_%d" % (i + 1))
		vine.position = vines[i]

	# rayons de soleil à travers le feuillage
	if theme != "canyon":
		var ray_shader: Shader = load("res://assets/shaders/rayons.gdshader")
		var x := 30
		var n := 1
		while x < cfg.length - 10:
			var ray := _rect(front, "Rayons_%d" % n, Vector2(x * 16 - 60, 96), Vector2(170, 250), ray_shader)
			ray.material.set_shader_parameter("seed", rng.randf() * 50.0)
			ray.material.set_shader_parameter("color", Color(1, 0.95, 0.75) if theme == "ruines" else Color(1, 0.85, 0.55))
			x += rng.randi_range(38, 56)
			n += 1

	# particules : lucioles (ruines, canyon), feuilles (ruines), poussière dorée (temple)
	var glow: Texture2D = load("res://assets/sprites/fx/lueur.png")
	var leaf: Texture2D = load("res://assets/sprites/fx/feuille.png")
	var region := 0
	for x0 in range(0, cfg.length, 40):
		var center := Vector2((x0 + 20) * 16, (top_y(x0 + 20) - 50.0))
		if theme == "temple":
			_particles(front, "Poussiere_%d" % region, center, glow, Color(1, 0.9, 0.6, 0.7), 14, Vector2(320, 70), 6.0, 0.10, true)
		else:
			_particles(front, "Lucioles_%d" % region, center, glow, Color(0.85, 1, 0.45), 12, Vector2(320, 60), 4.0, 0.22, true)
		if theme == "ruines" and region % 2 == 0:
			var leaves := _particles(front, "Feuilles_%d" % region, Vector2(center.x, 100), leaf, Color(1, 1, 1), 8, Vector2(320, 10), 7.0, 1.0, false)
			leaves.gravity = Vector2(-6, 18)
			leaves.angular_velocity_min = -120.0
			leaves.angular_velocity_max = 120.0
		region += 1


func _water_gaps() -> Array:
	var out := []
	var start := -1
	var last := -10
	for x in water_cols:
		if x != last + 1:
			if start >= 0:
				out.append(Vector2i(start, last))
			start = x
		last = x
	if start >= 0:
		out.append(Vector2i(start, last))
	return out


func _rect(parent: Node, node_name: String, pos: Vector2, size: Vector2, shader: Shader) -> ColorRect:
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = shader
	rect.material = mat
	_add(parent, rect, node_name)
	rect.position = pos
	rect.size = size
	return rect


func _particles(parent: Node, node_name: String, pos: Vector2, tex: Texture2D, color: Color, amount: int,
		extents: Vector2, life: float, size: float, additive: bool) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	_add(parent, p, node_name)
	p.position = pos
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.texture = tex
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = extents
	p.direction = Vector2(0, -1)
	p.spread = 180.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 10.0
	p.scale_amount_min = size * 0.7
	p.scale_amount_max = size * 1.2
	p.color = color
	var ramp := Gradient.new()                      # apparaît, brille, s'éteint
	ramp.set_color(0, Color(1, 1, 1, 0))
	ramp.set_color(1, Color(1, 1, 1, 0))
	ramp.add_point(0.25, Color(1, 1, 1, 1))
	ramp.add_point(0.75, Color(1, 1, 1, 0.8))
	p.color_ramp = ramp
	if additive:
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		p.material = mat
	return p


func _nearest_ground(x: int) -> int:
	for d in 20:
		for xx in [x + d, x - d]:
			if xx > 2 and xx < heights.size() - 3 and heights[xx] >= 0:
				return xx
	return x


func _nearest_flat(x: int) -> int:
	for d in 40:
		for xx in [x + d, x - d]:
			if xx > 3 and xx < heights.size() - 4 and heights[xx] >= 0 and is_flat_ground(xx, 2):
				return xx
	return _nearest_ground(x)


func _build_interface(root: Node) -> void:
	var ui := _add(root, CanvasLayer.new(), "Interface")
	var msg := _add(ui, Label.new(), "Message") as Label
	msg.position = Vector2(42, 92)
	msg.size = Vector2(300, 24)
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg.add_theme_font_size_override("font_size", 16)
	msg.add_theme_color_override("font_color", Color(1, 0.9, 0.3))
	msg.add_theme_color_override("font_outline_color", Color.BLACK)
	msg.add_theme_constant_override("outline_size", 4)
	msg.text = "NIVEAU TERMINÉ !"
	var bar := _add(ui, Control.new(), "BarreBoss") as Control
	bar.position = Vector2(112, 196)
	bar.size = Vector2(160, 16)
	var nom := _add(bar, Label.new(), "Nom") as Label
	nom.add_theme_font_size_override("font_size", 8)
	nom.add_theme_color_override("font_outline_color", Color.BLACK)
	nom.add_theme_constant_override("outline_size", 2)
	nom.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nom.position = Vector2(0, -6)
	nom.size = Vector2(160, 10)
	nom.text = "BOSS"
	var gauge := _add(bar, ProgressBar.new(), "Jauge") as ProgressBar
	gauge.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.1, 0.05, 0.1, 0.85)
	bg.set_border_width_all(1)
	bg.border_color = Color.BLACK
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.85, 0.25, 0.15)
	gauge.add_theme_stylebox_override("background", bg)
	gauge.add_theme_stylebox_override("fill", fill)
	gauge.position = Vector2(0, 6)
	gauge.size = Vector2(160, 7)
	gauge.custom_minimum_size = Vector2(160, 7)


func _add(parent: Node, node: Node, node_name: String) -> Node:
	node.name = node_name
	parent.add_child(node)
	node.owner = parent if parent.owner == null else parent.owner
	return node


func _instance(parent: Node, scene: PackedScene, node_name: String) -> Node:
	var node := scene.instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
	node.name = node_name
	parent.add_child(node)
	node.owner = parent if parent.owner == null else parent.owner
	return node
