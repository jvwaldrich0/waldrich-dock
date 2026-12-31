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

    auto watcher = new QDBusServiceWatcher(SERVICE, bus, QDBusServiceWatcher::WatchForOwnerChange, this);
    connect(watcher, &QDBusServiceWatcher::serviceUnregistered, this, [this]() { setReserved(QString(), 0); });
    connect(watcher, &QDBusServiceWatcher::serviceRegistered, this, &IslandLink::ask);

    ask();
}

//! the answer is the signal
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
