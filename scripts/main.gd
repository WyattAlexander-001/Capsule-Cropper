extends Control

const CropEditor = preload("res://scripts/crop_editor.gd")
const WebImageIO = preload("res://scripts/web_image_io.gd")
var web_io: WebImageIO

const PRESETS = [
	["Steam · Personal Library", "", Vector2i.ZERO, ""],
	["", "Library Capsule", Vector2i(600, 900), "Portrait cover in your Steam library."],
	["", "Library Hero", Vector2i(3840, 1240), "Wide background at the top of a game's library page."],
	["", "Library Header", Vector2i(920, 430), "Landscape artwork used in Steam library views."],
	["", "Library Logo", Vector2i(1280, 720), "A starting canvas for the transparent PNG logo layered over the Library Hero."],
	["", "Steam App Icon", Vector2i(184, 184), "JPEG icon for compact Steam views, including the library list."],
	["", "Steam Shortcut Icon", Vector2i(256, 256), "PNG artwork for a desktop shortcut."],
	["", "Steam Shortcut Icon", Vector2i(512, 512), "Larger PNG artwork for a desktop shortcut."],
	["Steam · Game Development", "", Vector2i.ZERO, ""],
	["", "Header Capsule", Vector2i(920, 430), "Landscape capsule used on Steam store pages and lists."],
	["", "Main Capsule", Vector2i(1232, 706), "Large capsule used in prominent Steam store placements."],
	["", "Small Capsule", Vector2i(462, 174), "Small landscape capsule used in Steam store lists and search."],
	["", "Vertical Capsule", Vector2i(748, 896), "Portrait capsule used in selected Steam store placements."],
	["Desktop & Gaming", "", Vector2i.ZERO, ""],
	["", "Profile Picture", Vector2i(512, 512), "Square avatar for profiles."],
	["", "Stream Deck Icon", Vector2i(144, 144), "Square artwork for a Stream Deck key."],
	["", "1080p Wallpaper", Vector2i(1920, 1080), "Desktop wallpaper for a 1920 × 1080 display."],
	["", "4K Wallpaper", Vector2i(3840, 2160), "Desktop wallpaper for a 3840 × 2160 display."],
]
var editor
var preview: TextureRect
var preset: OptionButton
var width_input: SpinBox
var height_input: SpinBox
var status: Label
var info: Label
var loaded_file: Label
var open_dialog: FileDialog
var save_dialog: FileDialog
var source_path := ""
var updating := false
var preview_timer: Timer
var settings := ConfigFile.new()
var preset_sizes: Array = []
var custom_index := 0
var custom_presets: Dictionary = {}
var preset_name: LineEdit
var preset_dialog: ConfirmationDialog
var quality: SpinBox
var export_format: OptionButton
var webp_lossy: CheckBox
var mode: OptionButton
var blur_row: HBoxContainer
var blur_slider: HSlider
var blur_value: Label
var body: BoxContainer
var sidebar: VBoxContainer
var editor_title: Label
var page_scroll: ScrollContainer
var preview_bg: ColorRect
var preview_checkerboard: ImageTexture
var preview_has_transparency := false
var source_panel: VBoxContainer
var title: Label
var header: BoxContainer
var export_button: Button
var guide: VBoxContainer
var editor_tab: Button
var guide_tab: Button

func _ready() -> void:
	if settings.load("user://settings.cfg") != OK and not OS.has_feature("web"):
		# Preserve settings created before the app was renamed.
		var godot_dir := "godot" if OS.get_name() in ["Linux", "FreeBSD", "NetBSD", "OpenBSD", "BSD"] else "Godot"
		var old_settings := OS.get_data_dir().path_join(godot_dir).path_join("app_userdata").path_join("Capsule Forge").path_join("settings.cfg")
		if settings.load(old_settings) == OK:
			settings.save("user://settings.cfg")
	custom_presets = settings.get_value("presets", "custom", {})
	_build_ui()
	if OS.has_feature("web"):
		web_io = WebImageIO.new()
		web_io.loaded.connect(_accept_image)
		web_io.failed.connect(func(message: String): status.text = message)
		web_io.start()
		export_button.tooltip_text = "Download the crop (Enter)"
	else:
		DisplayServer.set_icon((load("res://images/app_icon_rounded.png") as Texture2D).get_image())
	resized.connect(_update_layout)
	_update_layout()
	get_window().files_dropped.connect(_files_dropped)
	set_process_unhandled_key_input(true)

func _style_box(color: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(6)
	box.content_margin_left = 10
	box.content_margin_right = 10
	box.content_margin_top = 6
	box.content_margin_bottom = 6
	return box

func _build_ui() -> void:
	var app_theme := Theme.new()
	app_theme.set_color("font_color", "Label", Color("c7d5e0"))
	app_theme.set_color("font_color", "Button", Color("c7d5e0"))
	app_theme.set_color("font_hover_color", "Button", Color.WHITE)
	app_theme.set_color("font_pressed_color", "Button", Color.WHITE)
	app_theme.set_stylebox("normal", "Button", _style_box(Color("2a475e")))
	app_theme.set_stylebox("hover", "Button", _style_box(Color("3d6b89")))
	app_theme.set_stylebox("pressed", "Button", _style_box(Color("1b6f9c")))
	theme = app_theme
	var bg := ColorRect.new()
	bg.color = Color("121a26")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		margin.add_theme_constant_override(side, 18)
	add_child(margin)
	page_scroll = ScrollContainer.new()
	page_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	margin.add_child(page_scroll)
	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 16)
	page_scroll.add_child(root)
	header = BoxContainer.new()
	header.add_theme_constant_override("separation", 12)
	header.alignment = BoxContainer.ALIGNMENT_CENTER
	root.add_child(header)
	var branding := HBoxContainer.new()
	branding.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	branding.add_theme_constant_override("separation", 12)
	header.add_child(branding)
	var app_icon := TextureRect.new()
	app_icon.texture = load("res://images/app_icon_rounded.png")
	app_icon.custom_minimum_size = Vector2(36, 36)
	app_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	app_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	branding.add_child(app_icon)
	title = Label.new()
	title.text = "Capsule Cropper"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color("66c0f4"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	branding.add_child(title)
	var import_actions := HBoxContainer.new()
	import_actions.add_theme_constant_override("separation", 8)
	header.add_child(import_actions)
	_add_button(import_actions, "Open Image", _open, "Open an image (Ctrl+O)")
	_add_button(import_actions, "Paste", _paste, "Paste image pixels (Ctrl+V)")
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	root.add_child(tabs)
	editor_tab = Button.new()
	editor_tab.text = "Crop Editor"
	editor_tab.pressed.connect(_show_editor)
	tabs.add_child(editor_tab)
	guide_tab = Button.new()
	guide_tab.text = "Capsule Guide"
	guide_tab.pressed.connect(_show_guide)
	tabs.add_child(guide_tab)
	body = BoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)
	root.add_child(body)
	var source_card := PanelContainer.new()
	source_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	source_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var source_style := _style_box(Color("1b2838"))
	source_style.set_corner_radius_all(10)
	source_style.content_margin_left = 14
	source_style.content_margin_right = 14
	source_style.content_margin_top = 14
	source_style.content_margin_bottom = 14
	source_card.add_theme_stylebox_override("panel", source_style)
	body.add_child(source_card)
	source_panel = VBoxContainer.new()
	source_panel.add_theme_constant_override("separation", 10)
	source_card.add_child(source_panel)
	editor_title = Label.new()
	editor_title.text = "Source  /  Drag the crop to reposition · Scroll to zoom"
	source_panel.add_child(editor_title)
	editor = CropEditor.new()
	editor.size_flags_vertical = Control.SIZE_EXPAND_FILL
	editor.custom_minimum_size = Vector2(160, 160)
	source_panel.add_child(editor)
	editor.crop_changed.connect(_crop_changed)
	editor.browse_requested.connect(_open)
	var source_details := HBoxContainer.new()
	source_details.add_theme_constant_override("separation", 12)
	source_panel.add_child(source_details)
	info = Label.new()
	info.clip_text = true
	info.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_stretch_ratio = 2.0
	info.text = "No Image Loaded"
	source_details.add_child(info)
	loaded_file = Label.new()
	loaded_file.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	loaded_file.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	loaded_file.clip_text = true
	loaded_file.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	loaded_file.hide()
	source_details.add_child(loaded_file)
	var sidebar_card := PanelContainer.new()
	sidebar_card.add_theme_stylebox_override("panel", source_style.duplicate())
	body.add_child(sidebar_card)
	sidebar = VBoxContainer.new()
	sidebar.custom_minimum_size.x = 320
	sidebar.add_theme_constant_override("separation", 10)
	sidebar_card.add_child(sidebar)
	var settings_panel := VBoxContainer.new()
	settings_panel.add_theme_constant_override("separation", 9)
	sidebar.add_child(settings_panel)
	_add_label(settings_panel, "Output Settings", 17).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_add_label(settings_panel, "Preset", 13)
	preset = OptionButton.new()
	preset.fit_to_longest_item = false
	_populate_presets()
	preset.item_selected.connect(_preset_selected)
	settings_panel.add_child(preset)
	var dimensions := HBoxContainer.new()
	settings_panel.add_child(dimensions)
	width_input = _dimension_control(dimensions, "Width", 600)
	height_input = _dimension_control(dimensions, "Height", 900)
	var preset_actions := HBoxContainer.new()
	settings_panel.add_child(preset_actions)
	_add_button(preset_actions, "Save Preset", _save_preset_dialog, "Save the current dimensions as a custom preset", true)
	_add_button(preset_actions, "Delete Preset", _delete_preset, "Delete the selected custom preset", true)
	var mode_row := HBoxContainer.new()
	settings_panel.add_child(mode_row)
	_add_label(mode_row, "Mode", 13).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mode = OptionButton.new()
	mode.add_item("Crop to Fill")
	mode.add_item("Fit with Transparency")
	mode.add_item("Fit with Blur")
	mode.tooltip_text = "Crop fills the output. Fit preserves the entire image with transparent or blurred padding."
	mode.item_selected.connect(_mode_selected)
	mode_row.add_child(mode)
	blur_row = HBoxContainer.new()
	blur_row.visible = false
	settings_panel.add_child(blur_row)
	_add_label(blur_row, "Blur", 13)
	blur_slider = HSlider.new()
	blur_slider.min_value = 0
	blur_slider.max_value = 100
	blur_slider.step = 1
	blur_slider.value = 30
	blur_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	blur_slider.tooltip_text = "Adjust the softness of the background."
	blur_slider.value_changed.connect(_blur_changed)
	blur_row.add_child(blur_slider)
	blur_value = Label.new()
	blur_value.text = "30"
	blur_row.add_child(blur_value)
	var actions := HBoxContainer.new()
	settings_panel.add_child(actions)
	_add_button(actions, "Reset Crop", _reset, "Reset crop position and zoom (R)", true)
	_add_button(actions, "Rotate", _rotate, "Rotate the image 90° clockwise", true)
	_add_button(actions, "Flip", _flip, "Flip the image horizontally", true)
	var format_row := HBoxContainer.new()
	settings_panel.add_child(format_row)
	_add_label(format_row, "Export Format", 13).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	export_format = OptionButton.new()
	export_format.add_item("PNG")
	export_format.add_item("JPEG")
	export_format.add_item("WebP")
	export_format.tooltip_text = "Choose the default format for Export as. PNG is lossless."
	export_format.item_selected.connect(_export_format_selected)
	format_row.add_child(export_format)
	var dropdown_width := maxf(mode.get_combined_minimum_size().x, export_format.get_combined_minimum_size().x)
	mode.custom_minimum_size.x = dropdown_width
	export_format.custom_minimum_size.x = dropdown_width
	webp_lossy = CheckBox.new()
	webp_lossy.text = "Lossy WebP"
	webp_lossy.tooltip_text = "Use smaller lossy WebP files; turn off for lossless WebP."
	webp_lossy.visible = false
	settings_panel.add_child(webp_lossy)
	var quality_row := HBoxContainer.new()
	settings_panel.add_child(quality_row)
	_add_label(quality_row, "JPEG / Lossy WebP Quality", 13).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quality = SpinBox.new()
	quality.min_value = 1
	quality.max_value = 100
	quality.value = 95
	quality.tooltip_text = "Quality from 1 to 100 for JPEG and lossy WebP. PNG and lossless WebP do not use this setting."
	quality_row.add_child(quality)
	_add_label(sidebar, "Live Preview", 17).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	preview_bg = ColorRect.new()
	preview_bg.color = Color("171a21")
	preview_bg.custom_minimum_size = Vector2(100, 170)
	preview_bg.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	preview_bg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var checker_tile := Image.create(20, 20, false, Image.FORMAT_RGB8)
	checker_tile.fill(Color("bcbcbc"))
	checker_tile.fill_rect(Rect2i(10, 0, 10, 10), Color("777777"))
	checker_tile.fill_rect(Rect2i(0, 10, 10, 10), Color("777777"))
	preview_checkerboard = ImageTexture.create_from_image(checker_tile)
	preview_bg.draw.connect(_draw_preview_checkerboard)
	sidebar.add_child(preview_bg)
	preview = TextureRect.new()
	preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.resized.connect(preview_bg.queue_redraw)
	preview.draw.connect(_draw_preview_outline)
	preview_bg.add_child(preview)
	export_button = Button.new()
	export_button.text = "Export"
	export_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	export_button.tooltip_text = "Choose an export path (Enter or Ctrl+S)"
	export_button.pressed.connect(_export_as)
	export_button.add_theme_stylebox_override("normal", _style_box(Color("1a6c99")))
	export_button.add_theme_stylebox_override("hover", _style_box(Color("2688b9")))
	export_button.custom_minimum_size.y = 42
	export_button.size_flags_vertical = Control.SIZE_SHRINK_END
	var export_margin := MarginContainer.new()
	export_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	export_margin.add_theme_constant_override("margin_top", 8)
	sidebar.add_child(export_margin)
	export_margin.add_child(export_button)
	guide = _build_guide()
	guide.visible = false
	root.add_child(guide)
	_set_tab_style()
	status = Label.new()
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var status_margin := MarginContainer.new()
	status_margin.add_theme_constant_override("margin_right", 14)
	root.add_child(status_margin)
	status_margin.add_child(status)
	open_dialog = FileDialog.new()
	open_dialog.access = FileDialog.ACCESS_FILESYSTEM
	open_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	open_dialog.title = "Open Image"
	open_dialog.filters = PackedStringArray(["*.png, *.jpg, *.jpeg, *.webp, *.bmp; Images"])
	open_dialog.file_selected.connect(_load_path)
	add_child(open_dialog)
	save_dialog = FileDialog.new()
	save_dialog.access = FileDialog.ACCESS_FILESYSTEM
	save_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	save_dialog.title = "Export Crop"
	save_dialog.filters = PackedStringArray(["*.png; PNG image", "*.jpg, *.jpeg; JPEG image", "*.webp; WebP image"])
	save_dialog.file_selected.connect(_save)
	add_child(save_dialog)
	preset_dialog = ConfirmationDialog.new()
	preset_dialog.title = "Save Custom Preset"
	preset_name = LineEdit.new()
	preset_name.placeholder_text = "Preset name"
	preset_dialog.add_child(preset_name)
	preset_dialog.register_text_enter(preset_name)
	preset_dialog.confirmed.connect(_save_preset)
	add_child(preset_dialog)
	preview_timer = Timer.new()
	preview_timer.one_shot = true
	preview_timer.wait_time = 0.12
	preview_timer.timeout.connect(_update_preview)
	add_child(preview_timer)

func _build_guide() -> VBoxContainer:
	var content := VBoxContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 12)
	_guide_heading(content, "Capsule Guide", 22)
	_guide_text(content, "Match the artwork to where it appears in Steam. The examples below show each asset in context, alongside the dimensions to use when preparing your own artwork.")
	_guide_heading(content, "Steam Library", 17)
	_guide_entry(content, "Cover (Library Capsule)", "600 × 900 px",
		"The portrait cover identifies a game in the library.",
		preload("res://images/capsule_aka_cover.png"))
	_guide_entry(content, "Wide Cover (Library Header)", "920 × 430 px",
		"The landscape cover appears in library views such as Recent Games.",
		preload("res://images/wide_cover.png"))
	_guide_entry(content, "Background Image (Library Hero)", "3840 × 1240 px",
		"The background spans the top of a game's library details page. Steam layers the game logo over it.",
		preload("res://images/hero_aka_background.png"))
	_guide_entry(content, "Game Logo (Library Logo)", "1280 px wide and/or 720 px tall · Transparent PNG",
		"The game logo sits on top of the hero background. Use the 1280 × 720 preset as a starting canvas, or set custom dimensions to suit the logo's proportions while meeting Steam's width or height requirement.",
		preload("res://images/logo.png"))
	_guide_heading(content, "Steam Icons", 17)
	_guide_entry(content, "Game Icon (Steam App Icon)", "184 × 184 px · JPEG",
		"The game icon identifies a title in compact Steam views, including the library list shown here, chat favorites, and notifications.",
		preload("res://images/icons.png"))
	_guide_entry(content, "Desktop Icon (Steam Shortcut Icon)", "256 × 256 px or 512 × 512 px · PNG or ICO",
		"The shortcut icon identifies the game on the desktop. Steam can generate a Windows ICO file from the PNG you upload.")
	_guide_heading(content, "Steam Store", 17)
	_guide_entry(content, "Header Capsule", "920 × 430 px", "Appears at the top of a game's store page and in some recommendations and browsing views.")
	_guide_entry(content, "Main Capsule", "1232 × 706 px", "A large landscape image used in the main carousel at the top of the Steam store home page.")
	_guide_entry(content, "Small Capsule", "462 × 174 px", "A compact landscape image used in store lists and search results. Make the game logo legible at a small size.")
	_guide_entry(content, "Vertical Capsule", "748 × 896 px", "A portrait image that can appear in Steam sale and promotional pages.")
	_guide_heading(content, "Other Presets", 17)
	_guide_entry(content, "Profile Picture", "512 × 512 px", "A square image for an avatar or profile.")
	_guide_entry(content, "Stream Deck Icon", "144 × 144 px", "A small square image for a Stream Deck key.")
	_guide_entry(content, "1080p and 4K Wallpaper", "1920 × 1080 / 3840 × 2160 px", "Widescreen desktop backgrounds for 1080p and 4K displays.")
	_guide_heading(content, "Before You Publish", 17)
	_guide_text(content, "These dimensions are convenient presets. Steam's requirements and artwork rules can change; consult Steamworks before submitting game artwork. Cropping alone cannot ensure an asset meets its requirements.")
	for link_data in [["Steamworks: library assets", "https://partner.steamgames.com/doc/store/assets/libraryassets"], ["Steamworks: community and client icons", "https://partner.steamgames.com/doc/store/assets/community"], ["Steamworks: store assets", "https://partner.steamgames.com/doc/store/assets/standard"], ["Steamworks: artwork rules", "https://partner.steamgames.com/doc/store/assets/rules"]]:
		var link := LinkButton.new()
		link.text = link_data[0]
		link.uri = link_data[1]
		link.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		content.add_child(link)
	return content

func _guide_heading(parent: Node, text: String, font_size: int) -> void:
	var heading := Label.new()
	heading.text = text
	heading.add_theme_font_size_override("font_size", font_size)
	heading.add_theme_color_override("font_color", Color("66c0f4"))
	parent.add_child(heading)

func _guide_text(parent: Node, text: String) -> void:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)

func _guide_entry(parent: Node, entry_name: String, dimensions: String, description: String, example: Texture2D = null) -> void:
	var card := PanelContainer.new()
	var style := _style_box(Color("1b2838"))
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	card.add_theme_stylebox_override("panel", style)
	parent.add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	card.add_child(column)
	_guide_heading(column, entry_name, 16)
	var size_label := Label.new()
	size_label.text = dimensions
	size_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	size_label.add_theme_color_override("font_color", Color("9bb8cc"))
	column.add_child(size_label)
	_guide_text(column, description)
	if example != null:
		var illustration := TextureRect.new()
		illustration.texture = example
		illustration.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		illustration.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		illustration.custom_minimum_size.y = minf(220.0, example.get_height() * 900.0 / example.get_width())
		column.add_child(illustration)

func _show_editor() -> void:
	body.visible = true
	guide.visible = false
	page_scroll.scroll_vertical = 0
	_set_tab_style()

func _show_guide() -> void:
	body.visible = false
	guide.visible = true
	page_scroll.scroll_vertical = 0
	_set_tab_style()

func _set_tab_style() -> void:
	var active := _style_box(Color("1a6c99"))
	var inactive := _style_box(Color("2a475e"))
	editor_tab.add_theme_stylebox_override("normal", active if body.visible else inactive)
	guide_tab.add_theme_stylebox_override("normal", active if guide.visible else inactive)

func _update_layout() -> void:
	var compact := size.x < 900
	body.vertical = compact
	header.vertical = size.x < 500
	body.add_theme_constant_override("separation", 14 if compact else 20)
	sidebar.custom_minimum_size.x = 0 if compact else 320
	editor.custom_minimum_size.y = 280 if compact else 160
	preview_bg.custom_minimum_size.y = 200.0 if compact else clampf(size.y * 0.23, 150, 250)
	editor_title.text = "Source  /  Drag to position · Scroll to zoom" if not compact else "Source  /  Drag to position"
	title.add_theme_font_size_override("font_size", 18 if size.x < 650 else 22)

func _add_button(parent: Node, label: String, callback: Callable, tooltip := "", expand := false) -> void:
	var button := Button.new()
	button.text = label
	button.tooltip_text = tooltip
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	if expand:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(callback)
	parent.add_child(button)

func _add_label(parent: Node, label: String, font_size: int) -> Label:
	var item := Label.new()
	item.text = label
	item.add_theme_font_size_override("font_size", font_size)
	parent.add_child(item)
	return item

func _dimension_control(parent: Node, label: String, value: int) -> SpinBox:
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(column)
	_add_label(column, label + " (px)", 13)
	var input := SpinBox.new()
	input.min_value = 1
	input.max_value = 8192
	input.value = value
	input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	input.value_changed.connect(_dimensions_changed)
	column.add_child(input)
	return input

func _populate_presets() -> void:
	preset.clear()
	preset_sizes.clear()
	for entry in PRESETS:
		if entry[0] != "":
			preset.add_separator(entry[0])
			preset_sizes.append(null)
		else:
			var dimensions: Vector2i = entry[2]
			preset.add_item("%s  ·  %d × %d" % [entry[1], dimensions.x, dimensions.y])
			preset.set_item_tooltip(preset.item_count - 1, entry[3])
			preset_sizes.append(dimensions)
	preset.add_separator("Custom Presets")
	preset_sizes.append(null)
	custom_index = preset.item_count
	preset.add_item("Custom Dimensions")
	preset_sizes.append(null)
	for preset_label in custom_presets:
		var dimensions: Vector2i = custom_presets[preset_label]
		preset.add_item("%s  ·  %d × %d" % [preset_label, dimensions.x, dimensions.y])
		preset.set_item_tooltip(preset.item_count - 1, "Saved custom preset: " + str(preset_label))
		preset_sizes.append(dimensions)
	preset.select(1)

func _preset_selected(index: int) -> void:
	if preset_sizes[index] == null:
		return
	var dimensions: Vector2i = preset_sizes[index]
	updating = true
	width_input.value = dimensions.x
	height_input.value = dimensions.y
	updating = false
	_apply_dimensions()

func _dimensions_changed(_value: float) -> void:
	if updating:
		return
	preset.select(custom_index)
	_apply_dimensions()

func _save_preset_dialog() -> void:
	preset_name.text = ""
	preset_dialog.popup_centered(Vector2i(320, 100))
	preset_name.grab_focus()

func _save_preset() -> void:
	var preset_key := preset_name.text.strip_edges()
	if preset_key.is_empty():
		status.text = "Enter a name for the preset."
		return
	custom_presets[preset_key] = Vector2i(int(width_input.value), int(height_input.value))
	settings.set_value("presets", "custom", custom_presets)
	settings.save("user://settings.cfg")
	_populate_presets()
	var names := custom_presets.keys()
	preset.select(custom_index + 1 + names.find(preset_key))
	status.text = "Saved preset: " + preset_key

func _delete_preset() -> void:
	var index := preset.selected - custom_index - 1
	var names := custom_presets.keys()
	if index < 0 or index >= names.size():
		status.text = "Select a saved custom preset to delete it."
		return
	var preset_key: String = names[index]
	custom_presets.erase(preset_key)
	settings.set_value("presets", "custom", custom_presets)
	settings.save("user://settings.cfg")
	_populate_presets()
	preset.select(custom_index)
	status.text = "Deleted preset: " + preset_key

func _mode_selected(index: int) -> void:
	editor.fit_mode = index != 0
	editor.blur_background = index == 2
	blur_row.visible = index == 2
	editor.queue_redraw()
	_crop_changed()

func _blur_changed(value: float) -> void:
	editor.blur_amount = value
	blur_value.text = str(int(value))
	_crop_changed()

func _rotate() -> void:
	if editor.source == null:
		return
	editor.source.rotate_90(CLOCKWISE)
	editor.set_source(editor.source)

func _flip() -> void:
	if editor.source == null:
		return
	editor.source.flip_x()
	editor.set_source(editor.source)

func _apply_dimensions() -> void:
	editor.output_size = Vector2i(int(width_input.value), int(height_input.value))
	editor.queue_redraw()
	_crop_changed()

func _crop_changed() -> void:
	if editor.source == null:
		return
	var region: Rect2i = editor.crop_rect()
	info.text = "Source %d × %d  ·  Fits Entire Image" % [editor.source.get_width(), editor.source.get_height()] if editor.fit_mode else "Source %d × %d  ·  Crop %d × %d  ·  Zoom %.2f×" % [editor.source.get_width(), editor.source.get_height(), region.size.x, region.size.y, editor.zoom]
	preview_timer.start()

func _update_preview() -> void:
	if editor.source == null:
		return
	var target: Vector2 = Vector2(editor.output_size)
	var factor: float = minf(1.0, 512.0 / maxf(target.x, target.y))
	var image: Image = editor.make_crop(Vector2i(maxi(1, roundi(target.x * factor)), maxi(1, roundi(target.y * factor))))
	preview_has_transparency = image.detect_alpha() != Image.ALPHA_NONE
	preview.texture = ImageTexture.create_from_image(image)
	preview_bg.queue_redraw()

func _preview_bounds() -> Rect2:
	var texture_size := preview.texture.get_size()
	var scale_factor := minf(preview.size.x / texture_size.x, preview.size.y / texture_size.y)
	var fitted_size := texture_size * scale_factor
	return Rect2((preview.size - fitted_size) / 2.0, fitted_size)

func _draw_preview_checkerboard() -> void:
	if preview_has_transparency:
		preview_bg.draw_texture_rect(preview_checkerboard, _preview_bounds(), true)

func _draw_preview_outline() -> void:
	if preview.texture == null or mode.selected != 1:
		return
	preview.draw_rect(_preview_bounds(), Color("66c0f4"), false, -1.0)

func _exit_tree() -> void:
	if web_io:
		web_io.stop()

func _open() -> void:
	if web_io:
		web_io.request(false)
		return
	open_dialog.popup_centered_ratio(0.75)

func _load_path(path: String) -> bool:
	var image := Image.new()
	var error := image.load(path)
	if error != OK or image.is_empty():
		status.text = "Could not open image: %s (error %s)" % [path, error]
		return false
	_accept_image(image, path)
	return true

func _accept_image(image: Image, path: String) -> void:
	source_path = path
	editor.set_source(image)
	loaded_file.text = "Loaded " + path.get_file()
	loaded_file.tooltip_text = loaded_file.text
	loaded_file.show()
	status.text = ""

func _files_dropped(paths: PackedStringArray) -> void:
	if not paths.is_empty():
		if _load_path(paths[0]) and paths.size() > 1:
			status.text = "Opened the first dropped file"

func _paste() -> void:
	if web_io:
		web_io.request(true)
		return
	var image := DisplayServer.clipboard_get_image()
	if image == null or image.is_empty():
		status.text = "No clipboard image found. Copy image pixels, or open the file instead."
		return
	source_path = ""
	editor.set_source(image)
	loaded_file.hide()
	status.text = "Image pasted from clipboard"

func _reset() -> void:
	if editor.source != null:
		editor.reset_crop()

func _export_format_selected(index: int) -> void:
	webp_lossy.visible = index == 2

func _export_as() -> void:
	if editor.source == null:
		status.text = "Open or paste an image first."
		return
	var basename := source_path.get_file().get_basename() if not source_path.is_empty() else "clipboard"
	var extensions := ["png", "jpg", "webp"]
	var filters := ["*.png; PNG image", "*.jpg, *.jpeg; JPEG image", "*.webp; WebP image"]
	var selected_format := export_format.selected
	var filename := "%s_%dx%d.%s" % [basename, int(width_input.value), int(height_input.value), extensions[selected_format]]
	if web_io:
		if web_io.download(editor.make_crop(), filename, webp_lossy.button_pressed, quality.value / 100.0):
			status.text = "Download requested: " + filename
		else:
			status.text = "Could not encode the crop."
		return
	var directory: String = settings.get_value("export", "directory", "")
	if not directory.is_empty() and DirAccess.dir_exists_absolute(directory):
		save_dialog.current_dir = directory
	save_dialog.filters = PackedStringArray([filters[selected_format]])
	save_dialog.current_file = filename
	save_dialog.popup_centered_ratio(0.75)

func _save(path: String) -> void:
	if editor.source == null:
		return
	var extension := path.get_extension().to_lower()
	if extension.is_empty():
		path += ".png"
		extension = "png"
	if extension not in ["png", "jpg", "jpeg", "webp"]:
		status.text = "Choose a PNG, JPEG or WebP filename."
		return
	var image: Image = editor.make_crop()
	var error: Error
	match extension:
		"jpg", "jpeg":
			error = image.save_jpg(path, quality.value / 100.0)
		"webp":
			error = image.save_webp(path, webp_lossy.button_pressed, quality.value / 100.0)
		_:
			error = image.save_png(path)
	if error != OK:
		status.text = "Export failed (error %s): %s" % [error, path]
		return
	settings.set_value("export", "directory", path.get_base_dir())
	settings.save("user://settings.cfg")
	status.text = "Exported " + path

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode not in [KEY_ENTER, KEY_KP_ENTER] or event.get_modifiers_mask() != 0:
		return
	if editor.source == null or get_viewport().gui_get_focus_owner() is LineEdit:
		return
	if open_dialog.visible or save_dialog.visible or preset_dialog.visible:
		return
	get_viewport().set_input_as_handled()
	_export_as()

func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.ctrl_pressed or event.meta_pressed:
		match event.keycode:
			KEY_O: _open()
			KEY_V:
				if not web_io: # Browser paste events provide the image directly.
					_paste()
			KEY_S: _export_as()
	elif event.keycode == KEY_R:
		_reset()
