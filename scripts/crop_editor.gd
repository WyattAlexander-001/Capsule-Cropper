extends Control

signal crop_changed
signal browse_requested

var source: Image
var texture: ImageTexture
var output_size := Vector2i(600, 900)
var fit_mode := false
var blur_background := false
var blur_amount := 30.0
var zoom := 1.0
var center := Vector2(0.5, 0.5)
var dragging := false
var image_rect := Rect2()
var drop_hint: Label

func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	drop_hint = Label.new()
	drop_hint.text = "Drop an image here, click to browse, or press Ctrl+V"
	drop_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	drop_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	drop_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	drop_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drop_hint.add_theme_font_size_override("font_size", 18)
	add_child(drop_hint)
	drop_hint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func set_source(image: Image) -> void:
	source = image
	texture = ImageTexture.create_from_image(image)
	drop_hint.hide()
	mouse_default_cursor_shape = Control.CURSOR_ARROW
	reset_crop()

func reset_crop() -> void:
	zoom = 1.0
	center = Vector2(0.5, 0.5)
	queue_redraw()
	crop_changed.emit()

func crop_rect() -> Rect2i:
	if source == null or source.is_empty():
		return Rect2i()
	var source_size := Vector2(source.get_size())
	var aspect := float(output_size.x) / float(output_size.y)
	var crop := source_size
	if source_size.x / source_size.y > aspect:
		crop.x = source_size.y * aspect
	else:
		crop.y = source_size.x / aspect
	crop /= zoom
	# Integer bounds are shared by the overlay, preview and export.
	var width := clampi(roundi(crop.x), 1, int(source_size.x))
	var height := clampi(roundi(crop.y), 1, int(source_size.y))
	var x := clampi(roundi(center.x * source_size.x - width / 2.0), 0, int(source_size.x) - width)
	var y := clampi(roundi(center.y * source_size.y - height / 2.0), 0, int(source_size.y) - height)
	return Rect2i(x, y, width, height)

func make_crop(target_size := Vector2i.ZERO) -> Image:
	if source == null or source.is_empty():
		return null
	var target := output_size if target_size == Vector2i.ZERO else target_size
	if fit_mode:
		var scale_factor := minf(float(target.x) / source.get_width(), float(target.y) / source.get_height())
		var fitted := source.duplicate() as Image
		fitted.resize(maxi(1, roundi(source.get_width() * scale_factor)), maxi(1, roundi(source.get_height() * scale_factor)), Image.INTERPOLATE_LANCZOS)
		fitted.convert(Image.FORMAT_RGBA8)
		var offset := Vector2i(Vector2(target - fitted.get_size()) / 2.0)
		var canvas: Image
		if blur_background:
			# A centered fill of the source sits behind the complete image.
			var source_size := Vector2(source.get_size())
			var aspect := float(output_size.x) / output_size.y
			var background_size := source_size
			if source_size.x / source_size.y > aspect:
				background_size.x = source_size.y * aspect
			else:
				background_size.y = source_size.x / aspect
			var region_size := Vector2i(maxi(1, roundi(background_size.x)), maxi(1, roundi(background_size.y)))
			var region := Rect2i(Vector2i(Vector2(source.get_size() - region_size) / 2.0), region_size)
			canvas = source.get_region(region)
			canvas.convert(Image.FORMAT_RGBA8)
			# Use the same intermediate image for preview and export. A fixed
			# reference size makes blur strength proportional to the canvas,
			# rather than to the number of pixels in the rendered output.
			if blur_amount > 0.0:
				var longest_side := 512.0 / (1.0 + blur_amount * 0.35)
				var intermediate_scale := longest_side / maxf(output_size.x, output_size.y)
				var blur_size := Vector2i(maxi(1, roundi(output_size.x * intermediate_scale)), maxi(1, roundi(output_size.y * intermediate_scale)))
				canvas.resize(blur_size.x, blur_size.y, Image.INTERPOLATE_LANCZOS)
			canvas.resize(target.x, target.y, Image.INTERPOLATE_BILINEAR)
			canvas.blend_rect(fitted, Rect2i(Vector2i.ZERO, fitted.get_size()), offset)
		else:
			canvas = Image.create(target.x, target.y, false, Image.FORMAT_RGBA8)
			canvas.fill(Color.TRANSPARENT)
			canvas.blit_rect(fitted, Rect2i(Vector2i.ZERO, fitted.get_size()), offset)
		return canvas
	var result := source.get_region(crop_rect())
	result.resize(target.x, target.y, Image.INTERPOLATE_LANCZOS)
	return result

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("171a21"))
	if texture == null:
		return
	var available := size - Vector2(32, 32)
	var scale_factor: float = minf(available.x / texture.get_width(), available.y / texture.get_height())
	var display_size := Vector2(texture.get_size()) * scale_factor
	image_rect = Rect2((size - display_size) / 2.0, display_size)
	draw_texture_rect(texture, image_rect, false)
	if fit_mode:
		draw_rect(image_rect, Color("66c0f4"), false, 2.0)
		return
	var region := crop_rect()
	var selection := Rect2(image_rect.position + Vector2(region.position) * scale_factor, Vector2(region.size) * scale_factor)
	var shade := Color(0, 0, 0, 0.62)
	draw_rect(Rect2(image_rect.position, Vector2(image_rect.size.x, selection.position.y - image_rect.position.y)), shade)
	draw_rect(Rect2(Vector2(image_rect.position.x, selection.end.y), Vector2(image_rect.size.x, image_rect.end.y - selection.end.y)), shade)
	draw_rect(Rect2(Vector2(image_rect.position.x, selection.position.y), Vector2(selection.position.x - image_rect.position.x, selection.size.y)), shade)
	draw_rect(Rect2(Vector2(selection.end.x, selection.position.y), Vector2(image_rect.end.x - selection.end.x, selection.size.y)), shade)
	draw_rect(selection, Color("66c0f4"), false, 2.0)
	for i in range(1, 3):
		var x: float = selection.position.x + selection.size.x * i / 3.0
		var y: float = selection.position.y + selection.size.y * i / 3.0
		draw_line(Vector2(x, selection.position.y), Vector2(x, selection.end.y), Color(1, 1, 1, 0.45))
		draw_line(Vector2(selection.position.x, y), Vector2(selection.end.x, y), Color(1, 1, 1, 0.45))

func _gui_input(event: InputEvent) -> void:
	if source == null:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			accept_event()
			browse_requested.emit()
		return
	if fit_mode:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			dragging = event.pressed
		elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			zoom = clampf(zoom * (1.1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.1), 1.0, 10.0)
			queue_redraw()
			crop_changed.emit()
			accept_event()
	elif event is InputEventMouseMotion and dragging and image_rect.size.x > 0:
		center += event.relative / image_rect.size
		center = center.clamp(Vector2.ZERO, Vector2.ONE)
		queue_redraw()
		crop_changed.emit()
