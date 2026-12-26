import 'package:check_app_version/check_app_version.dart';

import 'punch.dart';

/// What happens at the gate.
sealed class GateStatus {
  const GateStatus();
}

/// Nobody has tried the gate since the rules changed.
final class Waiting extends GateStatus {
  const Waiting();
}

/// The ticket is in the slot.
final class Checking extends GateStatus {
  const Checking();
}

/// The package has decided.
final class Checked extends GateStatus {
  const Checked(this.decision);

  final UpdateDecision decision;

  /// The conductor has a different punch for every answer.
  Punch get punch => switch (decision.reason) {
    UpdateReason.upToDate => Punch.star,
    UpdateReason.belowLatest => Punch.heart,
    UpdateReason.belowMinimum => Punch.cross,
    UpdateReason.snoozed => Punch.moon,
    UpdateReason.skippedVersion => Punch.clover,
    _ => Punch.diamond,
  };

  /// Whether the check failed, for instance because the network is down. The
  /// package never blocks the user in this case.
  bool get isFailed => switch (decision.reason) {
    UpdateReason.networkError ||
    UpdateReason.parseError ||
    UpdateReason.platformUnsupported => true,
    _ => false,
  };
}

/// The user has pressed "Update" in a notice.
final class StoreOpened extends GateStatus {
  const StoreOpened();
}
