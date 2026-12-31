/*
    SPDX-FileCopyrightText: 2026 João V. Waldrich <contact@waldrich.lu>
    SPDX-License-Identifier: GPL-3.0-or-later
*/

.pragma library

var THEME = 0;
var NOTCH = 1;
//! saved as "Island" before it was called Float
var FLOAT = 2;
var RECT = 3;

//! Notch and Rect are part of the screen edge
function floats(style) {
    return style === THEME || style === FLOAT;
}

//! The options a style has its own values for. What the user had for the Plasma theme comes back
//! when they return to it.
var OWN = ["panelSize", "backgroundRadius", "screenEdgeMargin"];

function apply(configuration, style) {
    var current = configuration.backgroundStyle;

    if (current === style) {
        return;
    }

    if (current === THEME) {
        var saved = {};
        OWN.forEach(function (key) { saved[key] = configuration[key]; });
        configuration.themeBackgroundOptions = JSON.stringify(saved);
    }

    configuration.useThemePanel = true;

    if (style === THEME) {
        var previous = {};
        try {
            previous = JSON.parse(configuration.themeBackgroundOptions);
        } catch (e) {
            //! nothing was saved, the options stay as they are
        }
        OWN.forEach(function (key) {
            if (typeof previous[key] === "number") {
                configuration[key] = previous[key];
            }
        });
    } else {
        if (current === THEME) {
            configuration.panelSize = 100;
            configuration.backgroundRadius = -1;
        }
        configuration.screenEdgeMargin = floats(style) ? Math.max(8, configuration.screenEdgeMargin) : -1;
    }

    configuration.backgroundStyle = style;
}
