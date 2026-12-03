extends SceneTree
## Ajoute les autoloads Geek et Arcade et les commandes manette/borne au projet.
## Lancer depuis src :  godot --headless -s ../outils/config_arcade.gd

func joy_button(index: int) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.device = -1                      # toutes les manettes
	e.button_index = index
	return e

func joy_axis(axis: int, value: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.device = -1
	e.axis = axis
	e.axis_value = value
	return e

func key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.device = -1
	e.physical_keycode = code
	return e

func add_events(action: String, events: Array) -> void:
	var path := "input/" + action
	var data: Dictionary = ProjectSettings.get_setting(path, {"deadzone": 0.2, "events": []})
	var list: Array = data["events"]
	for e in events:
		var dup := false
		for old in list:
			if old.get_class() == e.get_class() and old.as_text() == e.as_text():
				dup = true
		if not dup:
			list.append(e)
	data["events"] = list
	ProjectSettings.set_setting(path, data)

func _initialize() -> void:
	ProjectSettings.set_setting("autoload/Arcade", "*res://autoload/arcade.gd")
	ProjectSettings.set_setting("autoload/Geek", "*res://autoload/geek.gd")
	# Joystick et boutons de la borne (vus comme une manette)
	add_events("Left", [joy_button(JOY_BUTTON_DPAD_LEFT), joy_axis(JOY_AXIS_LEFT_X, -1.0)])
	add_events("Right", [joy_button(JOY_BUTTON_DPAD_RIGHT), joy_axis(JOY_AXIS_LEFT_X, 1.0)])
	add_events("Up", [joy_button(JOY_BUTTON_DPAD_UP), joy_axis(JOY_AXIS_LEFT_Y, -1.0)])
	add_events("Down", [joy_button(JOY_BUTTON_DPAD_DOWN), joy_axis(JOY_AXIS_LEFT_Y, 1.0)])
	add_events("Shoot", [joy_button(JOY_BUTTON_X), joy_button(JOY_BUTTON_A)])
	add_events("Jump", [joy_button(JOY_BUTTON_B)])
	add_events("grenade", [joy_button(JOY_BUTTON_Y)])
	add_events("Pause Play", [joy_button(JOY_BUTTON_START)])
	# Quitter sur la borne : HOTKEY (Select) maintenu + QUIT (Start)
	add_events("hotkey", [joy_button(JOY_BUTTON_BACK), key(KEY_H)])
	add_events("Quit", [joy_button(JOY_BUTTON_START)])
	print("save: ", error_string(ProjectSettings.save()))
	quit()
