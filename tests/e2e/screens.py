#!/usr/bin/env python3
# One case of screens.sh, run inside its nested KWin: starts the dock and the island, sets up the
# screens, checks where KWin put everything, and takes a picture of each screen after every step.
import json, os, subprocess, sys, time

A, B = "Virtual-0", "Virtual-1"


def first(name):
    return f"output.{name}.priority.1 output.{B if name == A else A}.priority.2"


# name: what is set before the programs start, then the steps while they run.
CASES = {
    "one-100": [f"output.{B}.disable"],
    "one-125": [f"output.{B}.disable output.{A}.scale.1.25"],
    "one-150": [f"output.{B}.disable output.{A}.scale.1.5"],
    "one-200": [f"output.{B}.disable output.{A}.scale.2"],
    "beside-same": [f"output.{A}.scale.1.5 output.{B}.scale.1.5 output.{B}.position.1280,0"],
    "beside-mixed": [f"output.{B}.scale.1.5 {first(B)}"],
    "above-mixed": [f"output.{A}.scale.1.25 output.{B}.position.0,864 {first(B)}"],
    "above-first": [f"output.{A}.scale.1.25 output.{B}.position.0,864"],
    "small-large": [f"output.{A}.scale.2 output.{B}.position.960,0"],
    "rotated": [f"output.{A}.rotation.left output.{B}.position.1080,400"],
    "unplug": ["", f"{first(B)}", f"output.{B}.disable", f"output.{B}.enable output.{B}.position.1920,0 {first(B)}",
               f"{first(A)}", f"output.{A}.disable", f"output.{A}.enable output.{A}.position.0,0 {first(A)}"],
    "resolution": [f"output.{A}.addCustomMode.1280.720.60000.full output.{B}.position.1920,0",
                   f"output.{A}.mode.1280x720@60", f"output.{A}.mode.1920x1080@60"],
    # Not on X11: Qt keeps the scale it started with, and KWin stretches its windows.
    "scale": ["", *[f"output.{A}.scale.{s}" for s in ("1.25", "1.5", "2", "1")]],
}

if sys.argv[1] == "--list":
    print("\n".join(CASES))
    sys.exit()
if not os.environ.get("LATTE_NESTED_SESSION"):
    sys.exit("only inside the nested session of screens.sh")

import dbus, dbus.service
from dbus.mainloop.glib import DBusGMainLoop
from gi.repository import GLib

OUT, STAGE, X11 = os.environ["OUT"], os.environ["STAGE"], os.environ["QT_QPA_PLATFORM"] == "xcb"
WAYLAND = {**os.environ, "QT_QPA_PLATFORM": "wayland"}
bus = dbus.SessionBus(mainloop=DBusGMainLoop())
loop = GLib.MainLoop()


class Answer(dbus.service.Object):
    text = None

    @dbus.service.method("test.Screens", in_signature="s")
    def answer(self, text):
        self.text = str(text)
        loop.quit()


name = dbus.service.BusName("test.Screens", bus)
answer = Answer(bus, "/")


def kwin(body):
    """Runs the body of a function as a KWin script and gives back what it returned."""
    path = os.path.join(os.environ["HOME"], "probe.js")
    with open(path, "w") as f:
        f.write(f"callDBus('test.Screens', '/', 'test.Screens', 'answer', JSON.stringify((function () {{ {body} }})() || null));")
    scripting = dbus.Interface(bus.get_object("org.kde.KWin", "/Scripting"), "org.kde.kwin.Scripting")
    answer.text = None
    scripting.loadScript(path, "probe", signature="ss")
    scripting.start()
    limit = GLib.timeout_add(5000, lambda: (loop.quit(), True)[1])
    loop.run()
    GLib.source_remove(limit)
    scripting.unloadScript("probe")
    return json.loads(answer.text)


def look():
    return kwin("""const r = g => [g.x, g.y, g.width, g.height];
        return { main: workspace.screenOrder[0].name,
            screens: workspace.screens.map(o => ({ name: o.name, at: r(o.geometry), scale: o.devicePixelRatio,
                free: r(workspace.clientArea(KWin.MaximizeArea, o, workspace.currentDesktop)) })),
            windows: workspace.stackingOrder.map(w => ({ app: String(w.resourceClass), title: w.caption, at: r(w.frameGeometry),
                screen: w.output ? w.output.name : "", dock: w.dock })) };""")


def set_screens(what):
    if what:
        subprocess.run(["kscreen-doctor", *what.split()], env=WAYLAND, stdout=subprocess.DEVNULL)


def strut(app):
    """_NET_WM_STRUT_PARTIAL of a program's window. KWin's Wayland session doesn't use it, an X11 one does."""
    def ask(*what):
        return subprocess.run(["xprop", *what], capture_output=True, text=True).stdout
    for window in ask("-root", "_NET_CLIENT_LIST").split("#")[-1].replace(",", " ").split():
        found = ask("-id", window, "WM_CLASS", "_NET_WM_STRUT_PARTIAL")
        if app in found and "STRUT_PARTIAL(CARDINAL) =" in found:
            return [int(n) for n in found.split("=")[-1].split(",")]
    return [0] * 12


failures = []


def check(step, what, seen, wanted, slack=1.0):
    if len(seen) != len(wanted) or any(abs(a - b) > slack for a, b in zip(seen, wanted)):
        failures.append(what)
        print(f"FAIL  {step}: {what}: {seen}, not {wanted}")


def verify(step):
    state = look()
    print(step, json.dumps(state))
    main = next(s for s in state["screens"] if s["name"] == state["main"])
    x, y, width, height = main["at"]
    island = max((w for w in state["windows"] if w["app"] == "waldrich-island"), key=lambda w: w["at"][3], default=None)
    dock = max((w for w in state["windows"] if w["app"] == "waldrichdock"), key=lambda w: w["at"][3], default=None)
    if not island or not dock:
        failures.append("missing")
        print(f"FAIL  {step}: no {'dock' if island else 'island'}")
        return
    check(step, "island: left, top, width", island["at"][:3], [x, y, width])
    check(step, "dock: left, bottom, width", [dock["at"][0], dock["at"][1] + dock["at"][3], dock["at"][2]], [x, y + height, width])
    if X11:
        # In device pixels: every screen has the largest scale, and starts at that times its place.
        ratio = max(s["scale"] for s in state["screens"])
        device = {s["name"]: [s["at"][0] * ratio, s["at"][1] * ratio, s["at"][2] * ratio, s["at"][3] * ratio] for s in state["screens"]}
        left, top, wide, high = device[main["name"]]
        bottom = max(d[1] + d[3] for d in device.values())
        reserved = strut("waldrichdock")
        check(step, "dock's strut: bottom, start, end", [reserved[3], *reserved[10:]], [bottom - top - high + dock["at"][3] * ratio, left, left + wide - 1], 2)
    else:
        free = main["free"]
        if free[1] <= y or free[1] + free[3] >= y + height:
            failures.append("nothing reserved")
            print(f"FAIL  {step}: free on the main screen: {free}")
    for screen in state["screens"]:
        kwin(f"""const w = workspace.stackingOrder.find(w => w.caption === "probe"), to = workspace.screens.find(o => o.name === "{screen['name']}");
            w.setMaximize(false, false); workspace.sendClientToScreen(w, to); w.setMaximize(true, true);""")
        time.sleep(1.5)
        probe = next(w for w in look()["windows"] if w["title"] == "probe")
        check(step, f"maximized on {screen['name']}", probe["at"], screen["free"])
        if screen is not main:
            check(step, f"nothing reserved on {screen['name']}", screen["free"], screen["at"])
        subprocess.run([sys.executable, os.path.join(os.path.dirname(__file__), "shot.py"), f"{OUT}/{step}-{screen['name']}.png", "output", screen["name"]])


def ticks(process):
    with open(f"/proc/{process.pid}/stat") as f:
        return sum(map(int, f.read().rsplit(")", 1)[1].split()[11:13]))


before, *steps = CASES[sys.argv[1]]
if X11 and sys.argv[1] == "scale":
    print("note  scale is not for X11")
    sys.exit()
set_screens(before)
time.sleep(1)
qml = os.path.join(os.environ["HOME"], "probe.qml")
with open(qml, "w") as f:
    f.write('import QtQuick\nWindow { visible: true; width: 500; height: 300; title: "probe"; color: "#ff00ff"; flags: Qt.Window | Qt.FramelessWindowHint }')
programs = {}
for program, command, env in (("island", [f"{STAGE}/bin/waldrich-island"], os.environ),
                              ("dock", [f"{STAGE}/bin/waldrichdock", "--layout", "Default"], os.environ), ("probe", ["qml6", qml], WAYLAND)):
    with open(f"{OUT}/{program}.log", "w") as log:
        programs[program] = subprocess.Popen(command, stdout=log, stderr=log, env=env)
time.sleep(16)
verify("0-start")
for number, step in enumerate(steps, 1):
    set_screens(step)
    # The dock waits 2 s for the screens to settle.
    time.sleep(5)
    verify(f"{number}-live")
idle = {program: ticks(programs[program]) for program in ("island", "dock")}
time.sleep(4)
for program, used in idle.items():
    percent = (ticks(programs[program]) - used) / 4 * 100 / os.sysconf("SC_CLK_TCK")
    print(f"{program} uses {percent:.0f}% when idle")
    if percent > 25:
        failures.append("busy")
        print(f"FAIL  {program} uses {percent:.0f}% when idle")
for program, process in programs.items():
    if process.poll() is not None:
        failures.append("gone")
        print(f"FAIL  {program} ended with {process.returncode}")
    process.terminate()
for process in programs.values():
    try:
        process.wait(5)
    except subprocess.TimeoutExpired:
        process.kill()
sys.exit(1 if failures else 0)
