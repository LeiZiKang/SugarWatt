# Xcode Cloud Setup (SugarWatt)

All three apps (macOS, iOS, watchOS) build from the single `SugarWatt.xcodeproj` at the repository root. One shared hook, `ci_scripts/ci_post_clone.sh`, prepares every Xcode Cloud build.

## 1. Required Environment Variables

`Config/Local.xcconfig` is git-ignored, so set these in **Xcode → Integrate → Xcode Cloud → Manage Workflows → Environment** (or in App Store Connect):

| Name | Value | Secret? |
| --- | --- | --- |
| `KC_DEVELOPMENT_TEAM` | Your 10-character Apple Developer Team ID | Yes |
| `KC_BUNDLE_ID_PREFIX` | *(Optional, defaults to `io.github.leizikang`)* | No |

## 2. Creating a Workflow (One-Time)

1. Open `SugarWatt.xcodeproj` in Xcode.
2. Choose **Integrate → Xcode Cloud → Create Workflow…** and pick the app record.
3. Under **Archive**, choose the scheme:
   - `KangCharge`: macOS app + desktop widgets
   - `KangChargeiOS`: iOS app, which embeds the iOS widget, the Apple Watch app and its widget in one archive
4. Keep deployment preparation set to **App Store Connect** (enables TestFlight and App Store submission).
5. Under **Environment**, add `KC_DEVELOPMENT_TEAM` (marked **Secret**), then save and start a build.

## 3. What `ci_post_clone.sh` Does

1. **Generates `Config/Local.xcconfig`** with `CODE_SIGN_STYLE = Automatic` and `IOS_CODE_SIGN_STYLE = Automatic` before Xcode resolves signing.
2. **Sets `CURRENT_PROJECT_VERSION`** from Xcode Cloud's `CI_BUILD_NUMBER`, so frequent releases never collide on build numbers.
3. **Skips SPM macro and plugin fingerprint prompts** for unattended builds.
4. **Defines `APP_STORE` for macOS builds**, so the GitHub Releases update checker is compiled out per App Store Review Guideline 2.4.5.
5. **Runs `xcodegen generate`** when XcodeGen is available on the runner.
