import 'package:flutter_test/flutter_test.dart';
import 'package:fortuna_lms/core/url_policy.dart';

void main() {
  group('UrlPolicy.classify', () {
    test('opens LMS pages inside the app', () {
      expect(
        UrlPolicy.classify(Uri.parse('https://lms.school-fortuna.ru/')),
        UrlAction.internal,
      );
      expect(
        UrlPolicy.classify(
          Uri.parse('https://lms.school-fortuna.ru/student/courses/1'),
        ),
        UrlAction.internal,
      );
      expect(
        UrlPolicy.classify(Uri.parse('https://lms.school-fortuna.ru/login')),
        UrlAction.internal,
      );
      expect(
        UrlPolicy.classify(Uri.parse('https://lms.school-fortuna.ru/student')),
        UrlAction.internal,
      );
    });

    test('treats material download links as downloads', () {
      for (final path in [
        '/materials/1/download',
        '/materials/28/download/',
        '/materials/12345/download',
      ]) {
        expect(
          UrlPolicy.classify(Uri.parse('https://lms.school-fortuna.ru$path')),
          UrlAction.download,
          reason: path,
        );
      }
      expect(
        UrlPolicy.classify(
          Uri.parse('https://lms.school-fortuna.ru/materials/1/download?x=1'),
        ),
        UrlAction.download,
      );
    });

    test('does not treat arbitrary LMS paths as downloads', () {
      for (final path in [
        '/materials/1',
        '/materials/abc/download',
        '/materials/1/download/extra',
        '/student/materials/1/download',
        '/materials/../1/download',
      ]) {
        expect(
          UrlPolicy.classify(Uri.parse('https://lms.school-fortuna.ru$path')),
          isNot(UrlAction.download),
          reason: path,
        );
      }
    });

    test('sends marketing site and other HTTPS links to external browser', () {
      expect(
        UrlPolicy.classify(Uri.parse('https://school-fortuna.ru/info/')),
        UrlAction.external,
      );
      expect(
        UrlPolicy.classify(
          Uri.parse('https://school-fortuna.ru/politika-konfidencialnosti/'),
        ),
        UrlAction.external,
      );
      expect(
        UrlPolicy.classify(Uri.parse('https://example.org/help')),
        UrlAction.external,
      );
      expect(
        UrlPolicy.classify(Uri.parse('mailto:info@school-fortuna.ru')),
        UrlAction.external,
      );
      expect(
        UrlPolicy.classify(Uri.parse('tel:+79673232321')),
        UrlAction.external,
      );
    });

    test('blocks insecure, credential-bearing and non-standard URLs', () {
      expect(
        UrlPolicy.classify(Uri.parse('http://lms.school-fortuna.ru/login')),
        UrlAction.blocked,
      );
      expect(
        UrlPolicy.classify(Uri.parse('http://school-fortuna.ru/')),
        isNot(UrlAction.internal),
      );
      expect(
        UrlPolicy.classify(Uri.parse('javascript:alert(1)')),
        UrlAction.blocked,
      );
      expect(
        UrlPolicy.classify(Uri.parse('data:text/html,hello')),
        UrlAction.blocked,
      );
      expect(
        UrlPolicy.classify(Uri.parse('file:///etc/passwd')),
        UrlAction.blocked,
      );
      expect(
        UrlPolicy.classify(
          Uri.parse('https://user:pass@lms.school-fortuna.ru/'),
        ),
        UrlAction.blocked,
      );
      expect(
        UrlPolicy.classify(Uri.parse('https://lms.school-fortuna.ru:8443/')),
        UrlAction.blocked,
      );
      expect(
        UrlPolicy.classify(Uri.parse('intent://scan/#Intent')),
        UrlAction.blocked,
      );
    });

    test('validates trusted LMS URLs', () {
      expect(
        UrlPolicy.isTrustedLmsUrl('https://lms.school-fortuna.ru/'),
        isTrue,
      );
      expect(
        UrlPolicy.isTrustedLmsUrl('https://lms.school-fortuna.ru:443/student'),
        isTrue,
      );
      expect(
        UrlPolicy.isTrustedLmsUrl('http://lms.school-fortuna.ru/'),
        isFalse,
      );
      expect(UrlPolicy.isTrustedLmsUrl('https://school-fortuna.ru/'), isFalse);
      expect(UrlPolicy.isTrustedLmsUrl('not a url'), isFalse);
      expect(UrlPolicy.isTrustedLmsUrl(null), isFalse);
      expect(
        UrlPolicy.tryParseHttps('  https://example.org/a  ').toString(),
        'https://example.org/a',
      );
    });
  });
}
