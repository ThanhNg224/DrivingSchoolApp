import 'dart:io';

import '../../../services/permission_service.dart' as device;
import '../../../services/session_manager.dart';
import '../domain/lesson_session_repository.dart';

final class DeviceLessonSessionRepository implements LessonSessionRepository {
  const DeviceLessonSessionRepository({
    Future<bool> Function() requestPermissions = device.requestPermissions,
    Future<Directory> Function() createDirectory = createSessionFolder,
  })  : _requestPermissions = requestPermissions,
        _createDirectory = createDirectory;

  final Future<bool> Function() _requestPermissions;
  final Future<Directory> Function() _createDirectory;

  @override
  Future<bool> requestPermissions() => _requestPermissions();

  @override
  Future<LessonSession> createSession() async {
    final directory = await _createDirectory();
    return LessonSession(directoryPath: directory.path);
  }
}
