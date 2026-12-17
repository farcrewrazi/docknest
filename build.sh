#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
export CLANG_MODULE_CACHE_PATH="$PWD/.build/cache"
out="${1:-$PWD/dist}"
mkdir -p "$out"
out=$(cd "$out" && pwd)
swift build --disable-sandbox -c release --arch arm64
exe="$(swift build --disable-sandbox -c release --arch arm64 --show-bin-path)/DockNest"
stage=$(mktemp -d "$PWD/.build/stage.XXXXXX")
trap 'rm -rf "$stage"' EXIT
app="$stage/DockNest.app"
icons="$stage/DockNest.iconset"
mkdir -p "$icons" "$app/Contents/"{MacOS,Resources}
cp "$exe" "$app/Contents/MacOS/"
cp Info.plist "$app/Contents/"
swiftc -O -target arm64-apple-macos13.0 Launcher.swift Sources/DockNest/LauncherGrid.swift -o "$app/Contents/MacOS/CategoryLauncher"
"$exe" --check "$app/Contents/MacOS/CategoryLauncher"
for n in 16 32 128 256 512; do
 sips -z "$n" "$n" art.png --out "$icons/icon_${n}x${n}.png" >/dev/null
 sips -z "$((n*2))" "$((n*2))" art.png --out "$icons/icon_${n}x${n}@2x.png" >/dev/null
done
python3 - "$icons" "$app/Contents/Resources/DockNest.icns" <<'PYICON'
from pathlib import Path
import sys, struct
def chunk(tag, data):
    return tag.encode()+struct.pack(">I",len(data)+8)+data
parts=[]
for n,tags in [(16,("icp4","ic11")),(32,("icp5","ic12")),(128,("ic07","ic13")),(256,("ic08","ic14")),(512,("ic09","ic10"))]:
    for suffix,tag in zip(("","@2x"),tags):
        data=(Path(sys.argv[1])/f"icon_{n}x{n}{suffix}.png").read_bytes()
        assert int.from_bytes(data[16:20],"big")==n*(2 if suffix else 1)
        parts.append(chunk(tag,data))
Path(sys.argv[2]).write_bytes(chunk("icns",b"".join(parts)))
PYICON
rm -r "$icons"
codesign --force --options runtime --sign "${SIGN_ID:--}" "$app"
codesign --verify --strict --verbose "$app"
ditto "$app" "$out/DockNest.app"
ln -s /Applications "$stage/Applications"
dmg="$out/DockNest-1.0.0.dmg"
hdiutil makehybrid -hfs -hfs-volume-name DockNest -o "$stage.raw.dmg" "$stage"
hdiutil convert "$stage.raw.dmg" -ov -format UDZO -o "$dmg"
rm "$stage.raw.dmg"
if [[ -n "${NOTARY_PROFILE:-}" ]]; then
 codesign --sign "$SIGN_ID" "$dmg"
 xcrun notarytool submit "$dmg" --keychain-profile "$NOTARY_PROFILE" --wait
 xcrun stapler staple "$dmg"
 xcrun stapler validate "$dmg"
fi
hdiutil verify "$dmg"
ditto -ck --keepParent "$app" "$out/DockNest-1.0.0.zip"
