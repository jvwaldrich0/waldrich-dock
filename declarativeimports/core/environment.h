/*
    SPDX-FileCopyrightText: 2020 Michail Vourlakos <mvourlakos@gmail.com>
    SPDX-License-Identifier: GPL-2.0-or-later
*/

#ifndef LATTEENVIRONMENT_H
#define LATTEENVIRONMENT_H

// Qt
#include <QObject>
#include <QQmlEngine>
#include <QJSEngine>

// KDE
#include <KConfigWatcher>

namespace Latte{

class Environment final: public QObject
{
    Q_OBJECT

    Q_PROPERTY(int separatorLength READ separatorLength CONSTANT)

    //! KDE's animation speed as it is now: 1 is the default, 0 is no animations
    Q_PROPERTY(qreal durationFactor READ durationFactor NOTIFY durationFactorChanged)
    Q_PROPERTY(uint shortDuration READ shortDuration NOTIFY durationFactorChanged)
    Q_PROPERTY(uint longDuration READ longDuration NOTIFY durationFactorChanged)

    Q_PROPERTY(uint frameworksVersion READ frameworksVersion CONSTANT)
    Q_PROPERTY(uint plasmaDesktopVersion READ plasmaDesktopVersion CONSTANT)

public:
    static const int SeparatorLength = 5;

    explicit Environment(QObject *parent = nullptr);

    int separatorLength() const;

    qreal durationFactor() const;
    uint shortDuration() const;
    uint longDuration() const;

    uint frameworksVersion() const;
    uint plasmaDesktopVersion();

public Q_SLOTS:
    Q_INVOKABLE uint makeVersion(uint major, uint minor, uint release) const;

Q_SIGNALS:
    void durationFactorChanged();

private:
    uint identifyPlasmaDesktopVersion();

private:
    void updateDurationFactor();

    int m_plasmaDesktopVersion{ -1};
    qreal m_durationFactor{1.0};
    KConfigWatcher::Ptr m_kdeglobals;

};

static QObject *environment_qobject_singletontype_provider(QQmlEngine *engine, QJSEngine *scriptEngine)
{
    Q_UNUSED(engine)
    Q_UNUSED(scriptEngine)

// NOTE: QML engine is the owner of this resource
    return new Environment;
}

}

#endif
