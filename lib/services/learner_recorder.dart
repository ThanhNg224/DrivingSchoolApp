import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as path;

/// Experimental front-camera recorder. Once stopped, it cannot restart.
class LearnerRecorder extends StatefulWidget {
  const LearnerRecorder({super.key, required this.sessionFolder});

  final Directory sessionFolder;

  @override
  LearnerRecorderState createState() => LearnerRecorderState();
}

class LearnerRecorderState extends State<LearnerRecorder> {
  CameraController? _camera;
  Timer? _chunkTimer;
  Future<void> _pending = Future<void>.value();
  bool _ended = false;
  int _chunkIndex = 1;
  late final Directory _folder;

  @override
  void initState() {
    super.initState();
    _folder = widget.sessionFolder;
    unawaited(_enqueue(_initialize));
  }

  Future<void> _enqueue(Future<void> Function() work) {
    _pending = _pending.then((_) async {
      try {
        await work();
      } catch (error) {
        debugPrint('Experimental recording unavailable: ${error.runtimeType}');
      }
    });
    return _pending;
  }

  Future<void> _initialize() async {
    final cameras = await availableCameras();
    if (_ended) return;
    final front = cameras.firstWhere(
      (camera) => camera.lensDirection == CameraLensDirection.front,
    );
    final camera = CameraController(front, ResolutionPreset.low, enableAudio: true);
    _camera = camera;
    await camera.initialize();
    await _startChunk();
  }

  Future<void> _startChunk() async {
    final camera = _camera;
    if (_ended || camera == null || !camera.value.isInitialized) return;
    await camera.startVideoRecording();
    if (_ended) return;
    _chunkTimer = Timer(const Duration(seconds: 10), () {
      unawaited(_enqueue(() async {
        await _saveChunk();
        await _startChunk();
      }));
    });
  }

  Future<void> _saveChunk() async {
    final camera = _camera;
    if (camera == null || !camera.value.isRecordingVideo) return;
    final clip = await camera.stopVideoRecording();
    final name = 'chunk_${_chunkIndex.toString().padLeft(2, '0')}.mp4';
    try {
      await clip.saveTo(path.join(_folder.path, name));
      _chunkIndex++;
    } finally {
      try {
        await File(clip.path).delete();
      } on FileSystemException {
        debugPrint('Could not remove the temporary recording file.');
      }
    }
  }

  Future<void> endSession() {
    if (_ended) return _pending;
    _ended = true;
    _chunkTimer?.cancel();
    return _enqueue(() async {
      final camera = _camera;
      try {
        await _saveChunk();
      } finally {
        _camera = null;
        await camera?.dispose();
      }
    });
  }

  @override
  void dispose() {
    unawaited(endSession());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
