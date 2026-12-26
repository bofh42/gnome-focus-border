# gnome-focus-border

Always see which window has the focus: a coloured border around every window on GNOME.

![Text Editor with focus, three windows without](docs/screenshot.png)

- **Border:** 2 px yellow with focus, 2 px dark red without
- **Title bar:** dark red with focus, dark grey without (GTK apps)

## Why an extension

A border in `gtk.css` only works for apps that read this file and draw their own border. Here GNOME Shell draws it, so
every window gets one, no matter which toolkit it uses. Only the title colour still needs CSS, because apps draw their
own title bar.

## Requirements

- GNOME Shell 49 or 50
- `git` and `make`, on Fedora and RHEL: `sudo dnf install git make`

## Install

Run this as your desktop user, not as root:

```
git clone https://github.com/bofh42/gnome-focus-border.git
cd gnome-focus-border
make install
```

Then **log out and in again**. GNOME only finds new extensions at login; the border is switched on already.

| Command | What it does |
|---|---|
| `make install` | everything below |
| `make install-extension` | only the border |
| `make install-css` | only the title colours |
| `make install-flatpak` | let flatpak apps read the title colours |

To update, run `git pull` and `make install`, then log out and in again.

`make install` warns and asks before it changes an existing file: installed files that differ from the new version, for
example because you edited them, and your own `gtk.css`, which gets one line added.

## Uninstall

```
make uninstall
```

It lists what will be removed and asks first. The border is gone at once. Restart open apps to get their normal title colours back. Single parts work too, e.g.
`make uninstall-css`.

For scripts: `make install YES=1` and `make uninstall YES=1` do not ask.

## What it changes

Only files and settings of your user:

- `~/.local/share/gnome-shell/extensions/gnome-focus-border@bofh42.github.com/`
- `~/.config/gtk-3.0/` and `~/.config/gtk-4.0/`: the file `gnome-focus-border.css`, and one `@import` line at the top of
  `gtk.css`. Your own rules in `gtk.css` stay and win over the ones from here.
- `flatpak override --user`: read-only access to these two directories for all your flatpak apps
- the list of enabled extensions

## Change colours and sizes

- Border: `FOCUS`, `OTHER` and `CORNERS` at the top of `extension/extension.js`
- Title bar: the two colours at the top of `gtk/gnome-focus-border.css`, made for the dark Adwaita theme

Run `make install` again afterwards. For the border log out and in, for the title restart the app.

### Corners

The shell cannot ask an app how round its window is. The extension looks at the libraries the app has loaded
(`/proc/<pid>/maps`) and picks the corners from the `CORNERS` list. Apps it does not know get square corners. If the
corners of an app are wrong, add a line for it.

## Known limits

- The title colour only works for GTK apps with a normal title bar. Firefox with tabs in the title bar keeps its own
  colour. The border works there too.
- Some GTK 4 windows start with a red title even without focus, until they had the focus once. The border is right.
- If the display scale changes while an X11 dialog is open, its border is off by a few pixels until it is moved.
- Not tested: more than one monitor, 200 % scale, light theme, Chrome and Electron apps.

Tested with Wayland on Fedora 44 (GNOME 50), RHEL 10.3 and AlmaLinux 10.3 (both GNOME 49).

## License

GPL-2.0-or-later, see `LICENSE`.
Copyright (C) 2026-present Peter Tuschy (foss@bofh42.de)
