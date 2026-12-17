# Still

A quiet, native macOS Pomodoro timer. SwiftUI + AppKit, no dependencies. Requires macOS 13 or later.

```sh
./scripts/build.sh
open dist/Still.app
```

Move `dist/Still.app` to Applications to keep it.

- A physical screen-edge attachment: 248 × 52 points at the top/bottom, 64 × 224 at the sides. The pure black body grows out of the bezel with concave fillets, like a notch; only the exposed outline is rounded and rimmed with light; nothing is drawn along the bezel.
- A warm light along the exposed lip shortens as time runs out and the ring glows while running. Everything turns mint for breaks. Digits are set in New York and change without animation.
- After five seconds without the mouse the slab slides into the edge, leaving a slim tab whose lit bar shows time remaining. Hovering the tab brings it back. A finished session wakes it and, until the next session is started, keeps it out, names the phase in the menu bar, and posts a system notification (optional). Controls brighten on hover; the slide and all motion respect Reduce Motion.
- Start/pause is always available: a solid warm coin when idle that recedes to a quiet ring once running. The ellipsis menu appears on hover (right-click works anywhere) with reset, skip, settings, and quit. Space starts/pauses when the timer has keyboard focus.
- Settings open in a separate, freely movable standard window, with its position remembered. A live miniature desk shows the widget exactly where the current edge and position put it, above a native grouped form.
- Choose a display, an edge, and a position along it. Top placement avoids the camera housing on notched displays. The attachment deliberately overlays the menu bar or Dock where they share its position; use the position slider to keep preferred controls clear.
- The timer and menu bar use a ring around a point for focus and a ripple for breaks. `scripts/icon.swift` renders the Cypress app icon at build time.
- Floats across Spaces without a Dock icon. The menu bar item shows the remaining time while a session runs and opens the same menu as the widget; it can be hidden in Settings.
- Default rhythm: 25 minute focus, 5 minute break, and a 15 minute break after four completed focus sessions. The session count before a long break is adjustable (2 to 8). Every session waits for play unless breaks or focus are set to start automatically.
- Durations, cycle count, auto-start, placement, the menu bar item, notifications, and the optional completion chime survive relaunch.

The timer accounts for elapsed time during sleep. Session counts and an active timer last for the current app launch; quitting starts a fresh rhythm. Local builds use an ad-hoc signature.

## Mac disk image

Run `./scripts/dmg.sh` from the repository root on macOS with Xcode and `uv` installed. It builds Still for the current architecture, packages `dist/Still.dmg` with an Applications shortcut, and verifies the image checksum. The app is ad-hoc signed for local testing. The website continues to offer the source ZIP.

Finder uses a 680 × 494 point window. Edit the icon positions in `scripts/dmg/settings.py`. The build generates the standard-resolution background from `scripts/dmg/background@2x.png` and includes both sizes.

### Developer ID release

Install your Developer ID Application certificate and private key in Keychain. Check with `security find-identity -v -p codesigning`. If there are multiple Developer ID Application certificates, set `STILL_SIGN_IDENTITY` to the desired certificate’s SHA-1 hash.

Set up a notarization profile once in Terminal. Substitute your Apple ID and team ID and enter the app-specific password at the secure prompt. For an existing profile, set `STILL_NOTARY_PROFILE` to its name instead.

```sh
xcrun notarytool store-credentials Still --apple-id "you@example.com" --team-id "TEAM_ID"
```

Run `./scripts/dmg.sh --release` on macOS. It signs a clean app with the hardened runtime and a secure timestamp, signs the DMG, submits it to Apple, and waits for acceptance. It staples and validates the ticket and checks Gatekeeper before writing `dist/release/Still.dmg`. Distribute only that file after a successful build. A failed release leaves any previous release intact.

### Publishing

`./scripts/publish.sh` uploads `dist/release/Still.dmg` to the `still-downloads` R2 bucket (override with `STILL_R2_BUCKET`) as both `Still-<version>.dmg` and `Still.dmg`, reading the version from the app inside the image. Locally, run `npx wrangler login` once, then:

```sh
STILL_VERSION=1.2.0 ./scripts/dmg.sh --release && ./scripts/publish.sh
```

Pushing a tag such as `v1.2.0` runs `.github/workflows/release.yml`, which tests, builds the release DMG with the tag's version, and runs the same publish script.

Export the Developer ID Application certificate with its private key from Keychain Access as a `.p12`, then add the repository secrets:

```sh
base64 -i DeveloperID.p12 | gh secret set DEVELOPER_ID_P12
gh secret set DEVELOPER_ID_P12_PASSWORD
gh secret set APPLE_ID
gh secret set APPLE_TEAM_ID
gh secret set APPLE_APP_PASSWORD
gh secret set CLOUDFLARE_ACCOUNT_ID
gh secret set CLOUDFLARE_API_TOKEN   # R2 object read & write on the bucket
```

## Website

The landing page is a React and TypeScript app built with Vite in `web/`. The page components and timer logic live in `web/src/`. Use Node.js 22.12+, pnpm 10.34.3 and the `zip` command from a full checkout. Development and production builds package the Swift sources, tests and build scripts into the downloadable `Still.zip`. Building the site does not require Xcode.

```sh
cd web
pnpm install --frozen-lockfile
pnpm dev
```

Run `pnpm lint` to check formatting, lint with Biome and type-check, and `pnpm format` to apply Biome's fixes. Run `pnpm build` to type-check and bundle for production and `pnpm preview` to inspect it locally. Run `pnpm test` to build and check the site in an installed copy of Google Chrome.

For static hosting, run `cd web && pnpm install --frozen-lockfile && pnpm build` from the repository root and publish only `web/dist/`. The generated URLs work at the domain root or under a subdirectory.

## Checks

```sh
make check    # swift format lint, a warnings-as-errors build, tests, and the web lint
make format   # apply swift format in place
```

Formatting uses the `swift format` bundled with Xcode 16 and later, configured in `.swift-format`. `make app`, `make dmg`, `make release VERSION=1.2.0` and `make publish` wrap the scripts below.

Tests cover pause/resume, sleep recovery, break cadence, auto-start, adjustable cycles, skips, reset, physical edge placement, notch avoidance, secondary display origins, and rendering all four orientations. Set `STILL_SNAPSHOTS` to an existing directory to export layout images for idle and mid-session states; SwiftUI's ImageRenderer does not capture AppKit-backed controls such as the ellipsis menu or the settings form.

The restricted agent environment could compile, test, render, and verify the bundle signature, but Launch Services rejected opening the app bundle. Running the executable directly reached the event loop with system-service connection errors also reproduced by a minimal SwiftUI app. Interactive desktop behavior still needs verification by opening the bundle from Finder.
