import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:fortuna_lms/core/download_assembler.dart';

void main() {
  group('DownloadAssembler', () {
    test('assembles a binary file from multiple base64 chunks', () {
      final assembler = DownloadAssembler();
      final original = Uint8List.fromList(
        List<int>.generate(700000, (i) => (i * 31 + 7) % 256),
      );
      final encoded = base64Encode(original);
      assembler.start(id: 'dl-1', sizeBytes: original.length);
      var seq = 0;
      var received = 0;
      for (var i = 0; i < encoded.length; i += 262144) {
        final end = i + 262144 < encoded.length ? i + 262144 : encoded.length;
        received = assembler.addChunk(
          id: 'dl-1',
          seq: seq++,
          data: encoded.substring(i, end),
        );
      }
      expect(seq, greaterThan(1));
      expect(received, greaterThan(0));
      final result = assembler.finish('dl-1');
      expect(result.length, original.length);
      expect(result, orderedEquals(original));
      expect(assembler.hasPending, isFalse);
    });

    test('handles an empty file declared as zero bytes', () {
      final assembler = DownloadAssembler();
      assembler.start(id: 'empty', sizeBytes: 0);
      expect(assembler.finish('empty'), isEmpty);
    });

    test('rejects duplicate, missing and malformed chunks', () {
      final assembler = DownloadAssembler();
      assembler.start(id: 'a', sizeBytes: 5);
      assembler.addChunk(id: 'a', seq: 0, data: base64Encode([1, 2, 3]));
      expect(
        () => assembler.addChunk(id: 'a', seq: 0, data: base64Encode([4, 5])),
        throwsA(
          isA<DownloadProtocolException>().having(
            (e) => e.code,
            'code',
            'DUPLICATE_CHUNK',
          ),
        ),
      );
      assembler.start(id: 'b', sizeBytes: 5);
      assembler.addChunk(id: 'b', seq: 1, data: base64Encode([4, 5]));
      expect(
        () => assembler.finish('b'),
        throwsA(
          isA<DownloadProtocolException>().having(
            (e) => e.code,
            'code',
            'INCOMPLETE',
          ),
        ),
      );
      assembler.start(id: 'c', sizeBytes: 5);
      assembler.addChunk(id: 'c', seq: 0, data: 'not-base64!!');
      expect(
        () => assembler.finish('c'),
        throwsA(
          isA<DownloadProtocolException>().having(
            (e) => e.code,
            'code',
            'BAD_ENCODING',
          ),
        ),
      );
    });

    test('rejects size mismatches and oversized payloads', () {
      final assembler = DownloadAssembler();
      assembler.start(id: 'small', sizeBytes: 2);
      assembler.addChunk(id: 'small', seq: 0, data: base64Encode([1, 2, 3]));
      expect(
        () => assembler.finish('small'),
        throwsA(
          isA<DownloadProtocolException>().having(
            (e) => e.code,
            'code',
            'SIZE_MISMATCH',
          ),
        ),
      );
      expect(
        () => assembler.start(
          id: 'big',
          sizeBytes: DownloadAssembler.maxBytes + 1,
        ),
        throwsA(
          isA<DownloadProtocolException>().having(
            (e) => e.code,
            'code',
            'TOO_LARGE',
          ),
        ),
      );
      assembler.start(id: 'overflow', sizeBytes: 5);
      expect(
        () => assembler.addChunk(
          id: 'overflow',
          seq: 0,
          data: 'A' * (DownloadAssembler.maxChunkChars + 1),
        ),
        throwsA(
          isA<DownloadProtocolException>().having(
            (e) => e.code,
            'code',
            'TOO_LARGE',
          ),
        ),
      );
    });

    test('abort and clear drop pending data', () {
      final assembler = DownloadAssembler();
      assembler.start(id: 'x', sizeBytes: 3);
      assembler.abort('x');
      expect(assembler.hasPending, isFalse);
      expect(
        () => assembler.finish('x'),
        throwsA(
          isA<DownloadProtocolException>().having(
            (e) => e.code,
            'code',
            'UNKNOWN_ID',
          ),
        ),
      );
      assembler.start(id: 'y', sizeBytes: 3);
      assembler.clear();
      expect(assembler.hasPending, isFalse);
    });
  });

  group('DownloadAssembler.sanitizeFileName', () {
    test('keeps Cyrillic names and extensions', () {
      expect(
        DownloadAssembler.sanitizeFileName(
          'Программа «Основы Java» (18 академических часов).pdf',
        ),
        'Программа «Основы Java» (18 академических часов).pdf',
      );
    });

    test('strips paths, leading dots and forbidden characters', () {
      final cleaned = DownloadAssembler.sanitizeFileName(
        '..\\..\\secret/файл\u0000:*?"<>|.pdf',
      );
      expect(cleaned.contains('/'), isFalse);
      expect(cleaned.contains('\\'), isFalse);
      expect(cleaned.startsWith('.'), isFalse);
      expect(cleaned, '_.._secret_файл_______.pdf');
    });

    test('falls back for empty or dot-only names', () {
      expect(DownloadAssembler.sanitizeFileName(''), 'material');
      expect(DownloadAssembler.sanitizeFileName('   '), 'material');
      expect(DownloadAssembler.sanitizeFileName('...'), 'material');
      expect(
        DownloadAssembler.sanitizeFileName('', fallback: 'file.pdf'),
        'file.pdf',
      );
    });

    test('truncates long names while keeping the extension', () {
      final longName = '${'a' * 130}.pdf';
      final cleaned = DownloadAssembler.sanitizeFileName(longName);
      expect(cleaned.length, lessThanOrEqualTo(120));
      expect(cleaned.endsWith('.pdf'), isTrue);
    });
  });
}
