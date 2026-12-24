# Capsule Cropper

[Web Demo on itch.io](https://wyattalexander-001.itch.io/capsule-cropper)

Capsule Cropper is a desktop and browser tool for preparing Steam artwork and other images at exact pixel dimensions. It runs locally and keeps your images on your computer.

![Capsule Cropper editor showing the source image, crop controls, and live output preview](readme_imgs/demo_of_program.png)

*The crop editor shows the source and the export preview side by side.*

## Why it exists

Steam artwork comes in several sizes and aspect ratios. A portrait library cover and a wide store header can use the same source image, but each needs a different crop to keep the important parts in frame. Capsule Cropper puts the dimensions, crop controls, and export preview in one place so you can prepare each asset without looking up dimensions or setting up a new canvas every time.

## Features

- **Built-in presets** for Steam library artwork and store capsules, plus profile pictures, Stream Deck icons, and wallpapers. Enter your own dimensions and save them as a custom preset.
- **Three ways to frame an image.** Crop to fill the output, fit the full image with transparent padding, or fill the padding with a blurred copy of the source.
- **Crop and preview.** Drag to reposition the crop, scroll to zoom, and use Rotate or Flip to adjust the source. The preview updates as you edit.
- **Flexible export.** Save as PNG, JPEG, or WebP. Adjust JPEG and lossy WebP quality, or choose lossless WebP.
- **Built-in Capsule Guide.** See where Steam uses each asset and which dimensions the app’s presets use.

## Capsule Guide

![Built-in Capsule Guide showing Steam artwork examples and their dimensions](readme_imgs/guide_img.png)

*Open the Capsule Guide tab to see where Steam displays each asset and choose a preset for that placement.*

## Run from source

Open `project.godot` in the Godot 4.7 editor and press **F5** to run the project. The project uses the Compatibility renderer.

## How to use

1. Click the empty drop area or **Open Image** to browse for an image. You can also drop an image onto the window or paste copied image pixels with **Ctrl+V**.
2. Choose a preset or enter the output width and height in pixels.
3. Choose **Crop to Fill**, **Fit with Transparency**, or **Fit with Blur**. In Crop mode, drag to frame the subject and scroll to zoom.
4. Check the preview, choose an export format, then click **Export** or press **Enter** to open the save dialog. Use PNG or WebP if the output needs transparency.

| Shortcut | Action |
| --- | --- |
| **Ctrl+O** | Open an image |
| **Ctrl+V** | Paste copied image pixels |
| **Enter** | Open the export dialog when an image is loaded |
| **Ctrl+S** or **Ctrl+Shift+S** | Export |
| **R** | Reset the crop |

Clipboard image support depends on your desktop. If you copied a file in a file manager, open it through the file picker or drag it into the app. If you drop several files, Capsule Cropper opens the first.

## Run the editor smoke tests

From the repository root, run the following after opening the project once in Godot to import its assets.

```sh
godot --headless --path . --script res://tests/editor_input.gd
```

The checks cover clicking the empty drop area, starting a crop drag after loading an image, and using Enter to export without interrupting dimension edits.

## Technology

Capsule Cropper uses **Godot 4** and **GDScript**. Godot’s UI controls handle the editor layout and file dialogs. Its image APIs handle cropping, resizing, and encoding. Custom presets and the last export directory are stored locally using Godot’s `ConfigFile`.

## Browser version

Use **Open Image** or drop an image onto the editor. **Export** or Enter requests a browser download using the selected format and dimensions. Images are processed locally. Browser shortcuts can override Ctrl+O and Ctrl+S. If Paste is denied, focus the editor and try Ctrl+V or use Open Image. Browser storage permissions and private browsing can affect saved presets.

### Build for itch.io

Use Godot 4.7.2 with matching web export templates. From the project root, use a clean build/web directory. On Linux with Godot installed via Flatpak, replace godot with flatpak run org.godotengine.Godot.

```sh
mkdir -p build/web
touch build/.gdignore
godot --headless --path "$PWD" --import
godot --headless --path "$PWD" --script res://tests/editor_input.gd
godot --headless --path "$PWD" --script res://tests/crop_regression.gd
godot --headless --path "$PWD" --script res://tests/web_image_io.gd
godot --headless --path "$PWD" --export-release Web build/web/index.html
(cd build/web && zip -FS -9 ../Capsule-Cropper-Web.zip index.*)
unzip -t build/Capsule-Cropper-Web.zip
python3 -m http.server 8000 --bind 127.0.0.1 --directory build/web
```

The invalid PNG test intentionally sends BMP data to the PNG decoder. Godot logs errors for this case. Check the PASS line and process exit code.

Open http://127.0.0.1:8000/ in a WebGL 2 browser. Stop the server with Ctrl+C. The single-threaded Web preset does not require cross-origin isolation.

On [itch.io](https://itch.io/game/new), select Tools and HTML, upload build/Capsule-Cropper-Web.zip and mark it playable in the browser. Keep index.html at the ZIP root. Start with a 1280 × 850 embed and enable fullscreen. Save as a draft. Verify file selection, drop, paste, crop, downloads in all three formats, preset persistence after reload, and fullscreen before publishing.
