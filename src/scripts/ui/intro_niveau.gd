extends Control
## Vidéo d'intro avant chaque niveau (fichier .ogv, codec Theora, lu par VideoStreamPlayer).
## À la fin de la vidéo, ou si le joueur appuie sur J / Sauter / Entrée / Échap,
## on charge le niveau. Sans vidéo (fichier absent), on passe directement au niveau.

@onready var video: VideoStreamPlayer = $Video
@onready var hint: Label = $Passer

var _leaving: bool = false
var _time: float = 0.0


func _ready() -> void:
	Audio.stop_music()                         # la vidéo a sa propre bande-son
	var info := GameState.get_level_info()
	if not ResourceLoader.exists(info.video):
		_start_level.call_deferred()
		return
	video.stream = load(info.video)
	video.finished.connect(_start_level)
	video.play()


func _process(delta: float) -> void:
	_time += delta
	hint.visible = _time > 1.0 and int(_time * 2.0) % 2 == 0     # clignote après 1 s


func _unhandled_input(event: InputEvent) -> void:
	if _time < 0.4:
		return                                 # évite de passer la vidéo avec la touche du menu
	for action in ["Shoot", "Jump", "ui_accept", "ui_cancel", "Pause Play"]:
		if InputMap.has_action(action) and event.is_action_pressed(action):
			get_viewport().set_input_as_handled()
			_start_level()
			return


func _start_level() -> void:
	if _leaving:
		return
	_leaving = true
	video.stop()
	get_tree().change_scene_to_file(GameState.get_level_info().scene)
