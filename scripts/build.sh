#!/bin/zsh
set -euo pipefail
cd "${0:A:h:h}"
export CLANG_MODULE_CACHE_PATH="$PWD/.build/clang-cache"
export SWIFTPM_MODULECACHE_OVERRIDE="$PWD/.build/module-cache"
flags=(-c release --arch arm64 --arch x86_64 --disable-sandbox --cache-path "$PWD/.build/cache")
swift build "${flags[@]}"
bin=$(swift build "${flags[@]}" --show-bin-path)
app="${STILL_BUILD_DIR:-$PWD/dist}/Still.app"
mkdir -p "$app/Contents/MacOS"
cp "$bin/Still" "$app/Contents/MacOS/Still"
mkdir -p "$app/Contents/Resources"
swift scripts/icon.swift "$app/Contents/Resources/AppIcon.icns"
cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>Still</string>
<key>CFBundleIconFile</key><string>AppIcon</string>
<key>CFBundleIdentifier</key><string>app.still.pomodoro</string>
<key>CFBundleName</key><string>Still</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>${STILL_VERSION:-1.0}</string>
<key>CFBundleVersion</key><string>${STILL_VERSION:-1}</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
<key>LSUIElement</key><true/>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
if [[ -n ${STILL_SIGN_IDENTITY:-} ]]; then
    codesign --force --options runtime --timestamp --sign "$STILL_SIGN_IDENTITY" "$app"
else
    codesign --force --sign - "$app"
fi
codesign --verify --strict "$app"
echo "Built $app"
