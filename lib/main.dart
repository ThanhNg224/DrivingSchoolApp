import 'package:flutter/material.dart';

import 'features/auth/data/local_demo_auth_repository.dart';
import 'features/auth/domain/demo_auth_repository.dart';
import 'features/lesson/data/device_lesson_session_repository.dart';
import 'features/lesson/data/local_lesson_progress_repository.dart';
import 'features/lesson/domain/lesson_mode.dart';
import 'features/lesson/domain/lesson_progress_repository.dart';
import 'features/lesson/presentation/lesson_overview_page.dart';
import 'pages/login_screen.dart';
import 'pages/video_screen.dart';

void main() => runApp(const DrivingSchoolApp());

class DrivingSchoolApp extends StatelessWidget {
  const DrivingSchoolApp({
    super.key,
    this.auth = const LocalDemoAuthRepository(),
    this.progress = const LocalLessonProgressRepository(),
    this.lessonBuilder,
  });

  final DemoAuthRepository auth;
  final LessonProgressRepository progress;
  final Widget Function(BuildContext, LessonMode)? lessonBuilder;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Driving School App',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1F5FA8)),
        useMaterial3: true,
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
        ),
      ),
      home: LoginScreen(
        auth: auth,
        lessonBuilder: (_) => LessonOverviewPage(
          progress: progress,
          lessonBuilder: lessonBuilder ?? (_, mode) => VideoScreen(
            sessions: DeviceLessonSessionRepository.forMode(mode),
            mode: mode,
          ),
        ),
      ),
      debugShowCheckedModeBanner: false,
    );
  }
}
