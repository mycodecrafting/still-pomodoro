#!/bin/zsh
set -euo pipefail
cd "${0:A:h:h}"

image=dist/release/Still.dmg
bucket=${STILL_R2_BUCKET:-still-downloads}
[[ -f $image ]] || { echo "Run ./scripts/dmg.sh --release first." >&2; exit 1; }
xcrun stapler validate -q "$image"

mnt=$(mktemp -d)
trap 'hdiutil detach -quiet "$mnt" 2>/dev/null || true; rmdir "$mnt"' EXIT
hdiutil attach -quiet -nobrowse -readonly -mountpoint "$mnt" "$image"
version=$(plutil -extract CFBundleShortVersionString raw "$mnt/Still.app/Contents/Info.plist")

for name in "Still-$version.dmg" Still.dmg; do
    npx --yes wrangler@4 r2 object put "$bucket/$name" --remote \
        --file "$image" \
        --content-type application/x-apple-diskimage \
        --cache-control "public, max-age=300"
done
echo "Published Still $version"
