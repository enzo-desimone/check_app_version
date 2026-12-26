# 🔄 Migration

[From 2.x](#-from-2x): the file, the dialogs and their options have changed. [From 3.0 or 3.1](#-from-30-or-31): there is little to do.

---

## 📦 From 2.x

Version 3 has separate rules for every platform, and separates the check from the notice. It requires Flutter 3.38.1 or later.

### 1. The file

The rules used to be the same for all the platforms. Now each one has its own, under `platforms`:

| In 2.x                                   | In 3.x, for every platform                                 |
| ---------------------------------------- | ---------------------------------------------------------- |
| `new_app_version`                        | `latest_version`, such as `"1.6.0"`                        |
| `new_app_code`                           | `latest_build`, a number such as `40`                      |
| `ios_app_id`                             | `app_store_id`, under `ios`                                |
| `android_package`, `ios_package`, …      | A block for every platform: `android`, `ios`, `windows`, … |
| `app_name`                               | Not needed                                                 |
| —                                        | `min_required_version`, `min_required_build`, `force_update` |

Users who have not updated yet still need the old fields. **Keep them in the same file**, next to the new ones: each version of the package only reads its own.

```json
{
  "app_name": "My App",
  "new_app_version": "1.6.0",
  "new_app_code": "40",
  "android_package": "com.example.myapp",
  "ios_package": "com.example.myapp",
  "ios_app_id": "1234567890",
  "platforms": {
    "android": {
      "latest_version": "1.6.0",
      "latest_build": 40
    },
    "ios": {
      "app_store_id": "1234567890",
      "latest_version": "1.6.0",
      "latest_build": 40
    }
  }
}
```

Three things work differently:

- **Mandatory updates are in the file.** In 2.x you hid the "Later" button. Now set `min_required_version` and `"force_update": true`.
- **Package names are not compared.** If different apps share a file, give each one its own.
- **`file://` addresses are not supported.** Read the file yourself, and pass its content as the source.

All the fields are in [the version.json guide](version-json.md).

### 2. The import

There is only one:

```dart
import 'package:check_app_version/check_app_version.dart';
```

### 3. The dialogs

| In 2.x                                       | In 3.x                                              |
| -------------------------------------------- | --------------------------------------------------- |
| `AppVersionDialog`                           | `UpdateGate`, or `CheckAppVersion.showUpdateDialog()` |
| `AppVersionCustomDialog`                     | `CheckAppVersion.get()`, then your dialog           |
| `AppVersionOverlayDialog`                    | `UpdateOverlay`, or `get()`, then your overlay      |
| `CheckAppVersion.instance.appFile` (`Cav`)   | The `UpdateDecision` that `get()` gives you         |
| The `bool` of `show()`                       | `decision.shouldUpdate`                             |

**`AppVersionDialog`**, before:

```dart
AppVersionDialog(
  context: context,
  jsonUrl: 'https://example.com/version.json',
  title: 'New version',
  onPressConfirm: () {
    Navigator.pop(context);
    openStore();
  },
).show();
```

Now:

```dart
final decision = await CheckAppVersion.get('https://example.com/version.json');

if (decision.shouldUpdate && context.mounted) {
  await CheckAppVersion.showUpdateDialog(
    context,
    decision: decision,
    title: 'New version',
    adaptive: true,
    onOpenStore: openStore,
  );
}
```

> [!WARNING]
> Remove `Navigator.pop()` from your callbacks. The notice now closes by itself, so it would close the page below.

If you called it when the app starts, [`UpdateGate`](../README.md#3-add-the-gate) does everything for you.

**`AppVersionCustomDialog`** becomes a dialog of yours:

```dart
final decision = await CheckAppVersion.get('https://example.com/version.json');

if (decision.shouldUpdate && context.mounted) {
  await showDialog<void>(
    context: context,
    barrierDismissible: !decision.isForceUpdate,
    builder: (context) => MyUpdateDialog(version: decision.latestVersion),
  );
}
```

**`AppVersionOverlayDialog`** becomes the [banner](notices.md#banner), or an `OverlayEntry` of yours, in the same way.

### 4. The options

| In 2.x                                                 | In 3.x                                                          |
| ------------------------------------------------------ | --------------------------------------------------------------- |
| `jsonUrl`                                              | The source: the first argument of `get()`                       |
| `onPressConfirm`                                       | `onOpenStore`, now required                                     |
| `onPressDecline`                                       | `onLater`                                                       |
| `title`, `body`                                        | `title`, `message`                                              |
| `updateButtonText`, `laterButtonText`                  | `updateLabel`, `laterLabel`                                     |
| `cupertinoDialog`, on by default                       | `adaptive`, off by default                                      |
| `laterButtonEnable`, `barrierDismissible`, `onWillPop` | `force_update` in the file: mandatory notices cannot be closed  |
| `showWeb: false`                                       | Leave `web` out of the file                                     |
| Colors and corners: `backgroundColor`, `dialogRadius`, … | The `Theme` of your app: `dialogTheme`, `filledButtonTheme`, `textButtonTheme` |

---

## 🎫 From 3.0 or 3.1

The file is the same. Check these points, if you use them:

| What                             | What changed in 3.2                                                                            | What to do                                              |
| -------------------------------- | ---------------------------------------------------------------------------------------------- | ------------------------------------------------------- |
| `onLater`                        | The notice closes before the call. Before, you had to close it                                 | Remove `Navigator.pop()`                                |
| Closing without a button         | Tapping outside, going back or swiping counts as "Later"                                       | Nothing: `onLater` and `snoozeDuration` now apply here too |
| Mandatory notices                | They stay open after "Update", also with `popAfterPressed: true`                               | Nothing                                                 |
| `UpdateReason.cached`            | Deprecated: the reason is always the real one                                                  | Use `decision.isCached`                                 |
| `CheckAppVersion.invalidateCache()` | It takes the source, the same as `get()`                                                    | Pass the URL, or `'store'`                              |
| `fromStores()`                   | It looks in the store of the device's country, instead of the US one                           | For the old behavior, pass `countryCode: 'us'`          |
| `customChecker` of `UpdateGate`  | "Later" and "Skip" also apply to its answers                                                   | To ignore them, use `UpdatePolicy(respectSnooze: false)` |

Every other change is in the [changelog](../CHANGELOG.md).
