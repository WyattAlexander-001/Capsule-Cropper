extends SceneTree

const IO = preload("res://scripts/web_image_io.gd")
var failures := 0

func _initialize() -> void:
	var source := Image.create(32, 17, false, Image.FORMAT_RGBA8)
	source.fill(Color(1, 0, 0, 0.5))
	for ext in ["png", "jpg", "jpeg", "webp"]:
		var data := IO.encode(source, ext, false, 0.9)
		var result := IO.decode("my.art." + ext.to_upper(), data)
		check(result != null and result.get_size() == source.get_size(), ext + " dimensions")
		if ext in ["png", "webp"]:
			check(result != null and result.get_pixel(0, 0) == source.get_pixel(0, 0), ext + " RGBA")
	var lossy := IO.decode("test.webp", IO.encode(source, "webp", true, 0.7))
	check(lossy != null and lossy.get_size() == source.get_size(), "lossy WebP")
	var bmp := "424d3a0000000000000036000000280000000100000001000000010018000000000004000000000000000000000000000000000000000000ff00".hex_decode()
	var pixel := IO.decode("test.bmp", bmp)
	check(pixel != null and pixel.get_pixel(0, 0) == Color.RED, "BMP input")
	check(IO.decode("empty.png", PackedByteArray()) == null, "empty image rejected")
	check(IO.decode("bad.txt", bmp) == null, "unsupported extension rejected")
	check(IO.decode("bad.png", bmp) == null, "invalid PNG rejected")
	quit(1 if failures else 0)

func check(ok: bool, label: String) -> void:
	print("PASS: " if ok else "FAIL: ", label)
	if not ok:
		failures += 1
