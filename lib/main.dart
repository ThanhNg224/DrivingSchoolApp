import 'package:flutter/material.dart';

import 'features/auth/data/local_demo_auth_repository.dart';
import 'features/auth/domain/demo_auth_repository.dart';
import 'features/lesson/data/device_lesson_session_repository.dart';
import 'features/lesson/domain/lesson_session_repository.dart';
import 'pages/login_screen.dart';
import 'pages/video_screen.dart';

void main() => runApp(const DrivingSchoolApp());

/// Composition root: only this entry point chooses the app's real adapters.
class DrivingSchoolApp extends StatelessWidget {
  const DrivingSchoolApp({
    super.key,
    this.auth = const LocalDemoAuthRepository(),
    this.sessions = const DeviceLessonSessionRepository(),
  });

  final DemoAuthRepository auth;
  final LessonSessionRepository sessions;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Driving School App',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: LoginScreen(
        auth: auth,
        lessonBuilder: (_) => VideoScreen(sessions: sessions),
      ),
      debugShowCheckedModeBanner: false,
    );
  }
}
