extends "res://scripts/tests/test_player.gd"

@onready var sol: TileMapLayer = $Sol


func _ready() -> void:
	super()
	var cell := sol.tile_set.tile_size
	var used := sol.get_used_rect()
	var area := Rect2i(used.position * cell, used.size * cell)
	area = area.grow_side(SIDE_TOP, 160)
	area = area.grow_side(SIDE_BOTTOM, -16)
	player.set_camera_limits(area)
