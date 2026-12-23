import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Сохраняет cookies действующей LMS между запусками приложения.
///
/// Сессионная cookie JSESSIONID выдана сервером без срока жизни и не всегда
/// переживает завершение процесса WebView. Нативное окружение читает cookies
/// из CookieManager/WKHTTPCookieStore и восстанавливает их до первой загрузки.
/// Заголовок хранится только в приватном каталоге приложения и не логируется.
class WebSessionStore {
  WebSessionStore({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel('ru.schoolfortuna.lms/cookies');

  final MethodChannel _channel;

  Future<File> _sessionFile() async {
    final directory = await getApplicationSupportDirectory();
    await directory.create(recursive: true);
    return File(p.join(directory.path, 'web_session_cookie.txt'));
  }

  Future<String?> readSavedHeader() async {
    try {
      final file = await _sessionFile();
      if (!await file.exists()) return null;
      final value = (await file.readAsString()).trim();
      return value.isEmpty ? null : value;
    } catch (_) {
      return null;
    }
  }

  Future<void> saveHeader(String header) async {
    final value = header.trim();
    if (value.isEmpty) return;
    final file = await _sessionFile();
    await file.writeAsString(value, flush: true);
  }

  Future<void> restoreToWebView(String origin) async {
    try {
      final header = await readSavedHeader();
      debugPrint('[FortunaSession] restore savedLen=${header?.length ?? 0}');
      if (header == null) return;
      await _channel.invokeMethod<void>('writeCookies', <String, String>{
        'origin': origin,
        'header': header,
      });
      debugPrint('[FortunaSession] restore done');
    } catch (e) {
      debugPrint('[FortunaSession] restore error $e');
      // Восстановление сессии — оптимизация; при сбое пользователь просто
      // войдёт заново, приложение остаётся работоспособным.
    }
  }

  Future<void> captureFromWebView(String origin) async {
    try {
      final header = await _channel.invokeMethod<String>(
        'readCookies',
        <String, String>{'origin': origin},
      );
      debugPrint('[FortunaSession] capture readLen=${header?.length ?? 0}');
      if (header != null && header.trim().isNotEmpty) {
        await saveHeader(header);
        debugPrint('[FortunaSession] capture saved');
      }
    } catch (e) {
      debugPrint('[FortunaSession] capture error $e');
      // На платформах без канала сохранение пропускается без ошибок.
    }
  }
}
