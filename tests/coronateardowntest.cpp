/*
    SPDX-FileCopyrightText: 2026 João V. Waldrich <contact@waldrich.lu>
    SPDX-License-Identifier: GPL-2.0-or-later
*/

// main() deletes the corona after the event loop has ended. What it owns has to go right then: left
// for a deleteLater(), its KWayland objects outlive the Wayland connection and the dock crashes.

#include "../app/lattecorona.h"
#include "../app/settings/universalsettings.h"
#include "../app/wm/abstractwindowinterface.h"
#include "coronafixture.h"

#include <QPointer>
#include <QtTest>

class CoronaTeardownTest : public QObject
{
    Q_OBJECT

private Q_SLOTS:
    void collaboratorsGoWithTheCorona();

private:
    XdgSandbox m_sandbox;
};

void CoronaTeardownTest::collaboratorsGoWithTheCorona()
{
    QVERIFY(m_sandbox.arm());

    Latte::Corona *corona = buildHeadlessCorona();
    QPointer<Latte::WindowSystem::AbstractWindowInterface> wm = corona->wm();
    QPointer<Latte::UniversalSettings> settings = corona->universalSettings();
    QVERIFY(wm && settings);

    delete corona;

    QVERIFY(!wm);
    QVERIFY(!settings);
}

QTEST_MAIN(CoronaTeardownTest)
#include "coronateardowntest.moc"
