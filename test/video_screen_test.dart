import 'dart:async';

import 'package:driving_school_app/features/lesson/data/device_lesson_session_repository.dart';
import 'package:driving_school_app/features/lesson/domain/lesson_mode.dart';
import 'package:driving_school_app/pages/video_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('lesson waits for permissions and allows retry after denial',
      (tester) async {
    final first = Completer<bool>();
    var requests = 0;
    var sessions = 0;
    await tester.pumpWidget(MaterialApp(
      home: VideoScreen(
        mode: LessonMode.experimentalRecording,
        sessions: DeviceLessonSessionRepository(
          requestPermissions: () async {
          requests++;
          return requests == 1 ? first.future : true;
        },
          createDirectory: () async {
          sessions++;
          throw StateError('storage not available');
          },
        ),
      ),
    ));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(sessions, 0);
    first.complete(false);
    await tester.pumpAndSettle();
    expect(find.text('Camera and microphone permissions are needed.'),
        findsOneWidget);
    expect(sessions, 0);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(requests, 2);
    expect(sessions, 1);
    expect(find.text('Could not open the lesson. Please try again.'),
        findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('leaving during permission prompt does not open a session',
      (tester) async {
    final pending = Completer<bool>();
    var sessions = 0;
    await tester.pumpWidget(MaterialApp(
      home: VideoScreen(
        sessions: DeviceLessonSessionRepository(
          requestPermissions: () => pending.future,
          createDirectory: () async {
          sessions++;
          throw StateError('screen has already been disposed');
          },
        ),
      ),
    ));
    await tester.pumpWidget(const SizedBox.shrink());
    pending.complete(true);
    await tester.pumpAndSettle();

    expect(sessions, 0);
    expect(tester.takeException(), isNull);
  });
}
