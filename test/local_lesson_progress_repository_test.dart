import 'dart:io';

import 'package:driving_school_app/features/lesson/data/local_lesson_progress_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('local progress persists across repository instances and resets bad JSON',
      () async {
    final folder = await Directory.systemTemp.createTemp('practice-test-');
    addTearDown(() => folder.delete(recursive: true));
    final timestamp = DateTime.utc(2026, 1, 2, 3);
    final repository = LocalLessonProgressRepository(
      getDirectory: () async => folder,
      clock: () => timestamp,
    );

    expect((await repository.read()).practiceCount, 0);
    await repository.recordPractice();
    await repository.recordPractice();
    final loaded = await LocalLessonProgressRepository(
      getDirectory: () async => folder,
    ).read();
    expect(loaded.practiceCount, 2);
    expect(loaded.lastPracticed, timestamp);

    await File('${folder.path}/demo_lesson_progress.json').writeAsString('{');
    expect((await repository.read()).practiceCount, 0);
    expect((await repository.recordPractice()).practiceCount, 1);
  });
}
