extends Node
## Autoload Arcade : tout ce qui change quand le jeu tourne sur la borne d'arcade.
##
## is_on_arcade() : la borne lance le jeu depuis RetroPie, donc le chemin de
## l'exécutable contient « retropie » (convention du cours). Le préréglage d'export
## « Borne arcade » ajoute aussi la fonctionnalité « arcade », et l'argument
## --arcade permet de simuler la borne sur un PC :
##     Godot_v4.7.2 --path src -- --arcade
##
## Sur la borne : plein écran, curseur caché.
## Quitter : maintenir HOTKEY (bouton Select) + appuyer sur QUIT (bouton Start),
## comme dans RetroPie. Sur PC, Ctrl+Q quitte aussi.

const ARCADE_MARKER := "retropie"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS      # on peut quitter même en pause
	if is_on_arcade():
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		Input.mouse_mode = Input.MOUSE_MODE_HIDDEN


func is_on_arcade() -> bool:
	return OS.get_executable_path().to_lower().contains(ARCADE_MARKER) \
			or OS.has_feature("arcade") \
			or "--arcade" in OS.get_cmdline_user_args()


func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("Quit"):
		return
	var keyboard_combo: bool = event is InputEventKey and event.ctrl_pressed      # Ctrl+Q sur PC
	if keyboard_combo or Input.is_action_pressed("hotkey"):
		get_viewport().set_input_as_handled()
		get_tree().quit()
