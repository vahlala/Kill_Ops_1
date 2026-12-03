extends CanvasLayer
## Autoload Geek : outils de développeur, disponibles partout.
##   F12 (Debug_stats) : overlay de performances — FPS, temps d'image, mémoire
##        actuelle / minimale / maximale, mémoire vidéo, nœuds, objets, appels
##        de dessin, balles actives, chronomètre de partie.
##   F11 (Debug_draw)  : mode debug visuel — boîtes de collision, rayons (RayCast2D),
##        vecteurs de vitesse, forces des boids et du steering (voir debug_draw.gd).
## Les deux touches marchent aussi en pause (process_mode ALWAYS).

const REFRESH := 0.25          # mise à jour du texte (s) : lisible sans clignoter
const MB := 1024.0 * 1024.0

var stats_visible: bool = false
var draw_enabled: bool = false

var _mem_min: float = INF
var _mem_max: float = 0.0
var _timer: float = 0.0
var _panel: PanelContainer
var _label: Label
var _drawer: Node2D


func _ready() -> void:
	layer = 99                                   # au-dessus du HUD et des menus
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_overlay()


func _build_overlay() -> void:
	_panel = PanelContainer.new()
	_panel.position = Vector2(4, 32)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0.62)
	style.border_color = Color(0.3, 1, 0.5, 0.8)
	style.set_border_width_all(1)
	style.set_content_margin_all(3)
	_panel.add_theme_stylebox_override("panel", style)
	_label = Label.new()
	_label.add_theme_font_size_override("font_size", 8)
	_label.add_theme_color_override("font_color", Color(0.75, 1, 0.75))
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 2)
	_label.add_theme_constant_override("line_spacing", -4)   # compact : on doit voir le jeu
	_panel.add_child(_label)
	add_child(_panel)
	_panel.hide()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("Debug_stats"):
		stats_visible = not stats_visible
		_panel.visible = stats_visible
		_update_text()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("Debug_draw"):
		draw_enabled = not draw_enabled
		_apply_debug_draw()
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	# La mémoire est suivie en permanence, même overlay caché : le min / max
	# couvre toute la session.
	var mem := OS.get_static_memory_usage() / MB
	_mem_min = minf(_mem_min, mem)
	_mem_max = maxf(_mem_max, mem)
	if draw_enabled:
		_apply_debug_draw()                      # recrée le dessinateur après un changement de scène
	if not stats_visible:
		return
	_timer -= delta
	if _timer <= 0.0:
		_timer = REFRESH
		_update_text()


func _update_text() -> void:
	var fps := Engine.get_frames_per_second()
	var frame_ms := Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var mem := OS.get_static_memory_usage() / MB
	var video := Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / MB
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	var objects := int(Performance.get_monitor(Performance.OBJECT_COUNT))
	var draws := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var t := int(GameState.play_time)
	var scene := get_tree().current_scene
	var lines := [
		"FPS %d (%.1f ms)" % [fps, frame_ms],
		"Mém. %.1f Mo  min %.1f  max %.1f" % [mem, _mem_min, _mem_max],
		"Vidéo %.1f Mo  dessins %d" % [video, draws],
		"Nœuds %d  objets %d" % [nodes, objects],
		"Balles %d/%d  chrono %02d:%02d" % [_active_bullets(), BulletPool.get_child_count(), t / 60, t % 60],
		"%s  borne : %s" % [scene.name if scene else "-", "oui" if Arcade.is_on_arcade() else "non"],
	]
	if draw_enabled:
		lines.append("F11 : vert joueur, rouge ennemis,")
		lines.append("jaune balles, cyan objets, rose zones")
	_label.text = "\n".join(lines)


func _active_bullets() -> int:
	var n := 0
	for b in BulletPool.get_children():
		if b is CanvasItem and b.visible:
			n += 1
	return n


func _apply_debug_draw() -> void:
	var scene := get_tree().current_scene
	# Les essaims ont déjà leur propre dessin (rayons de voisinage) : on l'active aussi.
	for swarm in get_tree().get_nodes_in_group("Essaim"):
		if "debug_draw" in swarm and swarm.debug_draw != draw_enabled:
			swarm.debug_draw = draw_enabled
			swarm.queue_redraw()
	if not draw_enabled:
		if is_instance_valid(_drawer):
			_drawer.queue_free()
		_drawer = null
		return
	if scene and (not is_instance_valid(_drawer) or _drawer.get_parent() != scene):
		_drawer = preload("res://scripts/geek/debug_draw.gd").new()
		_drawer.name = "DebugDraw"
		scene.add_child(_drawer)
