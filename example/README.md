# Check App Version — Flutter Example App

Interactive showcase demonstrating all features of the [`check_app_version`](https://pub.dev/packages/check_app_version) package across **Android, iOS, Web (WASM), macOS, Windows, and Linux**:

- **Zero-Backend Store Lookup (`CheckAppVersion.fromStores()`)**: Queries the Apple App Store and Google Play Store directly.
- **Declarative `UpdateGate` Wrapper**: Automatically checks for updates on startup and when resuming from the background (`checkOnResume: true`).
- **Material 3 & Adaptive Cupertino Dialogs (`adaptive: true`)**: Native iOS/macOS `CupertinoAlertDialog` and themed Material 3 `AlertDialog`.
- **Smart Snooze & Skip Version**: Built-in `"Remind me later"` (`snoozeDuration`) and `"Skip this version"` (`showSkipVersion: true`) support.
- **Modal Bottom Sheet, Full-Screen Blocking Page & Animated Top Overlay Banner**.

## Run the Example

```bash
cd example
flutter run
```
