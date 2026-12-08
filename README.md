# Driving School App

A Flutter driving-school demo with a bundled practice video. Start a camera-free preview, or choose camera-guided practice that pauses when a face is no longer detected. Finished practice sessions can be saved locally.

## Architecture

The [composition root](lib/main.dart) wires two feature boundaries: [demo sign-in](lib/features/auth/) and [lesson startup](lib/features/lesson/). Widgets render controller state; local auth, device permission/storage, and playback ownership are replaceable in tests. The camera and microphone adapters are kept outside the domain layer. Face presence is checked on-device; transient stills used to check presence are removed after each check.

## Explore the prototype

- [Login screen](lib/pages/login_screen.dart): Local demo validation and entry into the lesson.
- [Lesson screen](lib/pages/video_screen.dart): Video playback, remaining time, permission prompts, and face-detection callbacks.
- [Session services](lib/services/): Camera permissions, face scanning with Google ML Kit, and chunked learner recording to a session folder.

**Camera and microphone use:** The overview does not prompt for permissions. Preview does not use either sensor. Camera-guided practice requests the front camera when started; microphone and clip storage are available only with explicit experimental recording consent. Recording may be unavailable on devices that cannot share a front camera, and it stops without restarting after face loss or backgrounding. Face presence does not verify identity, attention, or completion for regulatory purposes. Practice counts and timestamps stay in app documents. Use only test devices with informed consent.

## Run locally

Use **Flutter 3.29.0** with **Dart 3.7**. For Android, install **SDK Platform 35**, **NDK 28.0.12916984**, and **JDK 17**. For iOS, use macOS with Xcode and an appropriate signing setup.

```sh
flutter pub get --enforce-lockfile
flutter test
flutter run
```

For a device check, sign in with the built-in demo username and password (`0` / `0`). Preview first without permissions; separately test camera-guided pause/resume and opt-in recording with synthetic practice content. Review or remove recordings before sharing the test device.

The [Flutter test workflow](.github/workflows/flutter-tests.yml) covers login, narrow-screen/large-text overview and route behavior, local progress, startup failure/retry, and safe disposal. Native permissions, playback, ML Kit, and recording are outside that automated coverage.
