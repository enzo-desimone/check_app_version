import 'dart:convert';
import 'dart:io';

import 'package:check_app_version/check_app_version.dart';
import 'package:check_app_version_example/main.dart';
import 'package:check_app_version_example/src/rules.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';

void main() {
  // By default, tests draw every letter as a wide square.
  setUpAll(() async {
    for (final (family, files) in const [
      ('Libre Franklin', ['LibreFranklin-Medium', 'LibreFranklin-ExtraBold']),
      ('JetBrains Mono', ['JetBrainsMono-Medium', 'JetBrainsMono-Bold']),
    ]) {
      final loader = FontLoader(family);
      for (final file in files) {
        loader.addFont(rootBundle.load('fonts/$file.ttf'));
      }
      await loader.load();
    }
  });

  setUp(() {
    // The installed version, in the tests of an app.
    PackageInfo.setMockInitialValues(
      appName: 'Example',
      packageName: 'it.vdes.check_app_version_example',
      version: '1.4.2',
      buildNumber: '42',
      buildSignature: '',
    );
    CheckAppVersion.clearCache();
    CheckAppVersion.clearSnooze();
  });

  Future<void> open(WidgetTester tester, {Size? size}) async {
    tester.view.physicalSize = size ?? const Size(372, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const ExampleApp());
    await tester.pumpAndSettle();
  }

  Future<void> press(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label));
    await tester.pumpAndSettle();
    await tester.tap(find.text(label));
    // Also the time to look at the gate before the notice.
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  testWidgets('stops a version that is too old', (tester) async {
    await open(tester);
    expect(find.textContaining('This app is version 1.4.2.'), findsOneWidget);

    await press(tester, 'Go through the gate');
    expect(find.text('Stop. Update first'), findsOneWidget);
    expect(find.text('Update required'), findsOneWidget);
    // A mandatory notice has no way out, except for the store.
    expect(find.text('Later'), findsNothing);
    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();
    expect(find.text('Update required'), findsOneWidget);

    await press(tester, 'Update');
    expect(find.text('Update required'), findsNothing);
    expect(find.text('Your app opens the store here'), findsOneWidget);
  });

  testWidgets('remembers "Later" and "Skip"', (tester) async {
    await open(tester);
    await tester.tap(find.byType(Switch));
    await press(tester, 'Go through the gate');
    expect(find.text('Update available'), findsOneWidget);

    await press(tester, 'Later');
    await press(tester, 'Go through the gate');
    expect(find.text('Update available'), findsNothing);
    expect(find.textContaining('You chose “Later”'), findsOneWidget);

    await press(tester, 'Forget “Later” and “Skip”');
    await press(tester, 'Go through the gate');
    await press(tester, 'Skip this version');
    await press(tester, 'Go through the gate');
    expect(find.text('Update available'), findsNothing);
    expect(find.textContaining('You skipped 1.6.0'), findsOneWidget);
  });

  testWidgets('shows every kind of notice', (tester) async {
    await open(tester);
    await tester.tap(find.byType(Switch));
    for (final (style, notice, button) in [
      ('Dialog', AlertDialog, 'Update'),
      ('Sheet', BottomSheet, 'Update Now'),
      ('Page', UpdatePage, 'Update Now'),
      ('Banner', UpdateOverlay, 'Update'),
    ]) {
      await press(tester, style);
      await press(tester, 'Go through the gate');
      expect(find.byType(notice), findsOneWidget, reason: style);
      await press(tester, button);
      expect(find.byType(notice), findsNothing, reason: style);
    }
  });

  testWidgets('the wheels change the rules', (tester) async {
    await open(tester);
    final semantics = tester.ensureSemantics();
    // From 1.5.0 to 1.4.0, and from 1.6.0 to 1.4.0.
    for (final wheel in [
      'Oldest allowed, minor',
      'Latest, minor',
      'Latest, minor',
    ]) {
      tester.semantics.decrease(find.semantics.byLabel(wheel));
      await tester.pumpAndSettle();
    }
    expect(find.textContaining('"latest_version": "1.4.0"'), findsOneWidget);

    await press(tester, 'Go through the gate');
    expect(find.text('Go through'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    semantics.dispose();
  });

  test('the latest version is never older than the oldest allowed', () {
    const rules = Rules(); // 1.5.0 and 1.6.0.
    expect(rules.withMinimum([2, 0, 0]).latest, [2, 0, 0]);
    expect(rules.withMinimum([1, 5, 9]).latest, [1, 6, 0]);
    expect(rules.withLatest([1, 0, 0]).minimum, [1, 0, 0]);
  });

  test('version.json has the rules', () {
    final json = jsonDecode(const Rules().toJson()) as Map<String, Object?>;
    expect(json, {
      'platforms': {
        'android': {
          'min_required_version': '1.5.0',
          'latest_version': '1.6.0',
          'force_update': true,
        },
      },
    });
  });

  test('the sample file has rules for every platform', () async {
    final file = File('version.json').readAsStringSync();
    for (final platform in SupportedPlatform.values) {
      final decision = await CheckAppVersion.get(
        file,
        policy: UpdatePolicy(platform: platform),
      );
      expect(decision.installedVersion, '1.4.2', reason: platform.name);
      expect(decision.latestVersion, isNotNull, reason: platform.name);
    }
  });

  for (final (name, size, textScale) in const [
    ('a small phone', Size(280, 560), 1.0),
    ('a phone with large text', Size(360, 740), 2.0),
    ('a phone in landscape', Size(740, 360), 1.0),
    ('a large phone in landscape', Size(932, 430), 1.0),
    ('a tablet', Size(820, 1180), 1.0),
    ('a desktop', Size(1920, 1080), 1.0),
  ]) {
    testWidgets('fits $name', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      // Anything that overflows fails the test.
      await open(tester, size: size);
      await press(tester, 'Go through the gate');
      expect(find.text('Update').hitTestable(), findsOneWidget);
      await press(tester, 'Update');
      await tester.ensureVisible(find.text('The gate, in your app'));
      await tester.pumpAndSettle();
    });
  }
}
