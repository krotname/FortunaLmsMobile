import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'download_assembler.dart';

typedef DirectoryProvider = Future<Directory> Function();

/// Сохраняет скачанные материалы в приватный каталог приложения.
/// Файлы не покидают песочницу и не требуют разрешений хранилища.
class DownloadStore {
  DownloadStore({DirectoryProvider? baseDirectory})
    : _baseDirectory = baseDirectory ?? getApplicationDocumentsDirectory;

  final DirectoryProvider _baseDirectory;

  Future<File> save({
    required Uint8List bytes,
    required String fileName,
  }) async {
    final base = await _baseDirectory();
    final directory = Directory(p.join(base.path, 'downloads'));
    await directory.create(recursive: true);

    final safeName = DownloadAssembler.sanitizeFileName(fileName);
    var file = File(p.join(directory.path, safeName));
    var counter = 1;
    while (await file.exists()) {
      final extension = p.extension(safeName);
      final stem = p.basenameWithoutExtension(safeName);
      file = File(p.join(directory.path, '$stem ($counter)$extension'));
      counter++;
    }
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }
}
