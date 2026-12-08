import 'dart:async';

import 'package:driving_school_app/features/lesson/domain/lesson_session_repository.dart';
import 'package:driving_school_app/features/lesson/presentation/lesson_startup_controller.dart';
import 'package:flutter_test/flutter_test.dart';

final class _Sessions implements LessonSessionRepository {
  int permissions = 0;
  int created = 0;

  @override
  Future<bool> requestPermissions() async {
    permissions++;
    return permissions > 1;
  }

  @override
  Future<LessonSession> createSession() async {
    created++;
    return const LessonSession(directoryPath: 'synthetic-session');
  }
}

void main() {
  test('denial skips storage; retries release failed players before reuse',
      () async {
    final sessions = _Sessions();
    var created = 0;
    final released = <int>[];
    final played = <int>[];
    final states = <LessonStartupStatus>[];
    final controller = LessonStartupController<int>(
      sessions: sessions,
      createPlayer: () => ++created,
      initializePlayer: (player) async {
        if (player == 1) throw StateError('could not initialize');
      },
      startPlayback: (player) async { played.add(player); },
      disposePlayer: (player) async { released.add(player); },
    );
    addTearDown(controller.dispose);
    controller.addListener(() => states.add(controller.status));

    await controller.start();
    expect(sessions.created, 0);
    expect(created, 0);

    await controller.start();
    expect(released, [1]);
    expect(played, isEmpty);

    await controller.start();
    expect(controller.session.directoryPath, 'synthetic-session');
    expect(played, [2]);
    expect(states, [
      LessonStartupStatus.preparing,
      LessonStartupStatus.permissionDenied,
      LessonStartupStatus.preparing,
      LessonStartupStatus.failed,
      LessonStartupStatus.preparing,
      LessonStartupStatus.ready,
    ]);
  });

  test('disposal during initialization releases exactly once and never plays',
      () async {
    final sessions = _Sessions()..permissions = 1;
    final ready = Completer<void>();
    final initialize = Completer<void>();
    var releases = 0;
    var plays = 0;
    final controller = LessonStartupController<int>(
      sessions: sessions,
      createPlayer: () => 1,
      initializePlayer: (_) { ready.complete(); return initialize.future; },
      startPlayback: (_) async { plays++; },
      disposePlayer: (_) async { releases++; },
    );

    final started = controller.start();
    await ready.future;
    await controller.start();
    expect(sessions.created, 1);
    controller.dispose();
    initialize.complete();
    await started;
    expect(releases, 1);
    expect(plays, 0);
    expect(controller.player, isNull);
  });
}
