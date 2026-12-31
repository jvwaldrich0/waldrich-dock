/*
    SPDX-FileCopyrightText: 2020 Michail Vourlakos <mvourlakos@gmail.com>
    SPDX-License-Identifier: GPL-2.0-or-later
*/

#include "environment.h"

// Qt
#include <QDebug>
#include <QProcess>

// KDE
#include <KConfigGroup>

// Plasma
#include <Plasma/plasma_version.h>

#define LONGDURATION 240
#define SHORTDURATION 40

namespace Latte{

const int Environment::SeparatorLength;

Environment::Environment(QObject *parent)
    : QObject(parent)
    , m_kdeglobals(KConfigWatcher::create(KSharedConfig::openConfig(QStringLiteral("kdeglobals"))))
{
    updateDurationFactor();
    connect(m_kdeglobals.data(), &KConfigWatcher::configChanged, this, [this](const KConfigGroup &group) {
        if (group.name() == QLatin1String("KDE")) {
            updateDurationFactor();
        }
    });
}

void Environment::updateDurationFactor()
{
    const qreal factor = qBound(0.0, m_kdeglobals->config()->group(QStringLiteral("KDE")).readEntry("AnimationDurationFactor", 1.0), 10.0);

    if (m_durationFactor != factor) {
        m_durationFactor = factor;
        Q_EMIT durationFactorChanged();
    }
}

qreal Environment::durationFactor() const
{
    return m_durationFactor;
}

int Environment::separatorLength() const
{
    return SeparatorLength;
}

uint Environment::shortDuration() const
{
    return qRound(SHORTDURATION * m_durationFactor);
}

uint Environment::longDuration() const
{
    return qRound(LONGDURATION * m_durationFactor);
}

uint Environment::frameworksVersion() const
{
    return PLASMA_VERSION;
}

uint Environment::plasmaDesktopVersion()
{
    if (m_plasmaDesktopVersion == -1) {
        m_plasmaDesktopVersion = identifyPlasmaDesktopVersion();
    }

    return m_plasmaDesktopVersion;
}

uint Environment::makeVersion(uint major, uint minor, uint release) const
{
    return (((major) << 16) | ((minor) << 8) | (release));
}

uint Environment::identifyPlasmaDesktopVersion()
{
    //! Identify Plasma Desktop version
    QStringList plasmaDesktopVersionParts = QStringLiteral(PLASMA_WORKSPACE_VERSION).split(QLatin1Char('.'));

    if (plasmaDesktopVersionParts.count() == 3) {
        qDebug() << " /////////////////////////";
        uint maj = plasmaDesktopVersionParts[0].toUInt();
        uint min = plasmaDesktopVersionParts[1].toUInt();
        uint rel = plasmaDesktopVersionParts[2].toUInt();

        if (maj > 0) {
            uint desktopVersion = makeVersion(maj, min, rel);

            QString message(QStringLiteral("Plasma Desktop version:  ") + QString::number(maj) + QStringLiteral(".")
                    + QString::number(min) + QStringLiteral(".") + QString::number(rel)
                    + QStringLiteral(" (") + QString::number(desktopVersion) + QStringLiteral(")"));
            qDebug() << message;
            qDebug() << " /////////////////////////";

            return desktopVersion;
        }

        qDebug() << " /////////////////////////";
    }

    return 0;
}

}
