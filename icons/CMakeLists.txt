include(ECMInstallIcons)

ecm_install_icons(ICONS
    16-apps-waldrichdock.svg
    22-apps-waldrichdock.svg
    24-apps-waldrichdock.svg
    32-apps-waldrichdock.svg
    48-apps-waldrichdock.svg
    sc-apps-waldrichdock.svg
THEME hicolor
DESTINATION ${KDE_INSTALL_ICONDIR})

install(FILES lu.waldrich.dock.plasmoid.svg DESTINATION ${KDE_INSTALL_ICONDIR}/breeze/applets/256)
