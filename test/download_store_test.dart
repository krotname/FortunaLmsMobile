import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:fortuna_lms/core/download_store.dart';

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('fortuna_lms_store_');
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('saves bytes into private downloads directory', () async {
    final store = DownloadStore(baseDirectory: () async => tempDir);
    final bytes = Uint8List.fromList([1, 2, 3, 4, 5]);
    final file = await store.save(bytes: bytes, fileName: 'схема.svg');
    expect(await file.exists(), isTrue);
    expect(file.path, contains('downloads'));
    expect(file.path.endsWith('схема.svg'), isTrue);
    expect(await file.readAsBytes(), orderedEquals(bytes));
  });

  test('uses unique names for collisions instead of overwriting', () async {
    final store = DownloadStore(baseDirectory: () async => tempDir);
    final first = await store.save(
      bytes: Uint8List.fromList([1]),
      fileName: 'файл.pdf',
    );
    final second = await store.save(
      bytes: Uint8List.fromList([2, 2]),
      fileName: 'файл.pdf',
    );
    final third = await store.save(
      bytes: Uint8List.fromList([3, 3, 3]),
      fileName: 'файл.pdf',
    );
    expect(first.path, isNot(second.path));
    expect(second.path, endsWith('файл (1).pdf'));
    expect(third.path, endsWith('файл (2).pdf'));
    expect(await first.readAsBytes(), [1]);
    expect(await second.readAsBytes(), [2, 2]);
  });

  test(
    'sanitizes hostile names and never escapes downloads directory',
    () async {
      final store = DownloadStore(baseDirectory: () async => tempDir);
      final file = await store.save(
        bytes: Uint8List.fromList([9]),
        fileName: '../../outside.sh',
      );
      final downloads = Directory(
        '${tempDir.path}${Platform.pathSeparator}downloads',
      );
      expect(file.parent.path, downloads.path);
      expect(file.uri.pathSegments.last, isNot('outside.sh'));
      expect(file.path, contains('_'));
      expect(
        File('${tempDir.path}${Platform.pathSeparator}outside.sh').existsSync(),
        isFalse,
      );
    },
  );
}
