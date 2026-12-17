#!/bin/zsh
set -euo pipefail
cd "${0:A:h:h}"

image=dist/release/Still.dmg
[[ -f $image ]] || { echo "Run make release VERSION=x.y.z first." >&2; exit 1; }
xcrun stapler validate -q "$image"

mnt=$(mktemp -d)
trap 'hdiutil detach -quiet "$mnt" 2>/dev/null || true; rmdir "$mnt"' EXIT
diskutil image attach --readOnly --nobrowse --mountPoint "$mnt" "$image" >/dev/null
version=$(plutil -extract CFBundleShortVersionString raw "$mnt/Still.app/Contents/Info.plist")
tag=v$version

git tag "$tag"
git push origin "$tag"
gh release create "$tag" "$image" --verify-tag --title "Still $version" --generate-notes
echo "Published Still $version"
