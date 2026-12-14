import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

Future<String?> resolveCustomMuazzinFilePath(String mp3Filename) async {
  try {
    final docs = await getApplicationDocumentsDirectory();
    final candidate = File(p.join(docs.path, 'azan_voices', mp3Filename));
    if (await candidate.exists()) {
      return candidate.path;
    }
  } catch (_) {}
  return null;
}
