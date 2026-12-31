# Latte live widget add/remove e2e

`run.sh` launches the real `waldrichdock` headlessly (nested `kwin_wayland`, seeded throwaway
HOME, current-source-staged QML), adds a widget (default: the system monitor) via the
`lu.waldrich.Dock` DBus interface, then removes it through the **real** remove action
(`triggerAppletAction … "remove"`) — the same `QAction` the edit-handle fires.

Removal is asserted by two conclusive witnesses: the DBus `appletIds` list no longer
containing the applet, and the dock's rendered pixels changing (captured via KWin ScreenShot2).
The `[Applets][<id>]` config group is checked and logged informational only — Latte flushes
applet changes lazily and not to the seeded legacy layout file in-session, so its absence is
not a reliable removal witness. On failure it prints which assertion failed and the dock log
tail — the first failing assertion points at the broken chain link.

Run `tests/e2e/run.sh`. Override the widget with `WIDGET=…`. Prereqs: a built
`waldrichdock` and `latte-imgdiff`, `kwin_wayland` + a Vulkan ICD (lavapipe works), and
`python3-dbus`.

# Several screens and scales

`screens.sh` runs the dock and the island together on two nested screens, for each case in `screens.py`
(scales, layouts, a rotated screen, unplugging, another primary screen, other resolutions), on Wayland and
through Xwayland. It checks where KWin put the two and the space they reserve, and takes a picture of
every screen: look at those for the rest. KWin's Wayland session ignores X11 struts, so on Xwayland the
strut itself is checked, not the maximized window.

`STAGE=<prefix both are installed to> tests/e2e/screens.sh [CASE...]`; about ten minutes for all.
