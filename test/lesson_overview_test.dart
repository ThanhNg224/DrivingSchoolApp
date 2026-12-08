import 'package:driving_school_app/features/lesson/data/device_lesson_session_repository.dart';
import 'package:driving_school_app/features/lesson/domain/lesson_mode.dart';
import 'package:driving_school_app/features/lesson/domain/lesson_progress_repository.dart';
import 'package:driving_school_app/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final class _Progress implements LessonProgressRepository {
  int saves = 0;
  bool failNext = false;

  @override
  Future<LessonProgress> read() async => const LessonProgress();

  @override
  Future<LessonProgress> recordPractice() async {
    if (failNext) {
      failNext = false;
      throw StateError('synthetic local storage failure');
    }
    saves++;
    return LessonProgress(practiceCount: saves);
  }
}

Future<void> _signIn(
  WidgetTester tester,
  _Progress progress,
  List<LessonMode> opens, {
  bool small = true,
}) async {
  if (small) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  }

  await tester.pumpWidget(DrivingSchoolApp(
    progress: progress,
    lessonBuilder: (context, mode) {
      opens.add(mode);
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Test lesson: ${mode.name}'),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: const Text('Complete practice'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Leave practice'),
              ),
            ],
          ),
        ),
      );
    },
  ));
  final username = find.byKey(const ValueKey('demo-username'));
  final password = find.byKey(const ValueKey('demo-password'));
  if (username.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      username, 120, scrollable: find.byType(Scrollable).first,
    );
  }
  await tester.ensureVisible(username);
  await tester.enterText(username, '0');
  await tester.ensureVisible(password);
  await tester.enterText(password, '0');
  final signIn = find.text('Enter demo');
  await tester.ensureVisible(signIn);
  await tester.tap(signIn);
  await tester.pumpAndSettle();
}

Future<void> _tapShown(WidgetTester tester, String label) async {
  final target = find.text(label);
  if (target.evaluate().isEmpty) {
    await tester.scrollUntilVisible(target, 180, scrollable: find.byType(Scrollable).first);
  }
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('small large-text demo does not open media until explicit choice',
      (tester) async {
    final progress = _Progress();
    final opened = <LessonMode>[];
    await _signIn(tester, progress, opened);
    expect(opened, isEmpty);
    final empty = find.text('No practice completed yet.');
    if (empty.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        empty, 120, scrollable: find.byType(Scrollable).first,
      );
    }
    expect(empty, findsOneWidget);

    await _tapShown(tester, 'Preview without camera');
    expect(opened, [LessonMode.preview]);
    await tester.tap(find.text('Complete practice'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('1 completed practice session'),
      -180,
      scrollable: find.byType(Scrollable).first,
    );
    expect(progress.saves, 1);
    expect(find.text('1 completed practice session'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('camera practice defaults to no recorder; consent resets on exit',
      (tester) async {
    final progress = _Progress();
    final opened = <LessonMode>[];
    await _signIn(tester, progress, opened, small: false);

    await _tapShown(tester, 'Start camera-guided practice');
    await tester.tap(find.text('Leave practice'));
    await tester.pumpAndSettle();
    expect(opened.first, LessonMode.facePresence);
    expect(progress.saves, 0);

    await _tapShown(tester, 'Include experimental recording');
    await _tapShown(tester, 'Start camera-guided practice');
    await tester.tap(find.text('Leave practice'));
    await tester.pumpAndSettle();
    expect(opened.last, LessonMode.experimentalRecording);
    expect(tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value, false);
    expect(progress.saves, 0);
  });

  testWidgets('a completed practice can retry a failed local write',
      (tester) async {
    final progress = _Progress()..failNext = true;
    await _signIn(tester, progress, <LessonMode>[], small: false);
    await _tapShown(tester, 'Preview without camera');
    await tester.tap(find.text('Complete practice'));
    await tester.pumpAndSettle();
    expect(find.text('Could not save this practice.'), findsOneWidget);
    await _tapShown(tester, 'Try again');
    expect(progress.saves, 1);
    expect(find.text('1 completed practice session'), findsOneWidget);
  });

  test('preview repository requests no native permissions or storage', () async {
    final preview = DeviceLessonSessionRepository.forMode(LessonMode.preview);

    expect(await preview.requestPermissions(), isTrue);
    expect((await preview.createSession()).directoryPath, isEmpty);
  });
}
