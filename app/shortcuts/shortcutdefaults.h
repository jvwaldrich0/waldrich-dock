/*
    SPDX-FileCopyrightText: 2026 João V. Waldrich
    SPDX-License-Identifier: GPL-2.0-or-later
*/

#ifndef SHORTCUTDEFAULTS_H
#define SHORTCUTDEFAULTS_H

// Qt
#include <QKeySequence>
#include <Qt>

#include <array>

namespace Latte {
namespace ShortcutsPart {

//! Keys of the entries 10-19. The new-instance shortcuts (Meta+Ctrl+key) use all of them.
inline Qt::Key newInstanceEntryKey(int entry)
{
    static constexpr std::array<Qt::Key, 10> keysAboveTen{Qt::Key_0, Qt::Key_Z, Qt::Key_X, Qt::Key_C, Qt::Key_V,
                                                          Qt::Key_B, Qt::Key_N, Qt::Key_M, Qt::Key_Comma, Qt::Key_Period};
    return (entry >= 10 && entry <= 19) ? keysAboveTen[entry - 10] : Qt::Key_unknown;
}

//! Default "activate entry N" shortcut. Entries 1-9 are Meta+1..9, entries 10-19 are Meta+key.
//! Meta+0 (10), Meta+V (14), Meta+B (15) and Meta+N (16) have no default: the island owns them.
inline QKeySequence defaultActivateEntryShortcut(int entry)
{
    if (entry >= 1 && entry <= 9) {
        return QKeySequence(Qt::META | static_cast<Qt::Key>(Qt::Key_0 + entry));
    }

    switch (entry) {
    case 11: case 12: case 13: case 17: case 18: case 19:
        return QKeySequence(Qt::META | newInstanceEntryKey(entry));
    default:
        return QKeySequence();
    }
}

//! "Show Dock/Panel" had Meta+` and "Cycle Through Dock/Panel Settings Windows" had Meta+A;
//! both clash with the island, so they have no default.
inline QKeySequence defaultShowViewsShortcut() { return QKeySequence(); }
inline QKeySequence defaultShowViewSettingsShortcut() { return QKeySequence(); }

}
}

#endif // SHORTCUTDEFAULTS_H
