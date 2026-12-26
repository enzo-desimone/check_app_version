# 🎫 Check App Version

<p align="center">
  <img src="example/check-app-version.webp" alt="Check App Version, for Android, iOS, macOS, Web, Windows and Linux: version 1.6.0 goes through, 1.5.2 goes through but should update soon, 1.4.2 must update first" width="820" />
</p>

<p align="center">
  <a href="https://pub.dev/packages/check_app_version"><img src="https://img.shields.io/pub/v/check_app_version?style=for-the-badge&logo=dart&color=06362A" alt="Pub Version" /></a>
  <a href="https://pub.dev/packages/check_app_version/score"><img src="https://img.shields.io/pub/points/check_app_version?style=for-the-badge&color=06362A" alt="Pub Points" /></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-333333?style=for-the-badge" alt="License" /></a>
</p>

Tell the users of your Flutter app that there is a **new version**, and stop the versions that are **too old**. The rules come from a small JSON file of yours, or straight from the **App Store** and **Google Play**.

```dart
UpdateGate(
  source: 'https://example.com/version.json', // or 'store'
  onOpenStore: openStore,
  child: const HomePage(),
)
```

- **🚦 Forced or gentle**: block the versions you no longer support, and only suggest the others.
- **🏪 No server needed**: it can read the latest version from the stores.
- **🎨 Four notices, ready to use**: dialog, sheet, page and banner, in the colors of your app. Or draw your own.
- **😴 Polite**: "Later" and "Skip this version" are remembered, and never apply to forced updates.
- **🛟 It never breaks your app**: if the check fails, nobody is stopped, and you know why.

---

## 📱 Supported Platforms

| Platform | From your JSON | From the store    |
| -------- | :------------: | ----------------- |
| Android  |       ✅       | ✅ Google Play    |
| iOS      |       ✅       | ✅ App Store      |
| macOS    |       ✅       | ✅ Mac App Store  |
| Windows  |       ✅       | —                 |
| Linux    |       ✅       | —                 |
| Web      | ✅ also WASM   | —                 |

---

## 🚀 Quick Start

### 1. Install

```bash
flutter pub add check_app_version
```

It requires Flutter 3.38.1 or later.

### 2. Publish your rules

Put a `version.json` file on any server, with the platforms you support:

```json
{
  "platforms": {
    "android": {
      "min_required_version": "1.5.0",
      "latest_version": "1.6.0",
      "force_update": true
    },
    "ios": {
      "min_required_version": "1.5.0",
      "latest_version": "1.6.0",
      "force_update": true
    }
  }
}
```

With this file, on Android and iOS:

| Installed version | What happens                                             |
| ----------------- | -------------------------------------------------------- |
| 1.6.0 or later    | ✅ Nothing                                               |
| From 1.5.0        | 💬 A notice, that the user can close                     |
| Before 1.5.0      | ⛔ A notice that stays there, because of `force_update` |

Build numbers work too. **📖 [The version.json guide](doc/version-json.md)** has every field, and how versions are compared.

### 3. Add the gate

Wrap your home page. The check runs when the app starts, and every time the user comes back to it:

```dart
import 'package:check_app_version/check_app_version.dart';

MaterialApp(
  home: UpdateGate(
    source: 'https://example.com/version.json',
    snoozeDuration: const Duration(days: 3), // After "Later".
    showSkipVersion: true,
    onOpenStore: openStore,
    child: const HomePage(),
  ),
)
```

### 4. Open the store

Where to send the user is up to you. For example, with [url_launcher](https://pub.dev/packages/url_launcher):

```dart
Future<void> openStore() => launchUrl(
  Uri.parse(
    defaultTargetPlatform == TargetPlatform.iOS
        ? 'https://apps.apple.com/app/id1234567890'
        : 'https://play.google.com/store/apps/details?id=com.example.myapp',
  ),
  mode: LaunchMode.externalApplication,
);
```

---

## 🏪 Without a Server

Use `'store'` as the source of the gate, or call `fromStores()`:

```dart
final decision = await CheckAppVersion.fromStores();
```

It finds your app by its bundle ID or package name, in the store of the user's country.

> [!WARNING]
> The stores only know the latest version, so there is no "too old". `fromStores(forceUpdate: true)` makes every update mandatory, but a store can show a version before everyone can download it: for forced updates, prefer a JSON file.

Google Play has no public API, so its version is read from the page of the app. **📖 [The guide to the checks](doc/checking.md#from-the-stores)** explains what this means.

---

## 🎨 The Notices

<p align="center">
  <img src="doc/notices.webp" alt="The same update shown as a dialog, as a sheet, as a page and as a banner" width="820" />
</p>

| Style                             | Best for                                                      |
| --------------------------------- | ------------------------------------------------------------- |
| `UpdatePresentationStyle.dialog`  | Any update. With `adaptive: true`, it is native on iOS and macOS |
| `UpdatePresentationStyle.modal`   | Optional updates: it slides up from the bottom                |
| `UpdatePresentationStyle.page`    | Mandatory updates: it covers the whole app                    |
| `UpdatePresentationStyle.overlay` | Optional updates: a banner at the top, that interrupts nobody |

They follow the theme of your app, and every text can be changed or translated. **📖 [The guide to the notices](doc/notices.md)** also explains how to show them by hand, and how to remember "Later" after a restart.

---

## 🛠 Your Own Notice

Ask for the decision, and do what you want with it:

```dart
final decision = await CheckAppVersion.get('https://example.com/version.json');

if (decision.isForceUpdate) {
  showMyBlockingScreen(decision.requiredMinVersion);
} else if (decision.shouldUpdate) {
  showMyBanner(decision.latestVersion);
}
```

`decision.reason` says why: `upToDate`, `belowLatest`, `belowMinimum`, `snoozed`, `skippedVersion`, `networkError`, `parseError` or `platformUnsupported`.

---

## 📖 Guides

| Guide                                      | What is inside                                                |
| ------------------------------------------ | ------------------------------------------------------------- |
| [version.json](doc/version-json.md)        | All the fields, a complete file, and how versions are compared |
| [The notices](doc/notices.md)              | Texts, options, "Later" and "Skip", also after a restart      |
| [The checks](doc/checking.md)              | Sources, stores, cache, reasons, tests, web                   |
| [Migration](doc/migration.md)              | From 2.x, and from 3.0 or 3.1                                 |

Every class and option is in the [API reference](https://pub.dev/documentation/check_app_version/latest/).

---

## 🩺 Troubleshooting

**The new version is out, but there is no notice.** Results stay in memory for 10 minutes: to ask again, call `CheckAppVersion.clearCache()`. Then check `decision.reason`: the user may have pressed "Later" or "Skip this version".

**The version is too old, but users can close the notice.** A forced update needs both things: a version below `min_required_version`, and `"force_update": true` for that platform.

**The reason is `platformUnsupported`.** The current platform is not under `platforms` in the file. With the stores, the app is not available in that country: pass `countryCode`.

**On the web, the reason is `networkError`.** The installed version is in the `version.json` that `flutter build web` creates next to `index.html`: your server must send it. If your rules are on another domain, that server must also allow [CORS](https://developer.mozilla.org/docs/Web/HTTP/CORS).

**I cannot see what goes wrong.** Pass `policy: const UpdatePolicy(debugMode: true)`: every check writes to the log, which you can read in DevTools or in your IDE.

---

## 📟 Example App

The [example](example) is a ticket gate. Turn the wheels to change the rules, and see who gets through.

---

## 👤 Author & License

<a href="https://vdes.it">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://vdes.it/logo-dark.svg">
    <img src="https://vdes.it/logo-social.png" alt="VDES - Vincenzo De Simone" width="140">
  </picture>
</a>

Made and maintained by [Vincenzo De Simone (VDES)](https://vdes.it), who builds custom software, apps, e-commerce and automation for professionals and companies.

**Work with me**: [work@vdes.it](mailto:work@vdes.it) · [vdes.it](https://vdes.it) · [GitHub](https://github.com/enzo-desimone) · [LinkedIn](https://www.linkedin.com/in/enzo-desimone/) · [more Flutter packages](https://pub.dev/publishers/vdes.it/packages)

Contributions are welcome: start from the [contributing guide](CONTRIBUTING.md). Released under the [MIT License](LICENSE).
