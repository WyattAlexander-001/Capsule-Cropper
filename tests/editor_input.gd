extends SceneTree

var failures := 0

func _initialize() -> void:
	run_checks.call_deferred()

func run_checks() -> void:
	root.size = Vector2i(1360, 950)
	var app = load("res://scenes/main.tscn").instantiate()
	root.add_child(app)
	for frame in range(5):
		await process_frame

	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.pressed = true
	root.push_input(enter)
	check(not app.save_dialog.visible, "Enter leaves export closed with no image")

	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = app.editor.get_global_rect().get_center()
	click.pressed = true
	root.push_input(click)
	check(app.open_dialog.visible, "Clicking the empty drop area's center opens the file picker")
	app.open_dialog.hide()
	click.pressed = false
	root.push_input(click)

	var image := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	app.editor.set_source(image)
	click.pressed = true
	root.push_input(click)
	check(app.editor.dragging and not app.open_dialog.visible, "Clicking a loaded image starts a crop drag")
	click.pressed = false
	root.push_input(click)

	var width_field: LineEdit = app.width_input.get_line_edit()
	width_field.grab_focus()
	root.push_input(enter)
	check(not app.save_dialog.visible, "Enter leaves export closed while editing a dimension")
	width_field.release_focus()
	root.push_input(enter)
	check(app.save_dialog.visible, "Enter opens export with an image loaded")
	quit(1 if failures else 0)

func check(condition: bool, description: String) -> void:
	if condition:
		print("PASS: ", description)
	else:
		failures += 1
		printerr("FAIL: ", description)
