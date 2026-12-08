// lib/pages/video_screen.dart
import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../services/learner_recorder.dart';
import '../services/face_scanner.dart';
import '../features/lesson/data/device_lesson_session_repository.dart';
import '../features/lesson/domain/lesson_session_repository.dart';
import '../features/lesson/presentation/lesson_startup_controller.dart';

class VideoScreen extends StatefulWidget {
  const VideoScreen({
    super.key,
    this.sessions = const DeviceLessonSessionRepository(),
  });

  final LessonSessionRepository sessions;

  @override
  VideoScreenState createState() => VideoScreenState();
}

class VideoScreenState extends State<VideoScreen> {
  late final LessonStartupController<VideoPlayerController> _startup;
  VideoPlayerController get _controller => _startup.player!;
  bool get _ready => _startup.status == LessonStartupStatus.ready;
  String? get _startupError => switch (_startup.status) {
    LessonStartupStatus.permissionDenied =>
      'Camera and microphone permissions are needed.',
    LessonStartupStatus.failed =>
      'Could not open the lesson. Please try again.',
    _ => null,
  };
  Timer? _timer;
  Duration _remaining = Duration.zero;
  bool _isFaceDetected = true;
  late Directory _sessionFolder;

  // Global key to access LearnerRecorder's state.
  final GlobalKey<LearnerRecorderState> _learnerRecorderKey = GlobalKey<LearnerRecorderState>();

  @override
  void initState() {
    super.initState();
    _startup = LessonStartupController(
      sessions: widget.sessions,
      createPlayer: () => VideoPlayerController.asset('assets/videos/siu.mp4'),
      initializePlayer: (player) => player.initialize(),
      startPlayback: (player) => player.play(),
      disposePlayer: (player) => player.dispose(),
    )..addListener(_onStartupChanged);
    unawaited(_startup.start());
  }

  void _onStartupChanged() {
    if (!mounted) return;
    setState(() {
      if (_ready) {
        _sessionFolder = Directory(_startup.session.directoryPath);
        _remaining = _controller.value.duration;
        _controller.addListener(_updateRemaining);
        _startTimer();
      }
    });
  }

  void _retryStartup() => unawaited(_startup.start());

  void _updateRemaining() {
    if (!mounted || !_ready) return;
    final value = _controller.value;
    final remaining = value.duration - value.position;
    setState(() => _remaining = remaining.isNegative ? Duration.zero : remaining);
  }

  // Timer that updates the remaining time and shows a completion dialog when the video ends.
  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_controller.value.isPlaying &&
          _controller.value.position < _controller.value.duration) {
        setState(() {
          _remaining = _controller.value.duration - _controller.value.position;
        });
      } else if (_controller.value.position >= _controller.value.duration) {
        _timer?.cancel();
        _showCompletionDialog();
        _learnerRecorderKey.currentState?.endSession();
      }
    });
  }

  void _handleFaceDetection(bool isDetected) {
    if (!mounted || !_ready || _isFaceDetected == isDetected) return;
    if (_controller.value.position >= _controller.value.duration) return;

    setState(() => _isFaceDetected = isDetected);
    _learnerRecorderKey.currentState?.updateFaceDetectionStatus(isDetected);
    if (isDetected) {
      unawaited(_controller.play());
    } else {
      unawaited(_controller.pause());
    }
  }

  // Displays a completion dialog when the video finishes.
  void _showCompletionDialog() {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => AlertDialog(
      title: const Text("Lesson Completed"),
      content: const Text("You have finished watching the lesson video."),
      actions: [
        TextButton(
          onPressed: () {
            // Stop the current recording chunk
            _learnerRecorderKey.currentState?.stopCurrentChunk();

            Navigator.pop(context);
            //Navigate to next screen or do other steps
          },
          child: const Text("Continue"),
        ),
      ],
    ),
  );
}


  // Helper to format a Duration as mm:ss.
  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    return '${twoDigits(duration.inMinutes.remainder(60))}:${twoDigits(duration.inSeconds.remainder(60))}';
  }

  @override
  void dispose() {
    _timer?.cancel();
    _startup.removeListener(_onStartupChanged);
    _startup.player?.removeListener(_updateRemaining);
    _startup.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    double progressValue = 0.0;
    if (_ready && _controller.value.duration.inMilliseconds > 0) {
      final durationMs = _controller.value.duration.inMilliseconds;
      final positionMs = _controller.value.position.inMilliseconds;
      progressValue = (positionMs / durationMs).clamp(0.0, 1.0).toDouble();
    }
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lesson Video'),
        centerTitle: true,
        backgroundColor: Colors.blueAccent,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.black, Colors.grey.shade900],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: _ready
              ? Stack(
                  children: [
                    Column(
                      children: [
                        // Progress bar and remaining time.
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                "Remaining: ${_formatDuration(_remaining)}",
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 4),
                              LinearProgressIndicator(
                                value: progressValue,
                                backgroundColor: Colors.grey.shade800,
                                valueColor: const AlwaysStoppedAnimation<Color>(Colors.green),
                                minHeight: 8,
                              ),
                            ],
                          ),
                        ),
                        // Video player area.
                        Expanded(
                          flex: 9,
                          child: Container(
                            width: double.infinity,
                            color: Colors.black,
                            child: FittedBox(
                              fit: BoxFit.contain,
                              child: SizedBox(
                                width: _controller.value.size.width,
                                height: _controller.value.size.height,
                                child: AbsorbPointer(
                                  child: VideoPlayer(_controller),
                                ),
                              ),
                            ),
                          ),
                        ),
                        // Instruction text.
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                          color: Colors.black.withAlpha(200),
                          child: Text(
                            _isFaceDetected
                                ? 'Watch the full video before continuing.'
                                : 'Lesson paused. Keep your face visible to continue.',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                    // LearnerRecorder (hidden) for recording learner’s face.
                    LearnerRecorder(
                      key: _learnerRecorderKey,
                      sessionFolder: _sessionFolder,
                      onFaceStatusChanged: (detected) {
                        debugPrint("LearnerRecorder received face status: $detected");
                      },
                    ),
                    // FaceScanner widget for real-time face detection.
                    FaceScanner(onFaceDetected: _handleFaceDetection),
                    // Visual indicator for face detection status.
                    Positioned(
                      top: 50,
                      right: 10,
                      child: _isFaceDetected
                          ? const Icon(Icons.check_circle, color: Colors.green, size: 40)
                          : const Icon(Icons.warning, color: Colors.red, size: 40),
                    ),
                  ],
                )
              : Center(
                  child: _startupError == null
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 24),
                              child: Text(
                                _startupError!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: Colors.white),
                              ),
                            ),
                            TextButton(
                              onPressed: _retryStartup,
                              child: const Text('Try again'),
                            ),
                          ],
                        ),
                ),
        ),
      ),
    );
  }
}
