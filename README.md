# Driving School App

A Flutter proof of concept for driving-school video lessons with camera-based face detection. It contains a local demo login, not production authentication.

Use Flutter 3.29.0 (Dart 3.7). Run `flutter pub get --enforce-lockfile` and `flutter test` for the login tests. They do not use a camera or play the lesson video.

Run `flutter run` on an Android or iOS device to exercise playback, camera permissions and face detection separately. Android's current project configuration uses SDK Platform 35, NDK 28.0.12916984 and JDK 17.
