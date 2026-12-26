# Changelog

One entry per tag, newest first.

## 0.9.9 - 2026-12-26

First public release.

### Added
- GNOME Shell extension: 2 px border around every window, yellow with focus, dark red without. Drawn by the shell, so it
  works for every app (GTK 3, GTK 4, libadwaita, Firefox, X11, flatpaks).
- Border corners follow the window: chosen by the toolkit library the app has loaded.
- Maximized and tiled windows get the border inside the window, fullscreen windows get none.
- Title colours for GTK 3 and GTK 4 apps: dark red with focus, dark grey without.
- `make install` / `make uninstall`, also for single parts. An existing `gtk.css` is kept.
  Warns and asks before it changes existing files or deletes anything (`YES=1` = no questions).
- Read-only flatpak access to the GTK settings, so flatpak apps get the title colours too.
