extends RefCounted

signal loaded(image: Image, filename: String)
signal failed(message: String)

# Keep the callback alive until the browser finishes reading the file.
var callback: JavaScriptObject
var bridge: JavaScriptObject

func start() -> void:
	callback = JavaScriptBridge.create_callback(_receive)
	JavaScriptBridge.eval("""
	window.cropperIO = (() => {
		const picker = document.createElement('input');
		picker.type = 'file';
		picker.accept = '.png,.jpg,.jpeg,.bmp,.webp';
		let send, request = 0;
		async function read(blob, name) {
			const id = ++request;
			try {
				const bytes = new Uint8Array(await blob.arrayBuffer());
				if (id === request) send(name, bytes);
			} catch {
				if (id === request) send('Could not read this image.');
			}
		}
		function paste(event) {
			const file = event.clipboardData?.files[0];
			if (file && file.type.startsWith('image/')) {
				event.preventDefault();
				read(file, 'clipboard.' + file.type.split('/')[1]);
			}
		}
		picker.onchange = () => {
			const file = picker.files[0];
			if (file) read(file, file.name);
			picker.value = '';
		};
		return {
			start(fn) { send = fn; window.addEventListener('paste', paste, true); },
			stop() { ++request; window.removeEventListener('paste', paste, true); send = null; },
			open() { picker.click(); },
			async paste() {
				try {
					for (const item of await navigator.clipboard.read()) {
						const type = item.types.find(t => t.startsWith('image/'));
						if (type && send) return read(await item.getType(type), 'clipboard.' + type.split('/')[1]);
					}
				} catch {}
				if (send) send('Try Ctrl+V or Open Image instead.');
			}
		};
	})();
	""", true)
	bridge = JavaScriptBridge.get_interface("cropperIO")
	if bridge != null:
		bridge.start(callback)

func stop() -> void:
	if bridge != null:
		bridge.stop()
	callback = null

func request(paste: bool) -> void:
	if bridge == null:
		failed.emit("Browser access unavailable. Try dropping an image.")
	elif paste:
		bridge.paste()
	else:
		bridge.open()

func _receive(args: Array) -> void:
	if args.size() == 1:
		failed.emit(args[0])
		return
	var image := decode(args[0], JavaScriptBridge.js_buffer_to_packed_byte_array(args[1]))
	if image == null:
		failed.emit("Cannot read image. Choose a valid PNG, JPEG, BMP or WebP.")
	else:
		loaded.emit(image, args[0])

static func decode(filename: String, bytes: PackedByteArray) -> Image:
	if bytes.is_empty():
		return null
	var image := Image.new()
	var error: Error
	match filename.get_extension().to_lower():
		"png": error = image.load_png_from_buffer(bytes)
		"jpg", "jpeg": error = image.load_jpg_from_buffer(bytes)
		"webp": error = image.load_webp_from_buffer(bytes)
		"bmp": error = image.load_bmp_from_buffer(bytes)
		_: return null
	return image if error == OK and not image.is_empty() else null

static func encode(image: Image, extension: String, lossy: bool, quality: float) -> PackedByteArray:
	match extension:
		"png": return image.save_png_to_buffer()
		"jpg", "jpeg": return image.save_jpg_to_buffer(quality)
		"webp": return image.save_webp_to_buffer(lossy, quality)
	return PackedByteArray()

func download(image: Image, filename: String, lossy: bool, quality: float) -> bool:
	var extension := filename.get_extension()
	var bytes := encode(image, extension, lossy, quality)
	if bytes.is_empty():
		return false
	var mime := "image/jpeg" if extension in ["jpg", "jpeg"] else "image/" + extension
	JavaScriptBridge.download_buffer(bytes, filename, mime)
	return true
