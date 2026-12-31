/*
    SPDX-FileCopyrightText: 2026 João V. Waldrich
    SPDX-License-Identifier: GPL-2.0-or-later
*/

#ifndef ISLANDLINK_H
#define ISLANDLINK_H

#include <QObject>
#include <QString>

namespace Latte {

//! What Waldrich Island, when it runs, tells on the session bus: the strip it keeps along the top of
//! a screen. KWin counts it in for the windows, but gives the edge itself to the dock.
class IslandLink : public QObject
{
    Q_OBJECT

public:
    explicit IslandLink(QObject *parent = nullptr);

    //! the height of the strip on that screen, 0 without one
    int reserved(const QString &screenName) const;

    static bool isInstalled();
    static void openSettings();

Q_SIGNALS:
    void reservedChanged();

private Q_SLOTS:
    void setReserved(const QString &screenName, int height);

private:
    void ask();

    QString m_screenName;
    int m_height{0};
};

}

#endif
