import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'app_state.dart';

/// Backup and restore of everything the user built up: favourites, reading
/// position, khatm plan, dhikr counts, settings. It is one small JSON file the
/// user can keep anywhere (Drive, WhatsApp to himself, the phone's files).
class Backup {
  Backup._();

  static Future<File> writeFile(AppState state) async {
    final dir = await getApplicationDocumentsDirectory();
    final stamp = DateTime.now().toIso8601String().substring(0, 10);
    final file = File('${dir.path}/basair-backup-$stamp.json');
    const encoder = JsonEncoder.withIndent('  ');
    await file.writeAsString(encoder.convert(state.exportData()));
    return file;
  }

  static Future<String> shareFile(AppState state) async {
    final file = await writeFile(state);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/json')],
        subject: 'نسخة احتياطية — رشاد',
        text: 'نسخة احتياطية من تقدّمك في تطبيق رشاد',
      ),
    );
    return file.path;
  }

  /// Reads a backup the user picks and applies it. Returns how many settings
  /// were restored, or null when the user cancelled.
  static Future<int?> restoreFromPicker(AppState state) async {
    final picked = await FilePicker.pickFiles(type: FileType.any);
    if (picked.isEmpty) return null;
    final path = picked.first.path;
    if (path == null) return null;
    final raw = await File(path).readAsString();
    final data = jsonDecode(raw);
    if (data is! Map<String, dynamic>) {
      throw const FormatException('الملف مش نسخة احتياطية من رشاد');
    }
    return state.importData(data);
  }
}
