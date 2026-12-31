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
//! a screen. KWin counts it in for the windows, but gives the edge itself to the dock. And how far down
//! the island itself reaches, which it may not keep free at all.
class IslandLink : public QObject
{
    Q_OBJECT

public:
    explicit IslandLink(QObject *parent = nullptr);

    //! the height of the strip on that screen, 0 without one
    int reserved(const QString &screenName) const;
    //! how far down that screen a dock on its top edge has to start
    int taken(const QString &screenName) const;
    //! the same at the sides of the screen, which an island in the middle leaves free
    int takenAtSides(const QString &screenName) const;

    static bool isInstalled();
    static void openSettings();

Q_SIGNALS:
    void reservedChanged();

private Q_SLOTS:
    void setReserved(const QString &screenName, int height);
    void setTaken(const QString &screenName, int height, bool corners);
    void clear();

private:
    void ask();

    QString m_screenName;
    int m_height{0};
    QString m_takenScreenName;
    int m_taken{0};
    bool m_cornersTaken{false};
};

}

#endif
