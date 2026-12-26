# 📄 The version.json file

The file says, for every platform, which versions can go on and which is the latest. You can publish it on any server that your app can reach: a CDN, a bucket, Firebase Hosting, a Gist, or an endpoint of yours.

Only write the platforms you support. On the others, the check answers `platformUnsupported`, and nobody is stopped.

---

## 🧾 Fields

| Field                  | Type      | Without it | What it does                                                               |
| ---------------------- | --------- | ---------- | -------------------------------------------------------------------------- |
| `min_required_version` | `String`  | `0.0.0`    | Older versions are too old                                                 |
| `min_required_build`   | `int`     | `0`        | Lower build numbers are too old                                            |
| `latest_version`       | `String`  | —          | Older versions get an optional update                                      |
| `latest_build`         | `int`     | —          | Lower build numbers get an optional update                                 |
| `force_update`         | `bool`    | `false`    | Makes the update mandatory for the versions that are too old               |
| `app_store_id`         | `String`  | —          | Given back as `decision.appStoreId`, for your link to the App Store        |
| `product_id`           | `String`  | —          | Given back as `decision.productId`, for your link to the Microsoft Store   |

`package_name`, `bundle_id`, `app_id` and `config_version` are there for you: they tell which app the file is about, and do not change the outcome.

---

## 📦 A complete file

The same file is in the example, as [`version.json`](../example/version.json).

```json
{
  "app_id": "com.example.myapp",
  "config_version": 1,
  "platforms": {
    "android": {
      "package_name": "com.example.myapp",
      "min_required_version": "1.5.0",
      "min_required_build": 36,
      "latest_version": "1.6.0",
      "latest_build": 40,
      "force_update": false
    },
    "ios": {
      "bundle_id": "com.example.myapp",
      "app_store_id": "1234567890",
      "min_required_version": "1.5.0",
      "min_required_build": 36,
      "latest_version": "1.6.0",
      "latest_build": 40,
      "force_update": false
    },
    "macos": {
      "bundle_id": "com.example.myapp.macos",
      "app_store_id": "1234567890",
      "min_required_version": "1.4.0",
      "min_required_build": 30,
      "latest_version": "1.5.0",
      "latest_build": 35,
      "force_update": false
    },
    "windows": {
      "package_name": "example",
      "product_id": "9NBLGGH4R315",
      "min_required_version": "1.0.0",
      "min_required_build": 2,
      "latest_version": "1.1.0",
      "latest_build": 5,
      "force_update": true
    },
    "linux": {
      "package_name": "example",
      "min_required_version": "1.3.0",
      "min_required_build": 25,
      "latest_version": "1.4.0",
      "latest_build": 28,
      "force_update": false
    },
    "web": {
      "package_name": "example",
      "min_required_version": "1.0.0",
      "min_required_build": 0,
      "latest_version": "1.0.0",
      "latest_build": 0,
      "force_update": false
    }
  }
}
```

---

## ⚖️ How versions are compared

The first rule that matches decides:

1. The installed version or build is below the **minimum**: `belowMinimum`. It is mandatory if `force_update` is `true`.
2. The installed version or build is below the **latest**: `belowLatest`, always optional.
3. Otherwise: `upToDate`.

Versions are compared number by number:

- `1.10.0` is newer than `1.9.0`, and `1.2` is the same as `1.2.0`.
- Only the numbers at the start count: `v1.2.3`, `1.2.3-beta.1` and `1.2.3+45` are all the same as `1.2.3`.
- If the installed build is not a number, such as `3.0.0.7` in the `CFBundleVersion` of an iOS app, only the versions are compared.

Small mistakes are forgiven: a numeric `app_store_id`, a build in quotes (`"36"`) and `"true"` all work. If the rules of one platform are wrong, the others still work.
