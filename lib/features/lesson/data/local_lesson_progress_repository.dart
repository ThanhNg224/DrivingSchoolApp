import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../domain/lesson_progress_repository.dart';

final class LocalLessonProgressRepository implements LessonProgressRepository {
  const LocalLessonProgressRepository({
    Future<Directory> Function() getDirectory = getApplicationDocumentsDirectory,
    DateTime Function() clock = DateTime.now,
  })  : _getDirectory = getDirectory,
        _clock = clock;

  final Future<Directory> Function() _getDirectory;
  final DateTime Function() _clock;

  Future<File> _progressFile() async {
    final directory = await _getDirectory();
    return File('${directory.path}${Platform.pathSeparator}demo_lesson_progress.json');
  }

  @override
  Future<LessonProgress> read() async {
    final file = await _progressFile();
    if (!await file.exists()) return const LessonProgress();
    try {
      final data = jsonDecode(await file.readAsString());
      if (data is! Map<String, dynamic>) return const LessonProgress();
      final count = data['practiceCount'];
      final last = data['lastPracticed'];
      return LessonProgress(
        practiceCount: count is int && count >= 0 ? count : 0,
        lastPracticed: last is String ? DateTime.tryParse(last) : null,
      );
    } on FormatException {
      return const LessonProgress();
    }
  }

  @override
  Future<LessonProgress> recordPractice() async {
    final previous = await read();
    final current = LessonProgress(
      practiceCount: previous.practiceCount + 1,
      lastPracticed: _clock(),
    );
    final file = await _progressFile();
    final draft = File('${file.path}.tmp');
    await draft.writeAsString(
      jsonEncode({
        'practiceCount': current.practiceCount,
        'lastPracticed': current.lastPracticed!.toUtc().toIso8601String(),
      }),
      flush: true,
    );
    await draft.rename(file.path);
    return current;
  }
}
