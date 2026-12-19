# Still

A quiet Pomodoro timer for macOS 13+. Native SwiftUI + AppKit, no dependencies.

```sh
make app
open dist/Still.app
```

Move `dist/Still.app` to Applications to keep it.

## Features

- Attaches to a screen edge like a notch, on any display. Top placement avoids the camera housing on notched displays.
- A warm light around the edge shortens as time runs out. Breaks turn mint.
- After five seconds without the mouse it slides into the edge, leaving a slim progress tab. Hover to bring it back.
- Finished sessions bring it back out, show the phase in the menu bar, and can post a notification or play a chime.
- 25/5 minute focus and break, with a 15 minute break every 4 sessions (adjustable from 2 to 8). Optional auto-start.
- Optional menu bar item with the remaining time. No Dock icon; floats across Spaces.
- Handles sleep and respects Reduce Motion. Settings persist; the active timer and session count reset on quit.

## Development

```sh
make check    # lint, test, and web lint
make lint     # Swift format lint and warnings-as-errors build
make test     # Swift tests
make format   # apply swift format and Biome fixes
```

Formatting uses the `swift format` bundled with Xcode 16+. CI runs the same checks on pushes to `main` and on pull requests.

Set `STILL_SNAPSHOTS` to a directory to export layout images from the tests.

## Disk image

`make dmg` (needs Xcode and `uv`) builds a universal, ad-hoc signed `dist/Still.dmg`. Finder layout lives in `scripts/dmg/settings.py`.

### Signed release

1. Install a Developer ID Application certificate in Keychain. If you have several, set `STILL_SIGN_IDENTITY` to the SHA-1 of the one to use.
2. Store notarization credentials once, or set `STILL_NOTARY_PROFILE` to an existing profile:

   ```sh
   xcrun notarytool store-credentials Still --apple-id "you@example.com" --team-id "TEAM_ID"
   ```

3. Build, notarize, and publish a GitHub release (needs `gh auth login`):

   ```sh
   make release VERSION=1.2.0 && make publish
   ```

The release build signs, notarizes, staples, and checks Gatekeeper, then writes `dist/release/Still.dmg`. A failed build leaves the previous release in place. Publishing tags the current commit `v<version>`, pushes the tag, and creates a GitHub release with `Still.dmg` attached. The website links to the latest release's `Still.dmg`.

### Mac App Store

1. Install Apple Distribution and Mac Installer Distribution certificates (Xcode → Settings → Accounts → Manage Certificates).
2. The provisioning profile is `scripts/Still.provisionprofile`. Replace it when it expires (December 2027) or the distribution certificate changes, or set `STILL_PROFILE` to use another.
3. Build the sandboxed, signed `dist/Still.pkg`, then upload it with Transporter:

   ```sh
   make appstore VERSION=1.2.0 BUILD=1
   ```

Increase `BUILD` for every upload, even when the version is unchanged.

## Website

The landing page in `web/` is React + TypeScript + Vite. It needs Node.js 24 and pnpm, but not Xcode.

```sh
cd web
pnpm install --frozen-lockfile
pnpm dev      # local server
pnpm lint     # Biome + tsc
pnpm test     # production build, checked in Google Chrome
pnpm build    # deploy web/dist/ to a domain root, serving index.html for unknown paths
```

## License

MIT. See [LICENSE](LICENSE).
