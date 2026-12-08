import 'dart:io';

import 'package:path_provider/path_provider.dart';

Future<Directory> createSessionFolder() async {
  final directory = await getApplicationDocumentsDirectory();
  return Directory('${directory.path}/session_${DateTime.now().microsecondsSinceEpoch}')
      .create(recursive: true);
}
