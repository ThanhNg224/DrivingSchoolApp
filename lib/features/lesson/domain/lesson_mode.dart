enum LessonMode {
  preview,
  facePresence,
  experimentalRecording;

  bool get usesCamera => this != preview;
  bool get recordsMedia => this == experimentalRecording;
}
