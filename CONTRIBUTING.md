# 🤝 Contributing

Bugs, ideas and pull requests are welcome. For a big change, open an [issue](https://github.com/enzo-desimone/check_app_version/issues) first, so we can talk about it.

## 🗂 Where things are

| Folder                    | What is inside                                                    |
| ------------------------- | ----------------------------------------------------------------- |
| `lib/src/domain/`         | The rules: what a version is, and how two of them are compared    |
| `lib/src/data/`           | Where the rules come from: URL, asset, stores, and the cache      |
| `lib/src/presentation/`   | `UpdateGate` and the four notices                                 |
| `lib/src/check_app_version_facade.dart` | `CheckAppVersion`, which puts them together         |
| `test/`                   | The same folders, with the tests                                  |
| `example/`                | The ticket gate                                                   |

## ✅ Before a pull request

```bash
dart format .
flutter analyze
flutter test
```

Then the same in `example/`. If you fix a bug, add a test that fails without your fix. If you change what users see, update the guides in `doc/` and the [changelog](CHANGELOG.md).
