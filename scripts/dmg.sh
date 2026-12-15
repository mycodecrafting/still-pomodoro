#!/bin/zsh
set -euo pipefail
cd "${0:A:h:h}"

if (( $# > 1 )) || [[ $# == 1 && $1 != --release ]]; then
    echo "Usage: $0 [--release]" >&2
    exit 2
fi

mkdir -p .build/dmg dist
out="$PWD/dist"
identity=""
if [[ ${1:-} == --release ]]; then
    identity=$(security find-identity -v -p codesigning | awk -v id="${STILL_SIGN_IDENTITY:-}" '
        /"Developer ID Application: / && (!id || $2 == id) { print $2 }
    ')
    if [[ -z $identity || $identity == *$'\n'* ]]; then
        echo "Select one valid Developer ID Application certificate with STILL_SIGN_IDENTITY=<SHA-1>." >&2
        exit 1
    fi
    out=$(mktemp -d "$PWD/.build/dmg/release.XXXXXXXX")
    trap 'rm -rf "$out"' EXIT
fi

STILL_BUILD_DIR="$out" STILL_SIGN_IDENTITY="$identity" ./scripts/build.sh
cp scripts/dmg/background@2x.png .build/dmg/
sips -Z 680 scripts/dmg/background@2x.png --out .build/dmg/background.png >/dev/null
image="$out/Still.dmg"
uvx dmgbuild==1.6.7 -D "app=$out/Still.app" -s scripts/dmg/settings.py Still "$image"
hdiutil verify -quiet "$image"

if [[ -n $identity ]]; then
    codesign --force --timestamp --sign "$identity" "$image"
    codesign --verify --strict "$image"
    mv "$image" .build/dmg/Still.dmg
    image="$PWD/.build/dmg/Still.dmg"
    profile=${STILL_NOTARY_PROFILE:-Still}
    result="$out/submission.plist"
    xcrun notarytool submit "$image" --keychain-profile "$profile" --wait --output-format plist > "$result"
    id=$(plutil -extract id raw "$result")
    echo "Apple submission: $id"
    if [[ $(plutil -extract status raw "$result") != Accepted ]]; then
        xcrun notarytool log "$id" --keychain-profile "$profile" >&2
        exit 1
    fi
    xcrun stapler staple "$image"
    xcrun stapler validate "$image"
    codesign --verify --strict "$image"
    spctl --assess --type open --context context:primary-signature --verbose "$image"
    mkdir -p dist/release
    mv "$image" dist/release/Still.dmg
    image="$PWD/dist/release/Still.dmg"
fi
echo "Built $image"
