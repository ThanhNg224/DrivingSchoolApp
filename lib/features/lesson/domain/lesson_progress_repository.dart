final class LessonProgress {
  const LessonProgress({this.practiceCount = 0, this.lastPracticed});

  final int practiceCount;
  final DateTime? lastPracticed;
}

abstract interface class LessonProgressRepository {
  Future<LessonProgress> read();
  Future<LessonProgress> recordPractice();
}
