// Coverage for the settings dialog's DragCorner resize handle: an arc whose MouseArea rescales the dialog while dragging and resets the
// scale on double click. Everything it touches is an unqualified context name
// (plasmoid, dialog, viewConfig, universalSettings, latteView), declared here
// as document ids shaped like the real objects. MouseArea responds to
// synthetic mouse events offscreen, so press/release and the double-click
// sequence drive the real handlers.
import QtQuick
import QtTest
import Stage 1.0

TestCase {
    id: root
    name: "DragCorner"
    when: windowShown
    // TestCase defaults to visible:false and the window only delivers mouse
    // events to visible items.
    visible: true
    width: 300
    height: 300

    readonly property url targetUrl: Stage.share("plasma/shells/lu.waldrich.dock.shell/contents/controls/DragCorner.qml")

    // location 0 == Floating: none of the edge states matches, so the corner
    // keeps its default anchors and the LeftEdge special-casing stays off.
    QtObject {
        id: plasmoid
        property int location: 0
        property int formFactor: 0
    }

    QtObject {
        id: viewConfig
        property int x: 0
        property int y: 0
        property int syncCalls: 0
        function syncGeometry() { syncCalls++; }
        property point pointer: Qt.point(500, 500)
        function pointerPosition() { return pointer; }
    }

    Item {
        id: dialog
        property bool advancedLevel: true
        property bool resizing: false
        width: 400
        height: 300
        property int appliedWidth: 600
        property int appliedHeight: 500
        property int proposedWidth: 1000
        property int proposedHeight: 1000
        property int minWidth: 420
        property int minHeight: 400
        property int maxWidth: 800
        property int maxHeight: 700
        property real userScaleWidth: 1.4
        property real userScaleHeight: 1.2
    }

    QtObject {
        id: universalSettings
        property var scaleCalls: []
        function setScreenScales(screenName, scaleW, scaleH) {
            var calls = scaleCalls;
            calls.push({ screen: screenName, scaleW: scaleW, scaleH: scaleH });
            scaleCalls = calls;
        }
    }

    QtObject {
        id: latteView
        property QtObject positioner: QtObject {
            property string currentScreenName: "MOCK-SCREEN"
        }
    }

    // The corner anchors its center to the parent's top-right corner, so the
    // host sits deep enough in the window that the whole 22x22 rect (even
    // rotated 45 degrees) stays inside and synthetic events can reach it.
    Item {
        id: host
        x: 100
        y: 100
        width: 120
        height: 120
    }

    function init() {
        dialog.userScaleWidth = 1.4;
        dialog.userScaleHeight = 1.2;
        universalSettings.scaleCalls = [];
        viewConfig.syncCalls = 0;
        dialog.advancedLevel = true;
        plasmoid.location = 0;
        plasmoid.formFactor = 0;
    }

    function makeCorner() {
        const c = Qt.createComponent(targetUrl);
        verify(c.status === Component.Ready, "compile failed: " + c.errorString());
        const obj = createTemporaryObject(c, host, {});
        verify(obj, "instantiate failed");
        return obj;
    }

    // The MouseArea holding the drag state is an internal child (no alias);
    // find it by its `initialized` drag flag.
    function mouseAreaOf(corner) {
        for (var i = 0; i < corner.children.length; ++i) {
            if (corner.children[i].hasOwnProperty("initialized")) {
                return corner.children[i];
            }
        }
        return null;
    }

    // onPressed primes the drag state (initialized = true), onReleased clears
    // it — the release handler's whole job.
    function test_release_clearsDragState() {
        const corner = makeCorner();
        const area = mouseAreaOf(corner);
        verify(area, "drag-state MouseArea not found");
        compare(area.initialized, false);

        mousePress(corner, corner.width / 2, corner.height / 2);
        compare(area.initialized, true, "press must prime the drag state");

        mouseRelease(corner, corner.width / 2, corner.height / 2);
        compare(area.initialized, false, "release must clear the drag state");
    }

    // The corner sits away from the sides that stay in place and the size follows the pointer: twice as
    // much where the window is centred, and never past its limits. Everywhere but on Wayland, where the
    // positions come from the window itself.
    function test_drag_followsPointer() {
        const cases = [
            { tag: "bottom", location: 4, formFactor: 2, advanced: false, x: -50, y: -30, width: 0.7, height: 0.53 },
            { tag: "bottom, advanced", location: 4, formFactor: 2, advanced: true, x: -50, y: -30, width: 0.65, height: 1.2 },
            { tag: "top", location: 3, formFactor: 2, advanced: false, x: 50, y: 30, width: 0.5, height: 0.53 },
            { tag: "left", location: 5, formFactor: 3, advanced: false, x: 50, y: -30, width: 0.65, height: 0.56 },
            { tag: "right", location: 6, formFactor: 3, advanced: false, x: -50, y: -30, width: 0.65, height: 0.56 },
            { tag: "too large", location: 4, formFactor: 2, advanced: false, x: -500, y: -500, width: 0.8, height: 0.7 },
            { tag: "too small", location: 4, formFactor: 2, advanced: false, x: 500, y: 500, width: 0.42, height: 0.4 }
        ];

        for (const data of cases) {
            init();
            drag(data);
            compare(universalSettings.scaleCalls.length, 1, data.tag);
        }
    }

    function drag(data) {
        plasmoid.location = data.location;
        plasmoid.formFactor = data.formFactor;
        dialog.advancedLevel = data.advanced;
        const corner = makeCorner();
        compare(corner.x, data.location === 5 ? host.width - corner.width : 0, data.tag);
        compare(corner.y, data.location === 3 ? host.height - corner.height : 0, data.tag);

        viewConfig.pointer = Qt.point(500, 500);
        mousePress(corner, 15, 15);
        viewConfig.pointer = Qt.point(500 + data.x, 500 + data.y);
        mouseMove(corner, 14, 14);
        compare(dialog.userScaleWidth, data.width, data.tag);
        compare(dialog.userScaleHeight, data.height, data.tag);
        compare(universalSettings.scaleCalls.length, 0, "saved when it is let go");

        mouseRelease(corner, 14, 14);
        compare(universalSettings.scaleCalls[0].scaleW, data.width, data.tag);
        compare(universalSettings.scaleCalls[0].scaleH, data.height, data.tag);
    }

    // Double click resets both user scales to 1, persists them for the current
    // screen and re-syncs the dialog geometry.
    function test_doubleClick_resetsScales() {
        const corner = makeCorner();

        mouseDoubleClickSequence(corner, corner.width / 2, corner.height / 2, Qt.LeftButton);

        compare(dialog.userScaleWidth, 1, "double click must reset the width scale");
        compare(dialog.userScaleHeight, 1, "double click must reset the height scale");

        verify(universalSettings.scaleCalls.length >= 1, "scales must be persisted");
        const last = universalSettings.scaleCalls[universalSettings.scaleCalls.length - 1];
        compare(last.screen, "MOCK-SCREEN");
        compare(last.scaleW, 1);
        compare(last.scaleH, 1);

        verify(viewConfig.syncCalls >= 1, "geometry must be re-synced");
    }
}
