#! /usr/bin/env bash

$XGETTEXT `find default -name \*.js -o -name \*.qml -o -name \*.cpp` -o $podir/waldrichdock_indicator_lu.waldrich.dock.default.pot
$XGETTEXT `find lu.waldrich.dock.plasma -name \*.js -o -name \*.qml -o -name \*.cpp` -o $podir/waldrichdock_indicator_lu.waldrich.dock.plasma.pot
