import 'dart:convert';
import 'dart:typed_data';

class DownloadProtocolException implements Exception {
  const DownloadProtocolException(this.code, this.message);

  final String code;
  final String message;

  @override
  String toString() => 'DownloadProtocolException($code, $message)';
}

/// Собирает файл из base64-фрагментов, которые JavaScript-мост передаёт
/// из WebView. Ограничения защищают память и не дают сохранить произвольный
/// путь: имя файла всегда очищается и используется только как имя внутри
/// каталога загрузок приложения.
class DownloadAssembler {
  static const int maxBytes = 20 * 1024 * 1024;
  static const int maxChunkChars = 400000;

  final Map<String, _PendingDownload> _pending = {};

  bool get hasPending => _pending.isNotEmpty;

  void start({required String id, required int sizeBytes}) {
    if (id.isEmpty || id.length > 80) {
      throw const DownloadProtocolException('BAD_ID', 'invalid download id');
    }
    if (sizeBytes < 0 || sizeBytes > maxBytes) {
      throw const DownloadProtocolException('TOO_LARGE', 'file is too large');
    }
    if (_pending.containsKey(id)) {
      throw const DownloadProtocolException('DUPLICATE', 'duplicate download');
    }
    _pending[id] = _PendingDownload(
      expectedBytes: sizeBytes,
      maxEncodedChars: (maxBytes * 4) ~/ 3 + 16,
    );
  }

  /// Возвращает приблизительное число уже полученных байт.
  int addChunk({required String id, required int seq, required String data}) {
    final pending = _pending[id];
    if (pending == null) {
      throw const DownloadProtocolException('UNKNOWN_ID', 'unknown download');
    }
    if (seq < 0 || seq > 10000) {
      throw const DownloadProtocolException(
        'BAD_SEQ',
        'invalid chunk sequence',
      );
    }
    if (data.length > maxChunkChars) {
      throw const DownloadProtocolException('TOO_LARGE', 'chunk is too large');
    }
    if (pending.chunks.containsKey(seq)) {
      throw const DownloadProtocolException(
        'DUPLICATE_CHUNK',
        'duplicate chunk',
      );
    }
    pending.encodedChars += data.length;
    if (pending.encodedChars > pending.maxEncodedChars) {
      throw const DownloadProtocolException(
        'TOO_LARGE',
        'download is too large',
      );
    }
    pending.chunks[seq] = data;
    return (pending.encodedChars * 3) ~/ 4;
  }

  Uint8List finish(String id) {
    final pending = _pending.remove(id);
    if (pending == null) {
      throw const DownloadProtocolException('UNKNOWN_ID', 'unknown download');
    }
    final keys = pending.chunks.keys.toList()..sort();
    if (keys.isEmpty) {
      if (pending.expectedBytes == 0) return Uint8List(0);
      throw const DownloadProtocolException('INCOMPLETE', 'empty download');
    }
    for (var index = 0; index < keys.length; index++) {
      if (keys[index] != index) {
        throw const DownloadProtocolException(
          'INCOMPLETE',
          'chunks are not contiguous',
        );
      }
    }
    late final Uint8List bytes;
    try {
      bytes = base64Decode(keys.map((key) => pending.chunks[key]!).join());
    } on FormatException {
      throw const DownloadProtocolException('BAD_ENCODING', 'invalid base64');
    }
    if (bytes.length > maxBytes) {
      throw const DownloadProtocolException('TOO_LARGE', 'file is too large');
    }
    if (pending.expectedBytes > 0 && bytes.length != pending.expectedBytes) {
      throw const DownloadProtocolException(
        'SIZE_MISMATCH',
        'unexpected file size',
      );
    }
    return bytes;
  }

  void abort(String id) {
    _pending.remove(id);
  }

  void clear() {
    _pending.clear();
  }

  /// Очищает имя файла, сохраняя кириллицу, пробелы и расширение.
  static String sanitizeFileName(String raw, {String fallback = 'material'}) {
    var name = raw.trim();
    if (name.isEmpty) name = fallback;
    name = name
        .replaceAll(RegExp(r'[\x00-\x1F\x7F]'), '')
        .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    while (name.startsWith('.')) {
      name = name.substring(1).trimLeft();
    }
    while (name.endsWith('.') || name.endsWith(' ')) {
      name = name.substring(0, name.length - 1);
    }
    if (name.isEmpty || name == '.' || name == '..') name = fallback;
    if (name.length > 120) {
      final dot = name.lastIndexOf('.');
      if (dot > 0 && dot >= name.length - 12) {
        final extension = name.substring(dot);
        name = name.substring(0, 120 - extension.length) + extension;
      } else {
        name = name.substring(0, 120);
      }
    }
    return name;
  }
}

class _PendingDownload {
  _PendingDownload({
    required this.expectedBytes,
    required this.maxEncodedChars,
  });

  final int expectedBytes;
  final int maxEncodedChars;
  final Map<int, String> chunks = {};
  int encodedChars = 0;
}
