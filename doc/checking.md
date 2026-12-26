# 🔎 The checks

`CheckAppVersion.get()` and `CheckAppVersion.fromStores()` compare the installed version with your rules, and answer with an `UpdateDecision`. They never throw.

[Sources](#-sources) · [From the stores](#from-the-stores) · [The decision](#-the-decision) · [Cache and options](#-cache-and-options) · [The gate](#-the-gate) · [Tests](#-tests) · [Web](#-web)

---

## 📥 Sources

`get()`, and the `source` of `UpdateGate`, accept:

| Source                   | Example                              |
| ------------------------ | ------------------------------------ |
| A URL                    | `'https://example.com/version.json'` |
| An asset of your app     | `'assets/version.json'`              |
| The JSON itself          | `'{"platforms": {...}}'`             |
| The store of the device  | `'store'`                            |

The JSON itself is handy when it comes from somewhere else, such as Firebase Remote Config.

### From the stores

```dart
final decision = await CheckAppVersion.fromStores(
  countryCode: 'it', // By default, the country of the device, or 'us'.
  appStoreId: '1234567890', // Optional: finds the app faster.
);
```

- **The country matters.** If the app is not available there, the reason is `platformUnsupported`.
- **Be careful with `forceUpdate: true`.** A store shows a new version before everyone can download it, for example during a staged rollout. Some users would be stopped by an update that they cannot install yet.
- **Google Play has no public API.** The version is read from the page of the app. If Google changes it, the reason is `parseError`, never a wrong version.
- **Android, iOS and macOS only.** For Windows, Linux and the web, use a JSON file.

If the name of the app in the store is different, pass `bundleId` or `packageName`.

---

## 🎟 The decision

| Property                                  | What it says                                         |
| ----------------------------------------- | ---------------------------------------------------- |
| `shouldUpdate`                            | There is an update to show, mandatory or not         |
| `isForceUpdate`                           | The update is mandatory                              |
| `reason`                                  | Why: see below                                       |
| `installedVersion`, `installedBuild`      | What the user has. Empty and `0` if the check failed |
| `requiredMinVersion`, `requiredMinBuild`  | The minimum, from your rules                         |
| `latestVersion`, `latestBuild`            | The latest, from your rules or from the store        |
| `appStoreId`, `productId`                 | The identifiers for your links to the stores         |
| `isCached`                                | The answer comes from the memory                     |

| Reason                | What happened                                             |
| --------------------- | --------------------------------------------------------- |
| `upToDate`            | Nothing to do                                             |
| `belowLatest`         | There is a newer version                                  |
| `belowMinimum`        | The installed version is too old                          |
| `snoozed`             | There is an update, but the user pressed "Later"          |
| `skippedVersion`      | There is an update, but the user skipped that version     |
| `networkError`        | The file, or the installed version, could not be read     |
| `parseError`          | The answer is not what it should be                       |
| `platformUnsupported` | There are no rules for this platform                      |

With the last three, `shouldUpdate` is `false`: a server that is down does not stop your users.

---

## ⏱ Cache and options

Answers stay in memory for 10 minutes, except for failures. If the same source is asked twice at the same time, there is only one request.

```dart
final decision = await CheckAppVersion.get(
  'https://example.com/version.json',
  policy: const UpdatePolicy(
    cacheTtl: Duration(minutes: 30),
    httpTimeout: Duration(seconds: 4), // By default, 5 seconds.
    forceRefresh: true, // Asks again, even if there is an answer in memory.
    respectSnooze: false, // Ignores "Later" and "Skip".
    debugMode: true, // Writes every step to the log, in DevTools.
    platform: SupportedPlatform.android, // Uses the rules of another platform.
  ),
);
```

To forget the answers:

```dart
CheckAppVersion.clearCache(); // All of them.
CheckAppVersion.invalidateCache('https://example.com/version.json');
CheckAppVersion.invalidateCache('store'); // All the ones from the stores.
```

---

## 🚧 The gate

`UpdateGate` runs one check at a time, and shows one notice at a time. It must be below `MaterialApp`, for instance as its `home`: the notices need a `Navigator`.

| Option                       | What it does                                                         |
| ---------------------------- | -------------------------------------------------------------------- |
| `checkOnResume`              | Checks again when the user comes back to the app. By default, `true` |
| `onDecision`                 | Called after every check, for example for your analytics             |
| `onLater`, `onSkipVersion`   | Called when the user presses the button                              |
| `customChecker`              | Replaces the check with yours. "Later" and "Skip" still apply        |
| `policy`                     | The options above                                                    |

The options of the notices are in [their guide](notices.md).

---

## 🧪 Tests

Set the installed version, and give the rules as text:

```dart
import 'package:check_app_version/check_app_version.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';

void main() {
  setUp(() {
    PackageInfo.setMockInitialValues(
      appName: 'My App',
      packageName: 'com.example.myapp',
      version: '1.4.2',
      buildNumber: '42',
      buildSignature: '',
    );
    CheckAppVersion.clearCache();
    CheckAppVersion.clearSnooze();
  });

  testWidgets('stops version 1.4.2', (tester) async {
    final decision = await CheckAppVersion.get(
      '{"platforms": {"android": '
      '{"min_required_version": "1.5.0", "force_update": true}}}',
    );
    expect(decision.isForceUpdate, isTrue);
  });
}
```

`get()` and `fromStores()` also accept an `httpClient`, such as the `MockClient` of the `http` package. To test a page with the gate, use `customChecker`.

---

## 🌐 Web

The installed version is in the `version.json` that `flutter build web` creates next to `index.html`. It works with nested routes and in a subfolder too, because its address starts from the `<base href>` of the page.

- Your server must send that file. If it cannot be read, the reason is `networkError`.
- Do not replace it with your rules: give them another name, or another folder.
- The package also works with `flutter build web --wasm`.
