import 'package:permission_handler/permission_handler.dart';

Future<bool> requestPermissions({bool includeMicrophone = true}) async {
  final statuses = await [
    Permission.camera,
    if (includeMicrophone) Permission.microphone,
  ].request();
  return statuses.values.every((status) => status.isGranted);
}
