// lib/pages/video_screen.dart
import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../services/learner_recorder.dart';
import '../services/face_scanner.dart';
import '../features/lesson/data/device_lesson_session_repository.dart';
import '../features/lesson/domain/face_presence.dart';
import '../features/lesson/domain/lesson_mode.dart';
import '../features/lesson/domain/lesson_session_repository.dart';
import '../features/lesson/presentation/lesson_startup_controller.dart';

class VideoScreen extends StatefulWidget {
  const VideoScreen({
    super.key,
    this.sessions = const DeviceLessonSessionRepository(),
    this.mode = LessonMode.facePresence,
  });

  final LessonSessionRepository sessions;
  final LessonMode mode;

  @override
  VideoScreenState createState() => VideoScreenState();
}

class VideoScreenState extends State<VideoScreen> with WidgetsBindingObserver {
  late final LessonStartupController<VideoPlayerController> _startup;
  VideoPlayerController get _controller => _startup.player!;
  bool get _ready => _startup.status == LessonStartupStatus.ready;
  String? get _startupError => switch (_startup.status) {
    LessonStartupStatus.permissionDenied =>
      widget.mode.recordsMedia
          ? 'Camera and microphone permissions are needed.'
          : 'Camera permission is needed for camera-guided practice.',
    LessonStartupStatus.failed =>
      'Could not open the lesson. Please try again.',
    _ => null,
  };
  Timer? _timer;
  Duration _remaining = Duration.zero;
  FacePresence _presence = FacePresence.checking;
  bool _active = true;
  bool _completed = false;
  bool _recordingEnded = false;
  bool get _hasFace => _presence == FacePresence.present;
  late Directory _sessionFolder;

  // Global key to access LearnerRecorder's state.
  final GlobalKey<LearnerRecorderState> _learnerRecorderKey = GlobalKey<LearnerRecorderState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startup = LessonStartupController(
      sessions: widget.sessions,
      createPlayer: () => VideoPlayerController.asset('assets/videos/siu.mp4'),
      initializePlayer: (player) => player.initialize(),
      startPlayback: (player) async {
        if (!widget.mode.usesCamera) await player.play();
      },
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

  // A completion is emitted once, only when playback reaches the end.
  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_controller.value.isPlaying &&
          _controller.value.position < _controller.value.duration) {
        setState(() {
          _remaining = _controller.value.duration - _controller.value.position;
        });
      } else if (_controller.value.position >= _controller.value.duration) {
        _timer?.cancel();
        if (_completed) return;
        unawaited(_stopRecording());
        setState(() => _completed = true);
      }
    });
  }

  Future<void> _stopRecording() async {
    await _learnerRecorderKey.currentState?.endSession();
  }

  Future<void> _setPlayback(bool play) async {
    final player = _startup.player;
    if (player == null || !player.value.isInitialized) return;
    try {
      if (play) {
        await player.play();
      } else {
        await player.pause();
      }
    } catch (error) {
      debugPrint('Lesson playback control failed: ${error.runtimeType}');
    }
  }

  void _handleFaceDetection(FacePresence presence) {
    if (!mounted || !_ready || !_active || _completed || _presence == presence) return;
    final lostFace = _hasFace && presence != FacePresence.present;
    if (lostFace) unawaited(_stopRecording());
    setState(() {
      _presence = presence;
      _recordingEnded = _recordingEnded || lostFace;
    });
    unawaited(_setPlayback(_hasFace));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted || !_ready || !_active || _completed ||
        state == AppLifecycleState.resumed) {
      return;
    }
    unawaited(_stopRecording());
    setState(() {
      _active = false;
      _recordingEnded = true;
      _presence = FacePresence.checking;
    });
    unawaited(_setPlayback(false));
  }

  void _resume() {
    setState(() => _active = true);
    if (!widget.mode.usesCamera) unawaited(_setPlayback(true));
  }

  String get _statusMessage => switch (_presence) {
    FacePresence.checking => 'Checking camera. Video is paused.',
    FacePresence.present => 'Face visible.',
    FacePresence.absent => 'Paused. Keep your face visible to continue.',
    FacePresence.unavailable =>
      'Camera unavailable. Return to the overview to preview instead.',
  };

  // Helper to format a Duration as mm:ss.
  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    return '${twoDigits(duration.inMinutes.remainder(60))}:${twoDigits(duration.inSeconds.remainder(60))}';
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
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
        title: Text(widget.mode.usesCamera ? 'Practice lesson' : 'Lesson preview'),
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
                    ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        if (!widget.mode.usesCamera)
                          const Padding(
                            padding: EdgeInsets.only(bottom: 12),
                            child: Text('Preview mode. No camera or microphone.',
                              style: TextStyle(color: Colors.white)),
                          ),
                        AspectRatio(
                          aspectRatio: _controller.value.aspectRatio,
                          child: VideoPlayer(_controller),
                        ),
                        const SizedBox(height: 16),
                        LinearProgressIndicator(
                          value: progressValue,
                          semanticsLabel: 'Lesson progress',
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Remaining: ${_formatDuration(_remaining)}',
                          style: const TextStyle(color: Colors.white),
                        ),
                        const SizedBox(height: 16),
                        if (_completed) ...[
                          const Text('Practice complete.',
                            style: TextStyle(color: Colors.white)),
                          const SizedBox(height: 8),
                          FilledButton(
                            onPressed: () => Navigator.of(context).pop(true),
                            child: const Text('Save practice and return'),
                          ),
                        ] else if (!_active)
                          FilledButton(
                            onPressed: _resume,
                            child: const Text('Resume practice'),
                          )
                        else if (widget.mode.usesCamera)
                          Semantics(
                            liveRegion: true,
                            child: Text(_statusMessage,
                              style: const TextStyle(color: Colors.white)),
                          ),
                        if (widget.mode.recordsMedia && _recordingEnded && !_completed)
                          const Padding(
                            padding: EdgeInsets.only(top: 12),
                            child: Text(
                              'Experimental recording will not restart during this practice.',
                              style: TextStyle(color: Colors.white),
                            ),
                          ),
                      ],
                    ),
                    if (widget.mode.usesCamera && _active && !_completed)
                      FaceScanner(onPresence: _handleFaceDetection),
                    if (widget.mode.recordsMedia &&
                        _active && !_completed && !_recordingEnded && _hasFace)
                      LearnerRecorder(
                        key: _learnerRecorderKey,
                        sessionFolder: _sessionFolder,
                      ),
                  ],
                )
              : _startupError == null
                  ? const Center(child: CircularProgressIndicator(
                      color: Colors.white, semanticsLabel: 'Opening the lesson'))
                  : ListView(
                      padding: const EdgeInsets.all(24),
                      children: [
                        Text(_startupError!, style: const TextStyle(color: Colors.white)),
                        const SizedBox(height: 12),
                        const Text('You can go back and preview without a camera.',
                          style: TextStyle(color: Colors.white)),
                        const SizedBox(height: 16),
                        FilledButton(onPressed: _retryStartup, child: const Text('Try again')),
                        OutlinedButton(
                          onPressed: () => Navigator.of(context).maybePop(),
                          child: const Text('Back to overview'),
                        ),
                      ],
                    ),
        ),
      ),
    );
  }
}
