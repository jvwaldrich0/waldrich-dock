#!/usr/bin/env bash
# The dock and the island together on several screens and scales, each case in a nested KWin of its own
# with two 1920x1080 screens, on Wayland and through Xwayland. Not part of ctest: it takes ~10 minutes.
#
#   tests/e2e/screens.sh [CASE...]     all of them without arguments; names are in screens.py
#
# STAGE is a prefix both programs were installed to (cmake --install with that CMAKE_INSTALL_PREFIX),
# OUT where the pictures and logs go: look at them, only the geometry is checked by itself.
# PLATFORMS="wayland xcb" picks the platform; needs kscreen-doctor, qml6, python-dbus, python-gobject, xprop.
set -u
REPO="$(cd "$(dirname "$0")/../.." && pwd)"
. "$REPO/tests/lib/nested_kwin.sh"
HERE="$REPO/tests/e2e"
: "${STAGE:?the prefix the dock and the island are installed to}"
OUT="${OUT:-$PWD/screens-out}"
[ -x "$STAGE/bin/waldrichdock" ] || { echo "no waldrichdock in $STAGE/bin"; exit 2; }
QML="$(find "$STAGE" -path '*/lu/waldrich/dock/core/qmldir' -print -quit)"
QML="${QML%/lu/waldrich/dock/core/qmldir}"
[ $# -gt 0 ] || mapfile -t cases < <(python3 "$HERE/screens.py" --list)
[ $# -eq 0 ] || cases=("$@")

failed=0
for case in "${cases[@]}"; do
    for platform in ${PLATFORMS:-wayland xcb}; do
        out="$OUT/$case-$platform"
        work="$(mktemp -d /tmp/dock-screens.XXXXXX)" || exit 2
        mkdir -p "$out" "$work/home/.config/waldrich-dock"
        # Always visible, so that it reserves its space.
        sed 's/^visibility=.*/visibility=0/' "$REPO/shell/package/contents/templates/Default.layout.latte" \
            > "$work/home/.config/waldrich-dock/Default.layout.latte"
        printf '[UniversalSettings]\ncurrentLayout=Default\n' > "$work/home/.config/waldrichdockrc"
        printf '[behaviour]\ntourSeen=true\n' > "$work/home/.config/waldrich-island.conf"
        # The dock's lock file goes by the user's name; a real dock may be running.
        cat > "$work/session.sh" <<EOF
#!/bin/bash
export USER=screens\$\$ LANG=C.UTF-8 XDG_CURRENT_DESKTOP=KDE KDE_FULL_SESSION=true KDE_SESSION_VERSION=6
export QT_QPA_PLATFORM=$platform STAGE="$STAGE" OUT="$out" XDG_DATA_DIRS="$STAGE/share:/usr/share"
export QML_IMPORT_PATH="$QML" QT_PLUGIN_PATH="${QML%/qml}/plugins"
timeout 100 python3 "$HERE/screens.py" $case; rc=\$?
rm -f "/tmp/waldrichdock.\$USER.lock"
exit \$rc
EOF
        chmod +x "$work/session.sh"
        # The host's own system bus stays out of it.
        DBUS_SYSTEM_BUS_ADDRESS=unix:path=/nonexistent launch_nested_kwin --home "$work/home" \
            --width 1920 --height 1080 --timeout 110 --kwin --output-count=2 --kwin --xwayland \
            --env KWIN_SCREENSHOT_NO_PERMISSION_CHECKS=1 -- "$work/session.sh" > "$out/log.txt" 2>&1
        rc=$?
        grep -E '^(FAIL|note)' "$out/log.txt"
        if [ $rc = 0 ]; then echo "pass  $case $platform"; else echo "FAIL  $case $platform (see $out/log.txt)"; failed=1; fi
        rm -rf --one-file-system -- "$work"
    done
done
exit $failed
