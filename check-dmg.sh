#!/bin/bash
set -euo pipefail
temp=$(mktemp -d)
cleanup() {
    if [[ -n "${mounted:-}" ]]; then
        hdiutil detach "$temp/mount" || return 1
    fi
    rm -rf "$temp"
}
trap cleanup EXIT
hdiutil attach -readonly -nobrowse -mountpoint "$temp/mount" "${1:?Pass a DockNest DMG}"
mounted=1
ditto "$temp/mount/DockNest.app" "$temp/DockNest.app"
codesign --verify --deep --strict --verbose "$temp/DockNest.app"
bin="$temp/DockNest.app/Contents/MacOS"
"$bin/DockNest" --check "$bin/CategoryLauncher"
if [[ -n "${2:-}" ]]; then
    "$bin/DockNest" --check "$2"
fi
