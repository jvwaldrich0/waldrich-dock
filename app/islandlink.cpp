/*
    SPDX-FileCopyrightText: 2026 João V. Waldrich
    SPDX-License-Identifier: GPL-2.0-or-later
*/

#include "islandlink.h"

#include <QDBusConnection>
#include <QDBusMessage>
#include <QDBusServiceWatcher>

#include <KIO/ApplicationLauncherJob>
#include <KService>

namespace Latte {

namespace {
const QString SERVICE = QStringLiteral("lu.waldrich.Island.Instance");
const QString PATH = QStringLiteral("/Island");
const QString INTERFACE = QStringLiteral("lu.waldrich.Island");

KService::Ptr island()
{
    return KService::serviceByDesktopName(QStringLiteral("waldrich-island"));
}
}

IslandLink::IslandLink(QObject *parent)
    : QObject(parent)
{
    auto bus = QDBusConnection::sessionBus();
    bus.connect(SERVICE, PATH, INTERFACE, QStringLiteral("reservedChanged"), this, SLOT(setReserved(QString, int)));
    bus.connect(SERVICE, PATH, INTERFACE, QStringLiteral("takenChanged"), this, SLOT(setTaken(QString, int, bool)));

    auto watcher = new QDBusServiceWatcher(SERVICE, bus, QDBusServiceWatcher::WatchForOwnerChange, this);
    connect(watcher, &QDBusServiceWatcher::serviceUnregistered, this, &IslandLink::clear);
    connect(watcher, &QDBusServiceWatcher::serviceRegistered, this, &IslandLink::ask);

    ask();
}

//! the answer is the signals
void IslandLink::ask()
{
    auto message = QDBusMessage::createMethodCall(SERVICE, PATH, INTERFACE, QStringLiteral("askReserved"));
    message.setAutoStartService(false);
    QDBusConnection::sessionBus().send(message);
}

int IslandLink::reserved(const QString &screenName) const
{
    return screenName == m_screenName ? m_height : 0;
}

void IslandLink::setReserved(const QString &screenName, int height)
{
    if (screenName == m_screenName && height == m_height) {
        return;
    }

    m_screenName = screenName;
    m_height = qMax(0, height);
    Q_EMIT reservedChanged();
}

//! an island from before takenChanged only tells what it reserves
int IslandLink::taken(const QString &screenName) const
{
    return qMax(reserved(screenName), screenName == m_takenScreenName ? m_taken : 0);
}

int IslandLink::takenAtSides(const QString &screenName) const
{
    return m_cornersTaken ? taken(screenName) : reserved(screenName);
}

void IslandLink::setTaken(const QString &screenName, int height, bool corners)
{
    if (screenName == m_takenScreenName && height == m_taken && corners == m_cornersTaken) {
        return;
    }

    m_takenScreenName = screenName;
    m_taken = qMax(0, height);
    m_cornersTaken = corners;
    Q_EMIT reservedChanged();
}

void IslandLink::clear()
{
    setReserved(QString(), 0);
    setTaken(QString(), 0, false);
}

bool IslandLink::isInstalled()
{
    return island();
}

void IslandLink::openSettings()
{
    const KService::Ptr service = island();

    if (!service) {
        return;
    }

    for (const auto &action : service->actions()) {
        if (action.name() == QLatin1String("Settings")) {
            (new KIO::ApplicationLauncherJob(action))->start();
            return;
        }
    }
}

}
