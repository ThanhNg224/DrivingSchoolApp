final class LessonSession {
  const LessonSession({required this.directoryPath});

  final String directoryPath;
}

abstract interface class LessonSessionRepository {
  Future<bool> requestPermissions();
  Future<LessonSession> createSession();
}
