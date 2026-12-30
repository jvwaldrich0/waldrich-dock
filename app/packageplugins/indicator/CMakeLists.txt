kcoreaddons_add_plugin(waldrichdock_packagestructure_indicator SOURCES indicatorpackage.cpp INSTALL_NAMESPACE kpackage/packagestructure)
set_target_properties(waldrichdock_packagestructure_indicator PROPERTIES OUTPUT_NAME waldrichdock_indicator)

target_link_libraries(waldrichdock_packagestructure_indicator
   KF6::ConfigQml  # KF5::Declarative -> KF6::ConfigQml; carries the QML engine setup
   KF6::I18n
   KF6::Package
)

# KDE_INSTALL_KSERVICETYPES5DIR is removed in Plasma 6: the package structure is
# registered from the JSON metadata K_PLUGIN_CLASS_WITH_JSON embeds in the plugin.
