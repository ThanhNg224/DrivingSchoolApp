# Driving School App

A Flutter prototype that pairs a bundled driving lesson with camera-based face presence detection. The lesson screen is designed to pause when a face is no longer detected and resume when detection returns.

## Architecture

The [composition root](lib/main.dart) wires two feature boundaries: [demo sign-in](lib/features/auth/) and [lesson startup](lib/features/lesson/). Widgets render controller state; local auth, device permission/storage, and playback ownership are replaceable in tests. The camera and microphone adapters are kept outside the domain layer. Face presence is checked on-device; transient stills used to check presence are removed after each check.

## Explore the prototype

- [Login screen](lib/pages/login_screen.dart): Local demo validation and entry into the lesson.
- [Lesson screen](lib/pages/video_screen.dart): Video playback, remaining time, permission prompts, and face-detection callbacks.
- [Session services](lib/services/): Camera permissions, face scanning with Google ML Kit, and chunked learner recording to a session folder.

**Camera and microphone use:** The prototype can record both video and audio during a session. Use it only on a test device with informed consent. Face presence does not verify identity, attention, or completion for regulatory purposes. The local demo login is not suitable for real accounts.

## Run locally

Use **Flutter 3.29.0** with **Dart 3.7**. For Android, install **SDK Platform 35**, **NDK 28.0.12916984**, and **JDK 17**. For iOS, use macOS with Xcode and an appropriate signing setup.

```sh
flutter pub get --enforce-lockfile
flutter test
flutter run
```

For a device check, sign in with the built-in demo username and password (`0` / `0`), grant permissions, and verify playback, pause/resume, and session recordings. Review or remove recordings before sharing the test device.

The [Flutter test workflow](.github/workflows/flutter-tests.yml) covers login validation, permission and storage decisions, startup failure/retry, and safe disposal. Native permissions, playback, ML Kit, and recording are outside that automated coverage.
