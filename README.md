# Pocket WallFX

Pocket WallFX runs the wallpaper transitions from Diego Malagrida’s Pocket Dots on Niri with Noctalia v5.6.0. WallFX appears in the **Transitions** list in Noctalia’s wallpaper settings. You can enable it alongside other effects or select it by itself. [Pocket Dots upstream](https://github.com/diegoMalagrida/pocket-dots)

## How it works

- For images with a clear foreground, BiRefNet produces a subject mask locally. WallFX turns it into maps for tracing the outline, filling it inward, and revealing the background outward. The cache keys include the image’s resolved path, size, and modification time. Both positive and negative results are cached.
- For images without a clear subject, WallFX draws pixel colonies using arrival-time maps generated from random seeds and noise. BiRefNet can pick out scenery too. To force colonies for a wallpaper, put its basename on a line in `~/.config/wallfx/sin-perfil`.
- When Noctalia picks WallFX from its transition list, it keeps the old wallpaper visible while the helper prepares the maps. Quickshell draws the effect on that monitor, then signals Noctalia when the temporary layer covers the old wallpaper. Noctalia promotes its prepared image underneath and the layer disappears as the effect finishes.
- Noctalia owns the picker, wallpaper persistence, theme colors, and wallpaper rotation. Its usual wallpaper commands select from the same transition list. If the helper cannot run, Noctalia falls back to a fade. Solid colors and non-crop fill modes also use a fade.

## Install

The helper needs Bash, coreutils, util-linux, Python, and Quickshell with the Qt ShaderEffect module. Install these through your distribution, then install the helper files in your home directory.

```bash
./install.sh
~/.local/bin/wallfx instalar
```

The first cutout downloads the BiRefNet General Lite model (about 214 MiB). Inference on a CPU can take tens of seconds per uncached image. To prepare a folder ahead of time, run `~/.local/bin/wallfx warm /path/to/wallpapers`. Without the BiRefNet environment, the helper can render pixel colonies if NumPy and Pillow are available to system Python.

Apply the integration patch in a source checkout of Noctalia **v5.6.0**, then build and run that Noctalia binary using your distribution’s build dependencies. The patch adds the transition to Noctalia’s configuration schema and Settings and connects its wallpaper renderer to the helper. Replacing the shell binary on later versions requires checking and rebuilding the patch for that version. [Noctalia build instructions](https://github.com/noctalia-dev/noctalia/blob/v5.6.0/BUILDING.md)

```bash
git apply --check /path/to/pocket-wallfx/patches/noctalia-5.6.0.patch
git apply /path/to/pocket-wallfx/patches/noctalia-5.6.0.patch
```

In Niri, place the temporary wallpaper surface in the backdrop alongside Noctalia’s wallpaper so it appears behind windows and desktop widgets.

```kdl
layer-rule {
    match namespace="^quickshell:wallfx$"
    place-within-backdrop true
}
```

In Noctalia Settings, open **Wallpaper**, then **Transitions**, and select **WallFX**. The equivalent TOML setting is `transition = ["wallfx"]` in the `[wallpaper]` table. Keep other transition names in the array to mix them in.

## Fedora 45 and Niri setup

With Fedora’s Noctalia v5.6.0 RPM installed for its runtime libraries and assets, build only the patched executable and install it in your home directory.

```bash
meson setup build -Dtests=disabled -Dprefix=/usr
ninja -C build noctalia
install -m 755 build/noctalia ~/.local/bin/noctalia-wallfx
```

Point Niri’s Noctalia startup entry at the absolute path of that executable. Its `/usr` build prefix lets it read Fedora’s existing assets and use the packaged PAM helper. To go back to Fedora’s executable, remove `wallfx` from the transition list and point the startup entry at `/usr/bin/noctalia`.

On this setup, the wallpaper directory is `~/Pictures/wall`. **Alt+W** runs Noctalia’s random wallpaper command, **Super+Shift+W** opens its wallpaper picker, and the existing `paper-no-wall` helper chooses per-workspace wallpapers through Noctalia.

## License and provenance

Modified on 2026-12-08 from Pocket Dots commit [`f148029`](https://github.com/diegoMalagrida/pocket-dots/commit/f1480297f2f7b2f806675ee362fbecc5218d5a9a). The fork’s current tree contains the wallpaper code, shader source and compiled shader, Noctalia patch, and installation instructions. GitHub retains the parent history. The wallpaper code and this fork are distributed under [GPL-3.0](LICENSE). Noctalia source context in the integration patch retains [Noctalia’s MIT notice](LICENSES/Noctalia-MIT.txt). BiRefNet weights, wallpaper images, and dependencies are downloaded or installed separately under their own terms.
