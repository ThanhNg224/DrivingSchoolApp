import 'package:flutter/foundation.dart';

import '../domain/lesson_progress_repository.dart';

final class LessonProgressController extends ChangeNotifier {
  LessonProgressController(this._repository);

  final LessonProgressRepository _repository;
  bool _disposed = false;
  bool _busy = false;
  bool _failed = false;
  bool _savePending = false;
  LessonProgress? _value;

  bool get busy => _busy;
  bool get failed => _failed;
  bool get savePending => _savePending;
  LessonProgress? get value => _value;

  Future<void> load() => _run(_repository.read);

  void dismissUnsavedPractice() {
    if (_disposed || _busy) return;
    _savePending = false;
    _failed = false;
    notifyListeners();
  }

  Future<void> recordPractice() async {
    if (_disposed || _busy) return;
    _savePending = true;
    await _run(() async {
      final value = await _repository.recordPractice();
      _savePending = false;
      return value;
    });
  }

  Future<void> _run(Future<LessonProgress> Function() operation) async {
    if (_disposed || _busy) return;
    _busy = true;
    _failed = false;
    notifyListeners();
    try {
      _value = await operation();
    } catch (_) {
      _failed = true;
    } finally {
      _busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
