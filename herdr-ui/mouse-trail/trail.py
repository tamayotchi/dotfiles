"""A click-through mouse trail for the focused Herdr desktop window on Hyprland."""
import json
import math
import os
import socket
import time
from collections import deque
from pathlib import Path

import cairo
import gi

gi.require_version("Gdk", "3.0")
gi.require_version("Gtk", "3.0")
gi.require_foreign("cairo")
gi.require_version("GtkLayerShell", "0.1")
from gi.repository import Gdk, GLib, Gtk, GtkLayerShell as Layer

FADE = 0.18  # seconds
FRAME_MS = 25


def query(ipc, name):
    with socket.socket(socket.AF_UNIX) as sock:
        sock.settimeout(0.2)
        sock.connect(str(ipc / ".socket.sock"))
        sock.sendall(f"j/{name}".encode())
        with sock.makefile("rb") as stream:
            return json.load(stream)


class Trail:
    def __init__(self, ipc):
        self.ipc = ipc
        self.window = Gtk.Window()
        self.window.set_app_paintable(True)
        self.window.set_visual(self.window.get_screen().get_rgba_visual())
        Layer.init_for_window(self.window)
        Layer.set_namespace(self.window, "herdr-mouse-trail")
        Layer.set_layer(self.window, Layer.Layer.OVERLAY)
        Layer.set_keyboard_mode(self.window, Layer.KeyboardMode.NONE)
        Layer.set_exclusive_zone(self.window, -1)
        for edge in (Layer.Edge.TOP, Layer.Edge.BOTTOM, Layer.Edge.LEFT, Layer.Edge.RIGHT):
            Layer.set_anchor(self.window, edge, True)
        self.window.connect("realize", lambda w: w.input_shape_combine_region(cairo.Region()))
        self.window.connect("draw", self.draw)
        self.display = Gdk.Display.get_default()
        self.points = deque(maxlen=16)
        self.last = self.target = self.monitor = None
        self.timer = self.refresh_idle = 0
        self.next_check = 0
        self.pending = b""
        self.events = socket.socket(socket.AF_UNIX)
        self.events.connect(str(ipc / ".socket2.sock"))
        self.events.setblocking(False)
        GLib.io_add_watch(self.events.fileno(), GLib.PRIORITY_DEFAULT,
                          GLib.IO_IN | GLib.IO_HUP | GLib.IO_ERR, self.event)
        self.refresh()

    def event(self, _fd, condition):
        if condition & (GLib.IO_HUP | GLib.IO_ERR) or not (chunk := self.events.recv(65536)):
            Gtk.main_quit()
            return False
        lines = (self.pending + chunk).split(b"\n")
        self.pending = lines.pop()
        if any(line.startswith((b"activewindowv2>>", b"focusedmon>>", b"workspacev2>>",
                                b"openlayer>>", b"closelayer>>")) for line in lines
               if not line.endswith(b">>herdr-mouse-trail")) and not self.refresh_idle:
            self.refresh_idle = GLib.idle_add(self.refresh)
        return True

    def clear(self):
        self.points.clear()
        self.last = None
        self.window.hide()

    def refresh(self):
        self.refresh_idle = 0
        try:
            w = query(self.ipc, "activewindow")
            target = (w["address"], *w["at"], *w["size"]) if w.get("class") == "herdr-app" else None
        except (OSError, ValueError, KeyError):
            target = None
        if target != self.target:
            self.clear()
            self.target = target
        if target and not self.timer:
            self.timer = GLib.timeout_add(FRAME_MS, self.tick)
        return False

    def tick(self):
        now = time.monotonic()
        if now >= self.next_check and self.target:
            self.refresh()  # account for resizing and moving without a focus change
            self.next_check = now + 0.25
        if not self.target:
            self.timer = 0
            return False
        try:
            p = query(self.ipc, "cursorpos")
            x, y = p["x"], p["y"]
        except (OSError, ValueError, KeyError):
            self.clear()
            return True
        _, left, top, width, height = self.target
        if not (left <= x < left + width and top <= y < top + height):
            self.clear()
            return True
        monitor = self.display.get_monitor_at_point(x, y)
        if monitor != self.monitor:
            self.clear()
            self.monitor = monitor
            Layer.set_monitor(self.window, monitor)
        g = monitor.get_geometry()
        point = (x - g.x, y - g.y)
        while self.points and self.points[0][0] < now - FADE:
            self.points.popleft()
        if self.last is not None and point != self.last:
            if not self.points:
                self.points.append((now - FRAME_MS / 1000, *self.last))
            self.points.append((now, *point))
        self.last = point
        if len(self.points) >= 2:
            self.window.show()
            self.window.queue_draw()
        elif self.window.get_visible():
            self.window.hide()
        return True

    def draw(self, _widget, cr):
        cr.set_operator(cairo.OPERATOR_CLEAR)
        cr.paint()
        cr.set_operator(cairo.OPERATOR_OVER)
        if not self.target or not self.monitor:
            return True
        _, x, y, w, h = self.target
        g = self.monitor.get_geometry()
        cr.rectangle(x - g.x, y - g.y, w, h)
        cr.clip()
        cr.set_line_cap(cairo.LINE_CAP_ROUND)
        now = time.monotonic()
        points = list(self.points)
        for (_, ax, ay), (when, bx, by) in zip(points, points[1:]):
            strength = max(0, 1 - (now - when) / FADE)
            if math.hypot(bx - ax, by - ay) > 180:  # no stripe across pointer warps
                continue
            cr.set_source_rgba(0.42, 0.82, 1, 0.85 * strength)
            cr.set_line_width(1.5 + 2.5 * strength)
            cr.move_to(ax, ay)
            cr.line_to(bx, by)
            cr.stroke()
        return True


if __name__ == "__main__":
    if not Layer.is_supported():
        raise SystemExit("Herdr mouse trail requires Wayland layer-shell")
    trail = Trail(Path(os.environ["XDG_RUNTIME_DIR"]) / "hypr" / os.environ["HYPRLAND_INSTANCE_SIGNATURE"])
    Gtk.main()
