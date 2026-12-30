#!/usr/bin/env bash
# Where the QML directories and Qt's test runner are. ctest passes all three values from CMake
# (LATTE_QML_GATE_ENV in tests/CMakeLists.txt); a script run by hand detects them here. Nothing
# assumes a libdir name: it is lib64 on Fedora and lib on Arch.
#
# Sourced, never executed. Failures are reported on stderr with a non-zero return.

# stage_qml_rel <stage>: the QML install dir inside a staged install, relative to the stage
# (e.g. usr/lib/qt6/qml). LATTE_QML_INSTALL_DIR is the absolute dir CMake installs to; without
# it the stage itself is searched. Fails when the dock's core module is not there, so that no
# gate can go on with a missing or empty directory.
stage_qml_rel() {
    local stage="$1" marker=lu/waldrich/dock/core/qmldir rel
    if [ -n "${LATTE_QML_INSTALL_DIR:-}" ]; then
        rel="${LATTE_QML_INSTALL_DIR#/}"
    else
        rel="$(cd "$stage" && find usr -path "*/$marker" -print -quit)"
        rel="${rel%"/$marker"}"
    fi
    if [ -z "$rel" ] || [ ! -f "$stage/$rel/$marker" ]; then
        echo "no staged QML modules: $marker not found in $stage/${rel:-usr}" >&2
        return 2
    fi
    echo "$rel"
}

# _qt_query <variable>: ask Qt 6 itself. The unversioned tools can be Qt 5, hence the 6 names.
_qt_query() {
    local tool
    for tool in qtpaths6 qtpaths-qt6 qmake6 qmake-qt6 /usr/lib*/qt6/bin/qtpaths6 /usr/lib*/qt6/bin/qmake6; do
        command -v "$tool" >/dev/null 2>&1 || continue
        # qmake only knows the single-dash spelling, which qtpaths accepts too.
        "$tool" -query "$1" 2>/dev/null && return 0
    done
    echo "cannot detect $1: no Qt 6 qtpaths or qmake found" >&2
    return 2
}

# resolve_qt_paths: set LATTE_QT_QML_DIR (Qt's own QML modules) and QMLTESTRUNNER where the
# caller's environment did not, and check that both exist.
resolve_qt_paths() {
    local bins
    if [ -z "${LATTE_QT_QML_DIR:-}" ]; then
        LATTE_QT_QML_DIR="$(_qt_query QT_INSTALL_QML)" || return 2
    fi
    if [ -z "${QMLTESTRUNNER:-}" ]; then
        bins="$(_qt_query QT_INSTALL_BINS)" || return 2
        QMLTESTRUNNER="$bins/qmltestrunner"
    fi
    [ -d "$LATTE_QT_QML_DIR" ] || { echo "no Qt QML directory at $LATTE_QT_QML_DIR (set LATTE_QT_QML_DIR)" >&2; return 2; }
    command -v "$QMLTESTRUNNER" >/dev/null 2>&1 || { echo "no qmltestrunner at $QMLTESTRUNNER (set QMLTESTRUNNER)" >&2; return 2; }
}
