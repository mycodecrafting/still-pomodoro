#!/bin/zsh
set -euo pipefail
cd "${0:A:h:h}"

: "${STILL_VERSION:?}" "${STILL_BUILD:?}"
profile=${STILL_PROFILE:-scripts/Still.provisionprofile}
[[ -f $profile ]] || { echo "No provisioning profile at $profile" >&2; exit 1; }
identities=$(security find-identity -v)
for name in "Apple Distribution" "3rd Party Mac Developer Installer"; do
    [[ $identities == *"\"$name: "* ]] || { echo "Missing or untrusted certificate: $name" >&2; exit 1; }
done

unset STILL_SIGN_IDENTITY
export STILL_BUILD_DIR="$PWD/.build/appstore"
./scripts/build.sh
app="$STILL_BUILD_DIR/Still.app"
plist="$app/Contents/Info.plist"
plutil -replace CFBundleVersion -string "$STILL_BUILD" "$plist"
plutil -replace LSApplicationCategoryType -string public.app-category.productivity "$plist"
plutil -replace ITSAppUsesNonExemptEncryption -bool false "$plist"
cp "$profile" "$app/Contents/embedded.provisionprofile"
# App Store Connect rejects bundles carrying the quarantine flag of a downloaded profile.
xattr -cr "$app"

codesign --force --options runtime --timestamp \
    --entitlements scripts/appstore.entitlements --sign "Apple Distribution" "$app"
codesign --verify --strict "$app"
mkdir -p dist
productbuild --component "$app" /Applications --sign "3rd Party Mac Developer Installer" dist/Still.pkg
pkgutil --check-signature dist/Still.pkg
echo "Built $PWD/dist/Still.pkg"
