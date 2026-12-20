import 'dart:async';

import 'package:check_app_version/check_app_version.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _forceDecision = UpdateDecision(
  shouldUpdate: true,
  isForceUpdate: true,
  reason: UpdateReason.belowMinimum,
  installedVersion: '1.0.0',
  requiredMinVersion: '2.0.0',
);

/// An app with a button that runs [onTap] with a context below the
/// navigator.
Widget _launcher(void Function(BuildContext context) onTap) => MaterialApp(
  home: Builder(
    builder: (context) => Scaffold(
      body: ElevatedButton(
        onPressed: () => onTap(context),
        child: const Text('Go'),
      ),
    ),
  ),
);

class _InitCounter extends StatefulWidget {
  const _InitCounter(this.onInit);

  final VoidCallback onInit;

  @override
  State<_InitCounter> createState() => _InitCounterState();
}

class _InitCounterState extends State<_InitCounter> {
  @override
  void initState() {
    super.initState();
    widget.onInit();
  }

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Text('Home Content'));
}

void main() {
  setUp(() {
    CheckAppVersion.clearCache();
    CheckAppVersion.clearSnooze();
  });

  const softDecision = UpdateDecision(
    shouldUpdate: true,
    isForceUpdate: false,
    reason: UpdateReason.belowLatest,
    installedVersion: '1.0.0',
    installedBuild: 1,
    requiredMinVersion: '1.0.0',
    requiredMinBuild: 1,
    latestVersion: '1.4.0',
    latestBuild: 4,
  );

  group('Adaptive Dialogs (Cupertino vs Material 3)', () {
    testWidgets('renders CupertinoAlertDialog when adaptive: true on iOS', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(platform: TargetPlatform.iOS),
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () {
                  CheckAppVersion.showUpdateDialog(
                    context,
                    decision: softDecision,
                    adaptive: true,
                    showSkipVersion: true,
                    onOpenStore: () {},
                  );
                },
                child: const Text('Check'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Check'));
      await tester.pumpAndSettle();

      expect(find.byType(CupertinoAlertDialog), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Skip this version'), findsOneWidget);

      // Tap Skip this version
      await tester.tap(find.text('Skip this version'));
      await tester.pumpAndSettle();

      expect(CheckAppVersion.isVersionSkipped('1.4.0'), isTrue);
    });

    testWidgets('renders Material AlertDialog when adaptive: true on Android', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(platform: TargetPlatform.android),
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () {
                  CheckAppVersion.showUpdateDialog(
                    context,
                    decision: softDecision,
                    adaptive: true,
                    snoozeDuration: const Duration(days: 3),
                    onOpenStore: () {},
                  );
                },
                child: const Text('Check'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Check'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.byType(CupertinoAlertDialog), findsNothing);

      // Tap Later -> triggers snooze
      await tester.tap(find.text('Later'));
      await tester.pumpAndSettle();

      expect(CheckAppVersion.isSnoozed, isTrue);
    });
  });

  group('UpdateGate declarative widget', () {
    testWidgets(
      'automatically shows dialog on mount and re-checks on app resume',
      (tester) async {
        var checkCount = 0;

        await tester.pumpWidget(
          MaterialApp(
            home: UpdateGate(
              source: 'unused-when-customChecker-provided',
              style: UpdatePresentationStyle.dialog,
              checkOnResume: true,
              customChecker: () async {
                checkCount++;
                return softDecision;
              },
              onOpenStore: () {},
              child: const Scaffold(body: Text('Home Content')),
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(checkCount, 1);
        expect(find.byType(AlertDialog), findsOneWidget);

        // Dismiss the dialog
        await tester.tap(find.text('Later'));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);

        // Simulate app returning from background to foreground
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pumpAndSettle();

        expect(checkCount, 2);
        expect(find.byType(AlertDialog), findsOneWidget);
      },
    );

    testWidgets('renders non-blocking UpdateOverlay when style is overlay', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: UpdateGate(
            source: 'custom',
            style: UpdatePresentationStyle.overlay,
            snoozeDuration: const Duration(hours: 12),
            customChecker: () async => softDecision,
            onOpenStore: () {},
            child: const Scaffold(body: Text('Main App')),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.byType(UpdateOverlay), findsOneWidget);
      expect(find.text('Main App'), findsOneWidget);

      // Dismiss overlay via close icon
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();

      expect(find.byType(UpdateOverlay), findsNothing);
      expect(CheckAppVersion.isSnoozed, isTrue);
    });

    testWidgets('a resume during a running check does not stack prompts', (
      tester,
    ) async {
      final pending = <Completer<UpdateDecision>>[];
      await tester.pumpWidget(
        MaterialApp(
          home: UpdateGate(
            source: 'custom',
            customChecker: () {
              final completer = Completer<UpdateDecision>();
              pending.add(completer);
              return completer.future;
            },
            onOpenStore: () {},
            child: const Scaffold(body: Text('Home Content')),
          ),
        ),
      );
      await tester.pump(); // first check starts after the first frame

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(pending, hasLength(1));

      pending.single.complete(softDecision);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
    });

    testWidgets('showing the overlay keeps the child state', (tester) async {
      var inits = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: UpdateGate(
            source: 'custom',
            style: UpdatePresentationStyle.overlay,
            customChecker: () async => softDecision,
            onOpenStore: () {},
            child: _InitCounter(() => inits++),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(UpdateOverlay), findsOneWidget);
      expect(inits, 1);
    });

    testWidgets('customChecker results respect snooze', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: UpdateGate(
            source: 'custom',
            snoozeDuration: const Duration(days: 3),
            customChecker: () async => softDecision,
            onOpenStore: () {},
            child: const Scaffold(body: Text('Home Content')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Later'));
      await tester.pumpAndSettle();

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('a throwing customChecker reports a network error', (
      tester,
    ) async {
      UpdateDecision? received;
      await tester.pumpWidget(
        MaterialApp(
          home: UpdateGate(
            source: 'custom',
            customChecker: () async => throw Exception('offline'),
            onDecision: (decision) => received = decision,
            onOpenStore: () {},
            child: const Scaffold(body: Text('Home Content')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(received?.reason, UpdateReason.networkError);
      expect(find.byType(AlertDialog), findsNothing);
    });
  });

  group('Mandatory updates cannot be bypassed', () {
    testWidgets('the dialog stays open after tapping Update', (tester) async {
      var opened = 0;
      await tester.pumpWidget(
        _launcher(
          (context) => CheckAppVersion.showUpdateDialog(
            context,
            decision: _forceDecision,
            onOpenStore: () => opened++,
          ),
        ),
      );
      await tester.tap(find.text('Go'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Update'));
      await tester.pumpAndSettle();

      expect(opened, 1);
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Later'), findsNothing);
    });

    testWidgets('the modal stays open after tapping Update', (tester) async {
      await tester.pumpWidget(
        _launcher(
          (context) => CheckAppVersion.showUpdateModal(
            context,
            decision: _forceDecision,
            onOpenStore: () {},
          ),
        ),
      );
      await tester.tap(find.text('Go'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Update Now'));
      await tester.pumpAndSettle();

      expect(find.text('Update Required'), findsOneWidget);
    });

    testWidgets('the page stays open after tapping Update', (tester) async {
      await tester.pumpWidget(
        _launcher(
          (context) => CheckAppVersion.showUpdatePage<void>(
            context,
            decision: _forceDecision,
            onOpenStore: () {},
          ),
        ),
      );
      await tester.tap(find.text('Go'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Update Now'));
      await tester.pumpAndSettle();

      expect(find.byType(UpdatePage), findsOneWidget);
    });
  });

  group('Soft update prompts', () {
    testWidgets('Later closes the dialog and calls onLater', (tester) async {
      var laterCalls = 0;
      await tester.pumpWidget(
        _launcher(
          (context) => CheckAppVersion.showUpdateDialog(
            context,
            decision: softDecision,
            onOpenStore: () {},
            onLater: () => laterCalls++,
          ),
        ),
      );
      await tester.tap(find.text('Go'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Later'));
      await tester.pumpAndSettle();

      expect(laterCalls, 1);
      expect(find.byType(AlertDialog), findsNothing);
    });

    testWidgets('tapping outside counts as Later', (tester) async {
      var laterCalls = 0;
      await tester.pumpWidget(
        _launcher(
          (context) => CheckAppVersion.showUpdateDialog(
            context,
            decision: softDecision,
            onOpenStore: () {},
            onLater: () => laterCalls++,
            snoozeDuration: const Duration(days: 1),
          ),
        ),
      );
      await tester.tap(find.text('Go'));
      await tester.pumpAndSettle();

      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(laterCalls, 1);
      expect(CheckAppVersion.isSnoozed, isTrue);
    });

    testWidgets('Update closes the dialog without snoozing', (tester) async {
      var laterCalls = 0;
      await tester.pumpWidget(
        _launcher(
          (context) => CheckAppVersion.showUpdateDialog(
            context,
            decision: softDecision,
            onOpenStore: () {},
            onLater: () => laterCalls++,
            snoozeDuration: const Duration(days: 1),
          ),
        ),
      );
      await tester.tap(find.text('Go'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Update'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(laterCalls, 0);
      expect(CheckAppVersion.isSnoozed, isFalse);
    });

    testWidgets('the page describes a soft update as a new version', (
      tester,
    ) async {
      const storeDecision = UpdateDecision(
        shouldUpdate: true,
        isForceUpdate: false,
        reason: UpdateReason.belowLatest,
        installedVersion: '1.0.0',
        requiredMinVersion: '0.0.0',
        latestVersion: '1.5.0',
      );
      await tester.pumpWidget(
        MaterialApp(
          home: UpdatePage(decision: storeDecision, onOpenStore: () {}),
        ),
      );

      expect(find.textContaining('A new version (v1.5.0)'), findsOneWidget);
      expect(find.textContaining('no longer supported'), findsNothing);
      expect(find.textContaining('0.0.0'), findsNothing);
    });

    testWidgets('a build-only minimum does not show version 0.0.0', (
      tester,
    ) async {
      const buildOnly = UpdateDecision(
        shouldUpdate: true,
        isForceUpdate: true,
        reason: UpdateReason.belowMinimum,
        installedVersion: '1.0.0',
        requiredMinVersion: '0.0.0',
        requiredMinBuild: 50,
      );
      await tester.pumpWidget(
        _launcher(
          (context) => CheckAppVersion.showUpdateDialog(
            context,
            decision: buildOnly,
            onOpenStore: () {},
          ),
        ),
      );
      await tester.tap(find.text('Go'));
      await tester.pumpAndSettle();

      expect(find.textContaining('0.0.0'), findsNothing);
      expect(find.textContaining('A required update is available'), findsOne);
    });
  });
}
