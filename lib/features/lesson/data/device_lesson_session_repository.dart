import 'dart:io';

import '../../../services/permission_service.dart' as device;
import '../../../services/session_manager.dart';
import '../domain/lesson_mode.dart';
import '../domain/lesson_session_repository.dart';

final class DeviceLessonSessionRepository implements LessonSessionRepository {
  const DeviceLessonSessionRepository({
    Future<bool> Function() requestPermissions = device.requestPermissions,
    Future<Directory> Function() createDirectory = createSessionFolder,
    bool createMediaDirectory = true,
  })  : _requestPermissions = requestPermissions,
        _createDirectory = createDirectory,
        _createMediaDirectory = createMediaDirectory;

  factory DeviceLessonSessionRepository.forMode(LessonMode mode) {
    return DeviceLessonSessionRepository(
      requestPermissions: () => !mode.usesCamera
          ? Future.value(true)
          : device.requestPermissions(includeMicrophone: mode.recordsMedia),
      createMediaDirectory: mode.recordsMedia,
    );
  }

  final Future<bool> Function() _requestPermissions;
  final Future<Directory> Function() _createDirectory;
  final bool _createMediaDirectory;

  @override
  Future<bool> requestPermissions() => _requestPermissions();

  @override
  Future<LessonSession> createSession() async {
    if (!_createMediaDirectory) return const LessonSession(directoryPath: '');
    final directory = await _createDirectory();
    return LessonSession(directoryPath: directory.path);
  }
}
