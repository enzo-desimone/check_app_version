# 🎨 The notices

`UpdateGate` shows them for you. This guide explains their options, and how to show them when you decide, for example from a settings page.

[Dialog](#dialog) · [Sheet](#sheet) · [Page](#page) · [Banner](#banner) · [Later and Skip](#-later-and-skip) · [After a restart](#-after-a-restart)

---

## 🪟 Showing a notice

First ask for the decision, then show it:

```dart
final decision = await CheckAppVersion.get('https://example.com/version.json');

if (decision.shouldUpdate && context.mounted) {
  await CheckAppVersion.showUpdateDialog(
    context,
    decision: decision,
    onOpenStore: openStore,
  );
}
```

Two things are true for every notice:

- **Mandatory updates stay there.** There is no "Later", going back does nothing, and the notice is still open after the user presses "Update".
- **Optional updates close.** A dialog, a sheet or a page closes before `onOpenStore` is called. To keep it open, pass `popAfterPressed: false`.

### Dialog

```dart
CheckAppVersion.showUpdateDialog(
  context,
  decision: decision,
  onOpenStore: openStore,
  adaptive: true, // A native dialog on iOS and macOS.
  title: 'There is a new version',
  message: 'It is faster, and it fixes the map.',
  updateLabel: 'Update',
  laterLabel: 'Not now',
  onLater: () => debugPrint('Not now'),
);
```

Tapping outside, or going back, is the same as pressing "Later".

### Sheet

```dart
CheckAppVersion.showUpdateModal(
  context,
  decision: decision,
  onOpenStore: openStore,
  title: 'There is a new version',
);
```

It has the same options as the dialog, except for `adaptive`. Swiping it down is the same as pressing "Later".

### Page

```dart
CheckAppVersion.showUpdatePage<void>(
  context,
  decision: decision,
  onOpenStore: openStore,
  title: 'This version has retired',
  icon: Icons.system_update_rounded,
);
```

It is made for mandatory updates: it has no "Later" and no "Skip". Users can leave it by going back, if the update is optional.

> [!NOTE]
> The default title of the sheet and of the page is "Update Required". For optional updates, pass a `title`.

### Banner

`UpdateOverlay` is a widget. Put it in a `Stack`, above your page:

```dart
Stack(
  children: [
    const HomePage(),
    if (showBanner)
      Positioned(
        top: 0,
        left: 0,
        right: 0,
        child: UpdateOverlay(
          decision: decision,
          onOpenStore: openStore,
          onDismiss: () => setState(() => showBanner = false),
          snoozeDuration: const Duration(days: 3),
        ),
      ),
  ],
)
```

---

## 🖌 Colors and texts

The notices follow the `Theme` of your app: `colorScheme`, `dialogTheme`, `bottomSheetTheme` and the themes of the buttons.

The default texts are in English. To translate them, pass `title`, `message`, `updateLabel`, `laterLabel` and `skipLabel`, to `UpdateGate` too.

---

## 😴 Later and Skip

They only apply to optional updates: a mandatory one is always shown.

```dart
UpdateGate(
  source: 'https://example.com/version.json',
  snoozeDuration: const Duration(days: 3), // No notices for 3 days.
  showSkipVersion: true, // Adds "Skip this version".
  onOpenStore: openStore,
  child: const HomePage(),
)
```

The "Skip this version" button needs a `latest_version` in your rules. Without a `snoozeDuration`, "Later" only closes the notice. With your own notice, do the same by hand:

```dart
CheckAppVersion.snooze(const Duration(days: 3));
CheckAppVersion.skipVersion('1.6.0');

CheckAppVersion.isSnoozed; // true
CheckAppVersion.isVersionSkipped('1.6.0'); // true

CheckAppVersion.clearSnooze(); // Forgets both.
```

To get the real outcome anyway, for example for a "Check for updates" button, use `UpdatePolicy(respectSnooze: false)`.

---

## 💾 After a restart

"Later" and "Skip" are kept in memory. To remember them after a restart, save them with the storage you already use, such as [shared_preferences](https://pub.dev/packages/shared_preferences):

```dart
Future<void> rememberSnooze() async {
  final prefs = await SharedPreferences.getInstance();

  final until = prefs.getString('update_snoozed_until');
  CheckAppVersion.restoreSnooze(
    snoozedUntil: until == null ? null : DateTime.tryParse(until),
    skippedVersions: prefs.getStringList('update_skipped') ?? const [],
  );

  CheckAppVersion.snoozeChanges.addListener(() {
    final until = CheckAppVersion.snoozedUntil;
    if (until == null) {
      prefs.remove('update_snoozed_until');
    } else {
      prefs.setString('update_snoozed_until', until.toIso8601String());
    }
    prefs.setStringList(
      'update_skipped',
      CheckAppVersion.skippedVersions.toList(),
    );
  });
}
```

Call it in `main()`, before `runApp()`.
