# Driving School App

<img src="assets/images/car.png" alt="Driving School App car icon" width="96" />

A Flutter prototype for **parked, off-road practice**. Watch one bundled driving lesson without a camera, or try a camera-guided session that pauses when no face is detected. Completed practice can be saved on the device.

**Start with Preview without camera.** It plays the same lesson without requesting camera or microphone access. The built-in demo sign-in is local, not a real account.

## What you can try

| Mode or feature | What it does |
| --- | --- |
| Camera-free preview | Plays the bundled video without using the camera or microphone. |
| Camera-guided practice | Requests the front camera when you start. Playback waits for a face, pauses when none is detected, and resumes when detection returns. If the camera is unavailable, go back and choose preview. |
| Experimental recording | Off by default. Opt in before starting camera-guided practice to also request the microphone and attempt to save short audio/video clips. Recording can be unavailable on devices that cannot share the front camera. It does not restart after face loss or backgrounding in the same session. |
| Local practice count | Finish the video and choose **Save practice and return** to update the count and last-completed time. If saving fails, retry or dismiss the unsaved practice. |

Face presence is not proof of identity, attention, driving ability, or certified training. Use the app only while parked or away from the road.

## Privacy and permissions

- The overview does not request any permissions. Preview needs neither sensor. Camera-guided practice without recording uses the front camera only.
- Face detection runs on-device with Google ML Kit. The scanner does not upload face images or use a placeholder verification service; it attempts to remove the temporary still after each scan.
- Practice counts and timestamps, and any successful experimental clips, are stored in the app's documents directory. Use a test device with informed consent, and review or remove recordings before sharing the device.
- **Android:** Camera and microphone permissions remain available for opt-in modes, but the packaged APK declares the hardware optional and does not request shared-media read permissions.
- **iOS:** Camera and microphone purpose strings are checked in to describe exactly which flows use them. The declarations alone do not verify an iOS build or device behavior.

## How the app is organized

The app follows the Flutter App Starter's feature-first approach: presentation, domain contracts, and data adapters are separated where they make testing easier. This is an adaptation, not a full starter port.

```text
main.dart (composition root)
  demo sign-in → lesson overview → lesson player
       │                │                 │
  local demo auth   local progress    session adapter
                                          │
                                 permissions / playback
                                 face scanning / recording
```

- [Composition root](lib/main.dart) wires the real adapters and allows tests to substitute auth, progress storage, and lesson content.
- [Demo sign-in](lib/features/auth/) owns local auth validation; the [login screen](lib/pages/login_screen.dart) renders its state.
- [Lesson feature](lib/features/lesson/) owns mode, session and progress contracts, data adapters, and the [overview](lib/features/lesson/presentation/lesson_overview_page.dart). The [lesson player](lib/pages/video_screen.dart) owns playback and displays startup, face presence, resume, and completion states.
- [Session services](lib/services/) handle permissions, on-device face scanning, and experimental clip recording. Flutter and native plugins stay at the app boundary instead of driving the auth or progress rules.

## Run locally

Use **Flutter 3.29.0** with **Dart 3.7**. For Android, install **JDK 17**, **Android SDK Platform 35**, **Build Tools 34.0.0**, and **NDK 28.0.12916984**, matching the build workflow. For iOS development, use macOS with Xcode and signing appropriate for the target. iOS is not a CI build target here.

```sh
flutter pub get --enforce-lockfile
flutter analyze --no-fatal-infos --no-fatal-warnings
flutter test
flutter run
```

Sign in with demo username `0` and password `0`. Try preview first and verify it opens without a permission prompt. Finish and save, then reopen the app to check the count. On a consented test device, separately check camera denial, face-loss pause and recovery, background/resume, and playback and cleanup of any opted-in clips.

## What CI verifies

The [Flutter test workflow](.github/workflows/flutter-tests.yml) runs static analysis and Flutter tests for demo sign-in, small-screen and large-text overview behavior, navigation, local progress, startup retry, and safe disposal. A separate job builds the Android debug APK and checks its packaged permission and hardware declarations.

That does not replace on-device verification of permission prompts, media playback, ML Kit detection, camera sharing, or microphone recording. iOS build and device behavior are not covered by this workflow.
