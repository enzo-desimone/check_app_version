import 'dart:convert';

import 'package:flutter/foundation.dart';

/// Three numbers, one for each wheel.
typedef Version = List<int>;

/// What a server asks of the apps that are already installed.
final class Rules {
  const Rules({
    this.minimum = const [1, 5, 0],
    this.latest = const [1, 6, 0],
    this.blocksOlder = true,
  });

  final Version minimum;
  final Version latest;

  /// Whether the versions older than [minimum] are blocked, or only told.
  final bool blocksOlder;

  /// The latest version cannot be older than the oldest one allowed: moving
  /// one past the other takes both along.
  Rules withMinimum(Version minimum) => Rules(
    minimum: minimum,
    latest: _isOlder(latest, minimum) ? minimum : latest,
    blocksOlder: blocksOlder,
  );

  Rules withLatest(Version latest) => Rules(
    minimum: _isOlder(latest, minimum) ? latest : minimum,
    latest: latest,
    blocksOlder: blocksOlder,
  );

  Rules withBlocksOlder(bool blocksOlder) =>
      Rules(minimum: minimum, latest: latest, blocksOlder: blocksOlder);

  static bool _isOlder(Version a, Version b) {
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return a[i] < b[i];
    }
    return false;
  }

  /// The `version.json` with these rules, for the platform that runs the app.
  String toJson() => const JsonEncoder.withIndent('  ').convert({
    'platforms': {
      kIsWeb ? 'web' : defaultTargetPlatform.name.toLowerCase(): {
        'min_required_version': minimum.join('.'),
        'latest_version': latest.join('.'),
        'force_update': blocksOlder,
      },
    },
  });
}
