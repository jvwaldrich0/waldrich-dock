/*
    SPDX-FileCopyrightText: 2021 Michail Vourlakos <mvourlakos@gmail.com>
    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick 2.7
import org.kde.plasma.core 2.0 as PlasmaCore
import lu.waldrich.dock.core 0.2 as LatteCore
import lu.waldrich.dock.components 1.0 as LatteComponents

//! The corner of the window that resizes it, an arc that follows the rounded edge of the panel. It is away
//! from the sides that stay in place.
Item {
    id: _corner
    width: 30
    height: 30
    anchors.top: atBottom ? undefined : parent.top
    anchors.bottom: atBottom ? parent.bottom : undefined
    anchors.left: atRight ? undefined : parent.left
    anchors.right: atRight ? parent.right : undefined
    clip: true
    LayoutMirroring.enabled: false

    readonly property bool isHorizontal: plasmoid.formFactor === PlasmaCore.Types.Horizontal
    readonly property bool atRight: plasmoid.location === PlasmaCore.Types.LeftEdge
                                    || (isHorizontal && dialog.advancedLevel && Qt.application.layoutDirection === Qt.RightToLeft)
    readonly property bool atBottom: plasmoid.location === PlasmaCore.Types.TopEdge
    readonly property alias isActive: resizeWindowMouseArea.isActive

    Rectangle {
        x: _corner.atRight ? _corner.width - width : 0
        y: _corner.atBottom ? _corner.height - height : 0
        width: 80
        height: 80
        radius: LatteComponents.Look.windowRadius
        color: "transparent"
        border.width: 3
        border.color: resizeWindowMouseArea.isActive ? LatteComponents.Look.accent : LatteComponents.Look.text
        opacity: resizeWindowMouseArea.isActive ? 1 : 0.18

        Behavior on opacity { NumberAnimation { duration: LatteComponents.Look.duration } }
    }

    MouseArea {
        id: resizeWindowMouseArea
        anchors.fill: parent
        hoverEnabled: true

        cursorShape: _corner.atRight !== _corner.atBottom ? Qt.SizeBDiagCursor : Qt.SizeFDiagCursor

        readonly property bool isActive: containsMouse || pressed

        property bool initialized: false
        property point startPos
        property size startSize
        //! on Wayland, where the pointer was last, and how far the corner of the window went when it grew
        property point lastPos
        property point shift: Qt.point(0, 0)

        //! The pointer is told from the old corner until the grown window is on the screen
        Timer {
            id: shiftTimer
            interval: 100
            onTriggered: resizeWindowMouseArea.shift = Qt.point(0, 0)
        }

        function clamped(size, min, max) {
            return Math.min(max, Math.max(min, size));
        }

        function moved(from, to) {
            return Math.abs(to.x - from.x) + Math.abs(to.y - from.y);
        }

        function pointerPos(mouse) {
            if (!LatteCore.WindowSystem.isPlatformWayland) {
                return viewConfig.pointerPosition();
            }

            var pos = mapToItem(dialog, mouse.x, mouse.y);

            if (!dialog.resizing) {
                return pos;
            }

            var oldPos = Qt.point(pos.x + shift.x, pos.y + shift.y);

            if (moved(lastPos, oldPos) < moved(lastPos, pos)) {
                pos = oldPos;
            } else {
                shift = Qt.point(0, 0);
            }

            lastPos = pos;
            return pos;
        }

        function grow() {
            viewConfig.setThemeShadow(false);
            dialog.resizing = true;
            viewConfig.syncGeometry();
            shift = Qt.point(windowFrame.x, windowFrame.y);
            startPos = Qt.point(startPos.x + shift.x, startPos.y + shift.y);
            shiftTimer.restart();
        }

        function finish() {
            if (initialized) {
                initialized = false;

                if (dialog.resizing) {
                    dialog.resizing = false;
                    viewConfig.syncGeometry();
                    viewConfig.setThemeShadow(true);
                }

                universalSettings.setScreenScales(latteView.positioner.currentScreenName, dialog.userScaleWidth, dialog.userScaleHeight);
            }
        }

        onPressed: (mouse) => {
            startPos = pointerPos(mouse);
            startSize = Qt.size(dialog.appliedWidth, dialog.appliedHeight);
            initialized = true;
        }

        onPositionChanged: (mouse) => {
            if (!pressed || !initialized) {
                return;
            }

            var pos = pointerPos(mouse);

            if (LatteCore.WindowSystem.isPlatformWayland && !dialog.resizing) {
                grow();
                pos = Qt.point(pos.x + shift.x, pos.y + shift.y);
                lastPos = pos;
            }

            var differX = (_corner.atRight ? 1 : -1) * (pos.x - startPos.x);
            var differY = (_corner.atBottom ? 1 : -1) * (pos.y - startPos.y);

            //! it grows to both sides where it is centred
            var newWidth = startSize.width + (_corner.isHorizontal && !dialog.advancedLevel ? 2 : 1) * differX;
            dialog.userScaleWidth = (clamped(newWidth, dialog.minWidth, dialog.maxWidth) / dialog.proposedWidth).toFixed(3);

            //! the advanced mode always takes the whole height
            if (!dialog.advancedLevel) {
                var newHeight = startSize.height + (_corner.isHorizontal ? 1 : 2) * differY;
                dialog.userScaleHeight = (clamped(newHeight, dialog.minHeight, dialog.maxHeight) / dialog.proposedHeight).toFixed(3);
            }

            if (!dialog.resizing) {
                viewConfig.syncGeometry();
            }
        }

        onReleased: finish()
        onCanceled: finish()

        onDoubleClicked: {
            initialized = false;
            dialog.userScaleWidth = 1;
            dialog.userScaleHeight = 1;
            universalSettings.setScreenScales(latteView.positioner.currentScreenName, 1, 1);
            viewConfig.syncGeometry();
        }
    }
}
