// SPDX-License-Identifier: GPL-2.0-or-later
// Copyright (C) 2026-present Peter Tuschy (foss@bofh42.de)

import Gio from 'gi://Gio';
import Meta from 'gi://Meta';
import St from 'gi://St';
import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';

// Change colours and widths here (CSS colours, width in px)
const FOCUS = {color: 'yellow', width: 2};
const OTHER = {color: 'darkred', width: 2};

// Corner radius of the windows [top, bottom] in px, by the library the app has loaded.
// First match wins, no match = square.
const CORNERS = [
    ['/libxul.so', [8, 8]],          // Firefox, Thunderbird
    ['/libadwaita-1.so', [15, 15]],  // GNOME apps
    ['/libgtk-', [8, 0]],            // other GTK3 + GTK4 apps
];
const CORNERS_X11_FRAME = [15, 0];   // title bar drawn by GNOME

const TYPES = [Meta.WindowType.NORMAL, Meta.WindowType.DIALOG,
    Meta.WindowType.MODAL_DIALOG, Meta.WindowType.UTILITY];

export default class FocusBorder extends Extension {
    enable() {
        this._borders = new Map();
        // Not appears-focused: that stays true for a parent whose dialog lost the focus
        global.display.connectObject('window-created', (_d, win) => this._add(win),
            'notify::focus-window', () => [...this._borders.keys()].forEach(w => this._update(w)), this);
        global.get_window_actors().forEach(a => this._add(a.meta_window));
    }

    disable() {
        global.display.disconnectObject(this);
        [...this._borders.keys()].forEach(win => this._remove(win));
        this._borders = null;
    }

    _add(win) {
        const actor = win.get_compositor_private();
        if (!actor || this._borders.has(win) || !TYPES.includes(win.window_type))
            return;
        // Child of the window actor: moves, stacks and minimizes together with the window
        const border = new St.Widget({reactive: false});
        actor.add_child(border);
        this._borders.set(win, {border, corners: [0, 0]});
        const update = () => this._update(win);
        win.connectObject('size-changed', update, 'position-changed', update,
            'notify::fullscreen', update,
            'unmanaging', () => this._remove(win), this);
        update();
        this._findCorners(win);
    }

    _remove(win) {
        win.disconnectObject(this);
        this._borders.get(win)?.border.destroy();
        this._borders.delete(win);
    }

    _findCorners(win) {
        const set = corners => {
            const entry = this._borders?.get(win);
            if (!entry)
                return;
            entry.corners = corners;
            this._update(win);
        };
        if (win.get_client_type() === Meta.WindowClientType.X11 && win.decorated) {
            set(CORNERS_X11_FRAME);
            return;
        }
        Gio.File.new_for_path(`/proc/${win.get_pid()}/maps`).load_contents_async(null, (file, res) => {
            try {
                const maps = new TextDecoder().decode(file.load_contents_finish(res)[1]);
                set(CORNERS.find(([lib]) => maps.includes(lib))?.[1] ?? [0, 0]);
            } catch {
                // Not readable or app already gone: stays square
            }
        });
    }

    _update(win) {
        const {border, corners} = this._borders.get(win);
        const {color, width} = win === global.display.focus_window ? FOCUS : OTHER;
        const w = width * St.ThemeContext.get_for_stage(global.stage).scale_factor;
        const frame = win.get_frame_rect();
        const buffer = win.get_buffer_rect();
        // Maximized or tiled: square and drawn inside, otherwise it would be off-screen
        const full = win.maximized_horizontally || win.maximized_vertically;
        const out = full ? 0 : w;
        const [top, bottom] = corners.map(r => full || !r ? 0 : r + width);
        border.visible = !win.fullscreen;
        border.style = `border: ${width}px solid ${color}; border-radius: ${top}px ${top}px ${bottom}px ${bottom}px;`;
        border.set_position(frame.x - buffer.x - out, frame.y - buffer.y - out);
        border.set_size(frame.width + 2 * out, frame.height + 2 * out);
    }
}
