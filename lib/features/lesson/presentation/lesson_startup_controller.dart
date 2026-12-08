import 'dart:async';

import 'package:flutter/foundation.dart';

import '../domain/lesson_session_repository.dart';

enum LessonStartupStatus { idle, preparing, permissionDenied, failed, ready }

/// Owns the playback resource and prevents a disposed view starting a session.
final class LessonStartupController<P extends Object> extends ChangeNotifier {
  LessonStartupController({
    required LessonSessionRepository sessions,
    required P Function() createPlayer,
    required Future<void> Function(P) initializePlayer,
    required Future<void> Function(P) startPlayback,
    required Future<void> Function(P) disposePlayer,
  })  : _sessions = sessions,
        _createPlayer = createPlayer,
        _initializePlayer = initializePlayer,
        _startPlayback = startPlayback,
        _disposePlayer = disposePlayer;

  final LessonSessionRepository _sessions;
  final P Function() _createPlayer;
  final Future<void> Function(P) _initializePlayer;
  final Future<void> Function(P) _startPlayback;
  final Future<void> Function(P) _disposePlayer;
  LessonStartupStatus _status = LessonStartupStatus.idle;
  LessonSession? _session;
  P? _player;
  bool _disposed = false;

  LessonStartupStatus get status => _status;
  LessonSession get session => _session!;
  P? get player => _player;

  Future<void> start() async {
    if (_disposed ||
        _status == LessonStartupStatus.preparing ||
        _status == LessonStartupStatus.ready) {
      return;
    }
    _setStatus(LessonStartupStatus.preparing);
    try {
      final granted = await _sessions.requestPermissions();
      if (_disposed) return;
      if (!granted) {
        _setStatus(LessonStartupStatus.permissionDenied);
        return;
      }
      final session = await _sessions.createSession();
      if (_disposed) return;

      final player = _createPlayer();
      _player = player;
      await _initializePlayer(player);
      if (_disposed) return;
      await _startPlayback(player);
      if (_disposed) return;

      _session = session;
      _setStatus(LessonStartupStatus.ready);
    } catch (_) {
      if (_disposed) return;
      await _releasePlayer();
      if (!_disposed) _setStatus(LessonStartupStatus.failed);
    }
  }

  void _setStatus(LessonStartupStatus value) {
    _status = value;
    notifyListeners();
  }

  Future<void> _releasePlayer() async {
    final player = _player;
    _player = null;
    if (player == null) return;
    try {
      await _disposePlayer(player);
    } catch (error) {
      debugPrint('Lesson playback cleanup failed: ${error.runtimeType}');
    }
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_releasePlayer());
    super.dispose();
  }
}
