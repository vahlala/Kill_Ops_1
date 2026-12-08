extends Node

const ARCADE_MARKER := "retropie"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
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
	var keyboard_combo: bool = event is InputEventKey and event.ctrl_pressed
	if keyboard_combo or Input.is_action_pressed("hotkey"):
		get_viewport().set_input_as_handled()
		get_tree().quit()
