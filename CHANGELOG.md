# Changelog

## 3.2.1

No changes to the code of the package.

- **New documentation**: a shorter README, and separate guides for [the file](doc/version-json.md), [the notices](doc/notices.md), [the checks](doc/checking.md) and [the migration](doc/migration.md) from 2.x, 3.0 and 3.1.
- **New example**: a ticket gate, where you choose the rules and see who gets through. It runs on all six platforms.

## 3.2.0

### Fixes

- **Mandatory updates can no longer be bypassed**: tapping "Update" no longer closes a force-update dialog, modal or page (`popAfterPressed` is ignored for `isForceUpdate == true`).
- **Version comparison**: suffixes no longer zero the last segment. `1.2.3-beta`, `1.2.3+4` and `v1.2.3` now compare equal to `1.2.3` (previously `1.2.0`).
- **Non-numeric build numbers** (e.g. iOS `CFBundleVersion` `3.0.0.7`) no longer count as build `0`, which forced every user to update; build checks are skipped instead.
- **Lenient JSON parsing**: a numeric `app_store_id`, quoted numbers or `"true"` no longer turn the whole check into `parseError` (which silently disabled force updates), and a malformed block of one platform no longer breaks the others.
- **"Later" with `onLater`** now closes the dialog/modal, then calls the callback. Dismissing a soft prompt (tap outside, back, swipe) counts as "Later": the snooze is applied and `onLater` is called.
- **`UpdateGate`**: a resume during a running check no longer stacks two prompts; the overlay style no longer rebuilds the wrapped child from scratch; `customChecker` results now respect snooze/skip, and a throwing `customChecker` is reported as `networkError`.
- **Cached decisions keep their real reason** (e.g. `belowMinimum`); use the new `UpdateDecision.isCached` flag. `UpdateReason.cached` is deprecated and no longer returned.
- **`UpdatePage`** shows a "new version available" text for soft updates instead of "no longer supported… version 0.0.0", and default texts never show `v0.0.0` for build-only minimums.
- **Web**: `version.json` is resolved against `<base href>` (nested routes with path URL strategy and sub-folder deployments now work). If it can't be read the check returns `networkError` instead of comparing against `0.0.0`.
- URLs with surrounding whitespace are recognized as HTTP sources; JSON responses are always decoded as UTF-8; `VersionInfo` equal objects now have equal hash codes.

### Features

- `CheckAppVersion.get(..., httpClient:)` for testing HTTP sources.
- `fromStores()` `countryCode` now defaults to the device locale's country (falling back to `us`).
- Concurrent checks of the same source share a single request; failed checks are never cached.
- `CheckAppVersion.invalidateCache(source)` now takes the source passed to `get` (or `'store'`).
- Snooze persistence hooks: `snoozedUntil`, `skippedVersions`, `restoreSnooze()` and `snoozeChanges`.
- `VersionCheckHttpException` (with `statusCode`) is now exported.
- Modal and page content scroll when it doesn't fit (landscape, large fonts).

### Internal

- `CheckAppVersion` moved to `lib/src/check_app_version_facade.dart`; check, cache and error handling are shared by `get` and `fromStores`, and dialog/modal button logic lives in one place.
- Removed unused `VersionCheckController` and `GetVersionInfo`; stricter analyzer settings; 97 tests.

## 3.1.1

- **Documentation & Example Showcase**: Updated the `example` app, `README.md`, and `pubspec.yaml` metadata (`documentation`) to showcase `CheckAppVersion.fromStores()`, `UpdateGate`, adaptive Cupertino dialogs, smart snooze, and platform feature matrix.

## 3.1.0

- **Zero-Backend Store Lookup**: Added `CheckAppVersion.fromStores()` and `'store'` source support to query Apple App Store (iOS/macOS) and Google Play Store (Android) directly.
- **Declarative `UpdateGate` Widget**: Added `UpdateGate` wrapper with `checkOnResume` lifecycle support and configurable presentation styles (`dialog`, `modal`, `page`, `overlay`).
- **Smart Snooze & Skip Version**: Added `snooze()`, `skipVersion()`, `snoozeDuration`, and `showSkipVersion` to suppress non-mandatory update prompts temporarily or per release.
- **Adaptive Native Dialogs**: Added `adaptive: true` to `showUpdateDialog` to automatically render `CupertinoAlertDialog` on iOS/macOS and Material 3 on other platforms.
- **Full Web & WASM Compatibility**: Isolated native `package_info_plus` imports behind conditional `dart.library.js_interop` imports to eliminate `dart:io` transitive imports on Web/WASM runtimes.
- **Dependencies**: Upgraded `package_info_plus` to `^10.2.2`.

## 3.0.2

- **Documentation & Showcase**: Added package screenshot metadata in `pubspec.yaml` for pub.dev preview.

## 3.0.1

- **Dependency Updates**: Upgraded `package_info_plus` to `^10.2.1`.
- **Environment & Linting**:
  - Updated minimum Flutter SDK constraint to `>=3.38.1` and Dart SDK to `>=3.10.0 <4.0.0`.
  - Migrated example project dev dependencies to `flutter_lints` `^6.0.0`.
- **Assets & Documentation**:
  - Updated `example.json` to demonstrate the platform-nested JSON configuration schema across all supported platforms.
- **Packaging & Cleanup**:
  - Enhanced `.pubignore` and `.gitignore` rules to keep the published package clean.

## 3.0.0

- **Clean Architecture Migration**: Re-architected the package into logical layers (`data`, `domain`, `presentation`) for enhanced modularity, clean boundaries, and complete testability (44 unit/integration tests).
- **Unified & Intelligent Entrypoint**: Introduced `CheckAppVersion.get()` which dynamically handles both remote HTTP API endpoints and raw local JSON strings.
- **Granular Platform-Specific Schema**: Upgraded from flat JSON config keys to platform-specific nodes. Different platforms can now have distinct bundle IDs, minimum version thresholds (`min_required_version` / `min_required_build`), and independent `force_update` requirements.
- **In-Memory Caching**: Added intelligent result caching with a default 10-minute TTL, configurable or bypassable using `UpdatePolicy`.
- **Modern Material 3 Presentations**: Included beautiful built-in UI components (Dialog, Modal Bottom Sheet, Full-Screen blocking page, and Overlay banner) that automatically adapt to light/dark themes.
- **Improved SDK Compatibility**: Fixed compile errors on Flutter versions below 3.22 by using retro-compatible color opacity APIs.
- **Robust Crash-Prevention**: Broadened exception handling to catch both `Exception` and `Error` types (e.g., `TypeError` from malformed JSON and `FlutterError` from missing local assets) returning clean error decisions instead of crashing.
- **Automatic Dialog Dismissal (`popAfterPressed`)**: Implemented a new `popAfterPressed` parameter (defaults to `true`) across all UI helpers to automatically dismiss dialogs and modals upon tapping update.

## 2.1.0

- Updated `http` and package.

## 2.0.2

- Updated `http` and package.

## 2.0.1

- Huge thanks [huanguan1978](https://github.com/huanguan1978)
  and [CabelloIsaac](https://github.com/CabelloIsaac) for this
  fork [#7](https://github.com/enzo-desimone/check_app_version/pull/7)
  and [#6](https://github.com/enzo-desimone/check_app_version/pull/6).
- Updated `http` and `package_info_plus` packages.
- Updated documentation.

## 2.0.0

- Huge thanks [huanguan1978](https://github.com/huanguan1978) for this
  fork [#3](https://github.com/enzo-desimone/check_app_version/pull/3).
- Updated `http` and `package_info_plus` packages
  by [huanguan1978](https://github.com/huanguan1978).
- Added a new `AppVersionOverlayDialog` by [huanguan1978](https://github.com/huanguan1978).
- Refactored APIs for improved `readability`, `relationships`, and `documentation`.
- Replaced `ShowCustomDialog` and `ShowDialog` with `AppVersionCustomDialog` and `AppVersionDialog`.
- Improved code by removing redundant parts.
- Optimized parsing algorithms.

## 1.0.1

- Update package
- Add new ShowCustomDialog for custom dialog
- Update Example
- Update documentation

## 1.0.0+1

- Fix Null Pointer cupertinoDialog
- Fix screenshot documentation

## 1.0.0

- Add: Windows, MacOS, Linux, Web support
- Add new properties on Show Dialog
- Add new Confirm & Decline Button custom Function
- Update Json key
- Update project plugins
- Update example
- Increase null safety
- Clean code

## 0.6.0

- Update project plugins

## 0.5.0

- Fix cupertino Style
- Update example

## 0.4.0

- Add Auto Cupertino Style
- Bugs fixed

## 0.3.0

- Migrate to NULL SAFETY
- Bugs fixed

## 0.2.1

- General bug fixed
- Fix iOS bug
- New documentation

## 0.1.0

- Update http package

## 0.0.8

- Fix iOS bug

## 0.0.6

- Fix GUI bug

## 0.0.5

- Fix iOS platform

## 0.0.4

- Bug fix, add comment on widget properties

## 0.0.3

- Bug fix

## 0.0.2

- Bug fix

## 0.0.1

- Published plugin
