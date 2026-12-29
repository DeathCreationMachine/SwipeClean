# Swipe Clean

Native iOS photo-library declutter app. Working display name: **Swipe Clean**. Bundle ID: `com.khalidsaif.swipeclean`.

Photos stay on the iPhone. There is no account and no photo upload.

## Build without a Mac

This repo uses XcodeGen. GitHub Actions macOS runners generate the Xcode project, build, and run unit tests.

```bash
# On a Mac, if you have one:
brew install xcodegen
xcodegen generate
open SwipeClean.xcodeproj
```

CI runs on pull requests, on `workflow_dispatch`, and on pushes to `main` whose commit message contains `[ci]`.

TestFlight is manual: Actions → TestFlight. Required secrets:

- `ASC_KEY_ID`
- `ASC_ISSUER_ID`
- `ASC_KEY_P8`
- `APPLE_TEAM_ID`
- `DIST_P12_B64`
- `DIST_P12_PASSWORD`
- `PROFILES_TGZ_B64`

The App Store profile must be named `swipeclean AppStore CI`.

## Placeholders before release

- `SwipeClean/Info.plist` key `RC_API_KEY` is `YOUR_REVENUECAT_PUBLIC_API_KEY`. Replace it with the RevenueCat public Apple SDK key (`appl_…`).
- Create RevenueCat products and the `pro` entitlement for:
  - `com.khalidsaif.swipeclean.pro.weekly`
  - `com.khalidsaif.swipeclean.pro.yearly`
  - `com.khalidsaif.swipeclean.pro.lifetime`
- GitHub Pages: `docs/privacy.html`, `docs/support.html`, `docs/terms.html`.

## Demo mode

Launch with the `-demo` argument to fill a sample library for screenshots and App Review. Demo deletes stay inside the sample library.

## Support

`squidsaifsupport@gmail.com`

© SQUiDSAiF
