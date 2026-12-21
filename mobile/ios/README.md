# Playground for iOS

Lives in `mobile/ios` of the playground repo. Run `xcodegen generate` from this folder.

A native SwiftUI catalogue of the games and tools in
[YVJ's Playground](https://iamyvj.github.io/playground/). It reads the playground's
`projects.json`, so new projects appear without an App Store update, and opens each one in a
WebKit view. Built and signed on GitHub Actions; no Mac needed.

- **Bundle ID:** `io.github.iamyvj.playground` · **iOS 17+** · iPhone and iPad
- **Catalogue:** search, Games / Tools / Favourites, tag filters, recently played, light and dark
- **Game screen:** one `WKWebView` limited to `iamyvj.github.io` (`WKAppBoundDomains`), so games
  that ship a service worker keep working offline. Links to other sites open in a Safari sheet.
  Snapwall opens in a Safari sheet too, because Google doesn't allow its sign-in in an embedded
  web view. No JavaScript bridge (App Review rule 4.7.2).
- **Report a problem:** opens the project's GitHub issues page (rule 4.7).
- **Age gate:** projects with `minAge` above 12 stay hidden until "Show games for older players"
  is turned on in Settings (rule 4.7.5).

## Layout

| Path | What it is |
|---|---|
| `project.yml` | XcodeGen spec. CI runs `xcodegen generate`; the `.xcodeproj` is not committed |
| `Playground/` | Swift sources and assets |
| `../../projects.json` | The playground's generated list, bundled into the app by `project.yml` |
| `fastlane/` | The `beta` lane: sign, build, upload to TestFlight |
| `.github/workflows/ios.yml` (repo root) | Simulator build when `mobile/ios` changes; TestFlight upload on demand |
| `docs/apple-app-site-association` | Universal links file for the portfolio repo's `.well-known/` |

## One-time setup (after the Apple Developer account exists)

1. In App Store Connect, create the app with bundle ID `io.github.iamyvj.playground`.
2. Users and Access > Integrations > App Store Connect API: create a key with the **App Manager**
   role and download the `.p8` (it downloads once).
3. Add the repository secrets `APPLE_TEAM_ID`, `ASC_KEY_ID`, `ASC_ISSUER_ID` and
   `ASC_KEY_P8_BASE64` (`base64 -i AuthKey_XXXX.p8`).
4. Actions > iOS app > Run workflow, tick **Upload to TestFlight**. The build appears in
   TestFlight after Apple processes it; install it on an iPhone with the TestFlight app.

## Universal links

Replace `TEAMID` in `docs/apple-app-site-association` with the Team ID, and commit the file,
with no extension, to `.well-known/` in the IamYVJ/iamyvj.github.io repo. Links to any project
then open in the app.

## Before App Review

- Test on a device: service workers offline, camera and microphone tools, tilt games, and the
  PeerJS multiplayer games.
- Check that projects loading frames from other sites (for example a captcha) still work;
  `WKAppBoundDomains` allows up to 10 domains if one needs adding.
- Review notes: say the app is a catalogue of the developer's own HTML5 mini games under rule
  4.7, that the index is the app's home screen, and that no account is needed.

## Status

Starter code, written without Xcode. The first CI run is its first compile, so expect to fix a
few build errors there.
