# Capsule Cropper

A local Godot 4 desktop image cropper. Open `project.godot` in Godot 4.3 or later and press **F6** (or run the project with **F5**). Choose the Compatibility renderer if prompted.

Open an image, drop one onto the window, or copy image pixels and press Ctrl+V. On narrow windows, scroll down the page to reach the settings, preview, and export button. Choose a categorized preset or enter output dimensions. Hover over a preset for a description, and save or delete custom presets using the buttons below the dimensions. Press Enter to confirm a preset name. In Crop mode, drag the highlighted crop and scroll to zoom. Fit with transparency preserves the whole image with transparent padding. Fit with blur places the whole image over a centered, enlarged copy; adjust the Blur slider to change its softness. The preview reflects the exported result. Rotate and Flip modify the loaded image. Choose PNG, JPEG, or WebP as the export format. WebP can be lossless or lossy. Output dimensions stay selected when another image is opened, and the last export directory is remembered.

- **Ctrl+O** opens a file; **Ctrl+V** pastes image pixels.
- **Ctrl+S** (or **Ctrl+Shift+S**) chooses an export path.
- **R** resets the crop. JPEG does not preserve transparency; use PNG or WebP for transparent padding. JPEG and lossy WebP quality are adjustable. PNG and lossless WebP have no quality setting.
- Clipboard image support depends on Godot and the desktop display backend. Copying a file in a file manager is not the same as copying its image pixels; use Open or drag and drop in that case.
- Dropping multiple files opens the first. Batch queues, clipboard output, undo, and multi-preset exports are not implemented yet.

The preset dimensions are convenience defaults; check current platform requirements before publishing. Very large output sizes need substantial memory.
