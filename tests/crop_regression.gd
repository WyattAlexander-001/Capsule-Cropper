extends SceneTree

var failures := 0

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var editor := preload("res://scripts/crop_editor.gd").new()
	root.add_child(editor)
	var source := Image.create(128, 64, false, Image.FORMAT_RGBA8)
	source.fill(Color.RED)
	editor.output_size = Vector2i(30, 60)
	editor.set_source(source)
	check(editor.crop_rect() == Rect2i(48, 0, 32, 64), "centered portrait crop")
	editor.zoom = 2
	editor.center = Vector2(1, 0)
	check(editor.crop_rect() == Rect2i(112, 0, 16, 32), "zoom at upper right")
	check(editor.make_crop().get_size() == editor.output_size, "export dimensions")
	check(editor.make_crop(Vector2i(10, 20)).get_size() == Vector2i(10, 20), "preview dimensions")
	editor.fit_mode = true
	var fitted := editor.make_crop()
	check(fitted.get_pixel(0, 0).a == 0 and fitted.get_pixel(15, 30).r > 0.9, "transparent fit")
	editor.blur_background = true
	check(editor.make_crop().get_pixel(0, 0).r > 0.9, "blur fills padding")
	check(source.get_size() == Vector2i(128, 64), "source dimensions preserved")
	quit(1 if failures else 0)

func check(ok: bool, label: String) -> void:
	print("PASS: " if ok else "FAIL: ", label)
	if not ok:
		failures += 1
