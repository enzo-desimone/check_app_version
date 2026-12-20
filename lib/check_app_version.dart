/// Flutter in-app update and version checker supporting App Store,
/// Google Play Store, remote HTTP endpoints, and local JSON sources.
library;

export 'src/check_app_version_facade.dart' show CheckAppVersion;
export 'src/data/datasources/http_json.dart' show VersionCheckHttpException;
export 'src/data/datasources/store_data_source.dart' show StoreDataSource;
export 'src/domain/entities/supported_platform.dart';
export 'src/domain/entities/update_decision.dart';
export 'src/domain/entities/update_policy.dart';
export 'src/presentation/ui/update_gate.dart';
export 'src/presentation/ui/update_overlay.dart';
export 'src/presentation/ui/update_page.dart';
