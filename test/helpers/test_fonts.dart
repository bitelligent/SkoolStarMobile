import 'dart:io';

import 'package:flutter/services.dart';

/// Widget tests render text in a placeholder font whose glyphs are far wider
/// than real text, which makes layout tests report overflows that never
/// happen on a device. Load the app's own bundled fonts instead, so layout
/// tests measure exactly what users see.
Future<void> loadTestFonts() async {
  Future<void> register(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final path in files) {
      final f = File(path);
      if (!f.existsSync()) continue;
      loader.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await loader.load();
  }

  const fonts = 'assets/fonts';
  await register('Inter', [
    '$fonts/Inter-Regular.ttf',
    '$fonts/Inter-Medium.ttf',
    '$fonts/Inter-SemiBold.ttf',
  ]);
  await register('Fraunces', [
    '$fonts/Fraunces-Light.ttf',
    '$fonts/Fraunces-Regular.ttf',
    '$fonts/Fraunces-LightItalic.ttf',
  ]);
  await register('Outfit', [
    '$fonts/Outfit-Light.ttf',
    '$fonts/Outfit-Regular.ttf',
    '$fonts/Outfit-Medium.ttf',
  ]);

  final root = Platform.environment['FLUTTER_ROOT'];
  if (root == null) return;
  await register('MaterialIcons', [
    '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  ]);
}
