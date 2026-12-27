import 'dart:io';

import 'package:flutter/widgets.dart';

class CloudImageStore {
  static ImageProvider<Object> provider(String path) {
    if (path.startsWith('http')) return NetworkImage(path);
    return FileImage(File(path));
  }

  static Future<void> delete(String? path) async {
    if (path == null || path.isEmpty || path.startsWith('http')) return;
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } catch (_) {}
  }
}
