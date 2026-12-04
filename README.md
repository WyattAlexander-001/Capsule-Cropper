# Capsule Cropper

Capsule Cropper is a desktop tool for preparing Steam artwork and other images at exact pixel dimensions. It runs locally and keeps your images on your computer.

## Why it exists

Steam artwork comes in several sizes and aspect ratios. A portrait library cover and a wide store header can use the same source image, but each needs a different crop to keep the important parts in frame. Capsule Cropper puts the dimensions, crop controls, and export preview in one place so you can prepare each asset without looking up dimensions or setting up a new canvas every time.

## Features

- **Built-in presets** for Steam library artwork and store capsules, plus profile pictures, Stream Deck icons, and wallpapers. Enter your own dimensions and save them as a custom preset.
- **Three ways to frame an image.** Crop to fill the output, fit the full image with transparent padding, or fill the padding with a blurred copy of the source.
- **Crop and preview.** Drag to reposition the crop, scroll to zoom, and use Rotate or Flip to adjust the source. The preview updates as you edit.
- **Flexible export.** Save as PNG, JPEG, or WebP. Adjust JPEG and lossy WebP quality, or choose lossless WebP.
- **Built-in Capsule Guide.** See where Steam uses each asset and which dimensions the app’s presets use.

## Run from source

Open `project.godot` in the Godot 4.7 editor and press **F5** to run the project. The project uses the Compatibility renderer.

## How to use

1. Click the empty drop area or **Open image** to browse for an image. You can also drop an image onto the window or paste copied image pixels with **Ctrl+V**.
2. Choose a preset or enter the output width and height in pixels.
3. Choose **Crop to fill**, **Fit with transparency**, or **Fit with blur**. In Crop mode, drag to frame the subject and scroll to zoom.
4. Check the preview, choose an export format, and click **Export image…**. Use PNG or WebP if the output needs transparency.

| Shortcut | Action |
| --- | --- |
| **Ctrl+O** | Open an image |
| **Ctrl+V** | Paste copied image pixels |
| **Ctrl+S** or **Ctrl+Shift+S** | Export |
| **R** | Reset the crop |

Clipboard image support depends on your desktop. If you copied a file in a file manager, open it through the file picker or drag it into the app. If you drop several files, Capsule Cropper opens the first.

## Technology

Capsule Cropper uses **Godot 4** and **GDScript**. Godot’s UI controls handle the editor layout and file dialogs. Its image APIs handle cropping, resizing, and encoding. Custom presets and the last export directory are stored locally using Godot’s `ConfigFile`.
