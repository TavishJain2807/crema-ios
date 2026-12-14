# Crema for iOS

Native SwiftUI coffee & espresso journal companion to `https://coffee.tavishj.site` (no WebView / WebKit wrappers).

## Features
- Native **Journal Dashboard** with streak metrics & 14-day Swift `Charts` pull bar graph
- Precision **Brew Timer** (`Ristretto`, `Single`, `Double`, `Lungo`), live ratio & flow telemetry, and native **Dial-In Coach**
- Bean Cellar with remaining gram / shot countdowns and days-off-roast badges
- Searchable History, tasting balance bars, camera & photo library uploads, Brew Again prefill
- Apple **Shortcuts / NFC deep-link** URL scheme (`crema://log`, `crema://log?timer=1`, `crema://log?bean=<id>`, `crema://cafe`)
- Keychain Bearer sessions, Google OAuth (`ASWebAuthenticationSession`), Home Assistant read-only token management, and SideStore OTA updates (`https://coffee.tavishj.site/downloads/altstore.json`)

## Building
Generated via [XcodeGen](https://github.com/yonaskolb/XcodeGen) and built unsigned in GitHub Actions (`.github/workflows/build-ipa.yml`) for SideStore / Sideloadly.
