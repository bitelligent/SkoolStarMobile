import 'dart:typed_data';

import 'package:printing/printing.dart';

/// Hands a PDF to the OS so the user can save it to Files / Drive, open it
/// elsewhere or send it. Returns `false` when it could not be shared.
typedef PdfSaver = Future<bool> Function(Uint8List bytes, String fileName);

Future<bool> sharePdfFile(Uint8List bytes, String fileName) async {
  try {
    return await Printing.sharePdf(bytes: bytes, filename: fileName);
  } on Object {
    return false;
  }
}
