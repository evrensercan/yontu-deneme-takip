import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

abstract class ShareService {
  Future<void> shareImage(Uint8List png, String fileName);
}

/// Android paylaşım menüsünü açar (Instagram, WhatsApp vb.).
class SharePlusShareService implements ShareService {
  const SharePlusShareService();

  @override
  Future<void> shareImage(Uint8List png, String fileName) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile.fromData(png, mimeType: 'image/png', name: fileName)],
        fileNameOverrides: [fileName],
      ),
    );
  }
}
