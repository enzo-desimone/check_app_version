# 🎫 check_app_version example

A ticket gate. The ticket is the version of this app, and the wheels are the rules on your server: turn them, and see who gets through.

<p align="center">
  <img src="example.webp" alt="The example on a desktop, with the gate shut, and on a phone, with the gate open" width="820" />
</p>

---

## 🚀 Run it

You need Flutter 3.47 or later.

```bash
flutter run
```

There is nothing to set up: the rules are in the app, instead of on a server. It runs on Android, iOS, macOS, Windows, Linux and the web, in every window size.

---

## 🎟 What to try

1. Go through the gate. This app is version 1.4.2, and the oldest allowed is 1.5.0: the notice cannot be closed.
2. Turn off **Stop the versions that are too old**. The same update is now optional.
3. Press **Later**, or **Skip this version**, and go through again: there is no notice.
4. Set both versions to 1.4.2. There is nothing to say.
5. Choose another notice: dialog, sheet, page or banner.

Below the gate there is the code to copy, always up to date with your choices.

The holes are not random: every outcome has its own, like the punches of real ticket inspectors.

---

## 🗂 Where to look

| File                                             | What it shows                                                    |
| ------------------------------------------------ | ---------------------------------------------------------------- |
| [`lib/main.dart`](lib/main.dart)                 | The check, and the four notices                                  |
| [`lib/src/gate_view.dart`](lib/src/gate_view.dart) | What every reason means, and a screen that adapts to every size |
| [`lib/src/gate_theme.dart`](lib/src/gate_theme.dart) | How to give the notices the style of your app                |
| [`test/widget_test.dart`](test/widget_test.dart) | How to choose the installed version in your tests                |
| [`version.json`](version.json)                   | A complete file, with all the platforms                          |
