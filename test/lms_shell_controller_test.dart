import 'package:flutter_test/flutter_test.dart';
import 'package:fortuna_lms/core/app_config.dart';
import 'package:fortuna_lms/core/lms_shell_controller.dart';

void main() {
  group('LmsShellController', () {
    test('starts loading the LMS home page', () {
      final controller = LmsShellController();
      expect(controller.isLoading, isTrue);
      expect(controller.failure, isNull);
      expect(controller.download, isNull);
      expect(controller.lastUrl, AppConfig.lmsHomeUrl);
      controller.dispose();
    });

    test('tracks navigation lifecycle and progress', () {
      final controller = LmsShellController();
      var notifications = 0;
      controller.addListener(() => notifications++);

      controller.beginNavigation('https://lms.school-fortuna.ru/student');
      expect(controller.isLoading, isTrue);
      expect(controller.progress, 0);
      expect(controller.lastUrl, 'https://lms.school-fortuna.ru/student');

      controller.updateProgress(40);
      expect(controller.progress, 0.4);
      controller.finishNavigation();
      expect(controller.isLoading, isFalse);
      expect(controller.progress, 1);
      expect(controller.failure, isNull);
      expect(notifications, greaterThanOrEqualTo(3));
      controller.dispose();
    });

    test('keeps failure visible even if the error page reports finished', () {
      final controller = LmsShellController();
      controller.beginNavigation('https://lms.school-fortuna.ru/student');
      controller.failNavigation(LmsLoadFailure.offline);
      expect(controller.failure, LmsLoadFailure.offline);
      expect(controller.isLoading, isFalse);

      controller.finishNavigation();
      expect(controller.failure, LmsLoadFailure.offline);

      controller.beginNavigation('https://lms.school-fortuna.ru/login');
      expect(controller.failure, isNull);
      expect(controller.isLoading, isTrue);
      controller.dispose();
    });

    test('normalizes unsafe state URLs to the LMS home', () {
      final controller = LmsShellController();
      controller.beginNavigation('javascript:alert(1)');
      expect(controller.lastUrl, AppConfig.lmsHomeUrl);
      controller.beginNavigation('not a url');
      expect(controller.lastUrl, AppConfig.lmsHomeUrl);
      controller.dispose();
    });

    test('tracks only the active download and ignores stale ids', () {
      final controller = LmsShellController();
      controller.startDownload(id: 'dl-1', name: 'файл.pdf');
      expect(controller.download?.id, 'dl-1');
      expect(controller.download?.name, 'файл.pdf');

      controller.updateDownloadMeta(
        id: 'other',
        name: 'чужой.pdf',
        totalBytes: 999,
      );
      expect(controller.download?.name, 'файл.pdf');
      expect(controller.download?.totalBytes, 0);

      controller.updateDownloadMeta(
        id: 'dl-1',
        name: 'схема.pdf',
        totalBytes: 1000,
      );
      controller.updateDownloadProgress(id: 'other', receivedBytes: 500);
      expect(controller.download?.receivedBytes, 0);
      controller.updateDownloadProgress(id: 'dl-1', receivedBytes: 500);
      expect(controller.download?.receivedBytes, 500);
      controller.updateDownloadProgress(id: 'dl-1', receivedBytes: 2000);
      expect(controller.download?.receivedBytes, 1000);

      controller.clearDownload('other');
      expect(controller.download, isNotNull);
      controller.clearDownload('dl-1');
      expect(controller.download, isNull);
      controller.dispose();
    });
  });
}
