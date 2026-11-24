import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

abstract class BackupFileService {
  /// Kullanıcı kaydı iptal ederse `false` döner.
  Future<bool> save(String fileName, Uint8List bytes);

  /// Seçilen dosyanın metnini döndürür. İptalde `null` döner.
  Future<String?> open();
}

class FilePickerBackupFileService implements BackupFileService {
  const FilePickerBackupFileService();

  @override
  Future<bool> save(String fileName, Uint8List bytes) async {
    final uri = await FilePicker.saveFile(
      fileName: fileName,
      bytes: bytes,
      mimeType: 'application/json',
      dialogTitle: 'Yedeği kaydet',
    );
    return uri != null;
  }

  @override
  Future<String?> open() async {
    final file = await FilePicker.pickFile(dialogTitle: 'Yedek dosyasını seç');
    if (file == null) return null;
    return utf8.decode(await file.readAsBytes());
  }
}
