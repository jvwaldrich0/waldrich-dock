if(HAVE_X11)
    list(APPEND waldrichdock-app_SRCS ${CMAKE_CURRENT_SOURCE_DIR}/xwindowinterface.cpp)
endif()

set(waldrichdock-app_SRCS
    ${waldrichdock-app_SRCS}
    ${CMAKE_CURRENT_SOURCE_DIR}/abstractwindowinterface.cpp
    ${CMAKE_CURRENT_SOURCE_DIR}/schemecolors.cpp
    ${CMAKE_CURRENT_SOURCE_DIR}/waylandinterface.cpp
    ${CMAKE_CURRENT_SOURCE_DIR}/waylandlayershell.cpp
    ${CMAKE_CURRENT_SOURCE_DIR}/windowinfowrap.cpp
    ${CMAKE_CURRENT_SOURCE_DIR}/tasktools.cpp
    PARENT_SCOPE
)
