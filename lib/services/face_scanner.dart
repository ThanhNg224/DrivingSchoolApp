import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'dart:async';
import 'dart:io';

import '../features/lesson/domain/face_presence.dart';

class FaceScanner extends StatefulWidget {
  final ValueChanged<FacePresence> onPresence;

  const FaceScanner({super.key, required this.onPresence});

  @override
  State<FaceScanner> createState() => _FaceScannerState();
}

class _FaceScannerState extends State<FaceScanner> {
  CameraController? _cameraController;
  late FaceDetector _faceDetector;
  bool _isProcessingFrame = false;
  Timer? _detectionTimer;
  
  @override
  void initState() {
    super.initState();
    _faceDetector = FaceDetector(
      options: FaceDetectorOptions(
        enableContours: true,
        enableClassification: true,
        performanceMode: FaceDetectorMode.fast,
      ),
    );
    _initializeCamera();
  }

  Future<void> _initializeCamera() async {
    try {
      final cameras = await availableCameras();
      if (!mounted) return;
      final frontCamera = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.front,
      );
      
      _cameraController = CameraController(
        frontCamera,
        ResolutionPreset.low, // Lower resolution for faster processing
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );
      
      await _cameraController!.initialize();
      if (!mounted) return;
      
      // Start capturing frames at regular intervals
      _detectionTimer = Timer.periodic(
        const Duration(milliseconds: 1500), // Adjust interval as needed
        (_) => _processCameraImage()
      );
      
      setState(() {});
    } catch (e) {
      debugPrint("Error initializing camera: $e");
      // Report face not detected cause we can't verify
      if (mounted) widget.onPresence(FacePresence.unavailable);
    }
  }

  Future<void> _processCameraImage() async {
    if (_cameraController == null || 
        !_cameraController!.value.isInitialized ||
        _isProcessingFrame) {
      return;
    }
    
    _isProcessingFrame = true;
    XFile? picture;
    try {
      picture = await _cameraController!.takePicture();
      if (!mounted) return;
      final faces = await _faceDetector.processImage(
        InputImage.fromFilePath(picture.path),
      );
      if (mounted) {
        widget.onPresence(faces.isEmpty ? FacePresence.absent : FacePresence.present);
      }
    } catch (error) {
      debugPrint('Face presence check failed: ${error.runtimeType}');
      if (mounted) widget.onPresence(FacePresence.unavailable);
    } finally {
      if (picture != null) {
        try {
          await File(picture.path).delete();
        } on FileSystemException {
          debugPrint('Could not delete a temporary face scan.');
        }
      }
      _isProcessingFrame = false;
    }
  }

  @override
  void dispose() {
    _detectionTimer?.cancel();
    _cameraController?.dispose();
    _faceDetector.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _cameraController?.value.isInitialized == true
        ? Offstage(
            offstage: true,
            child: CameraPreview(_cameraController!),
          )
        : const SizedBox.shrink();
  }
}
