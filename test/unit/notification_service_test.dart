import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'package:calora/core/services/notification_service.dart';

void main() {
  setUpAll(() {
    tz.initializeTimeZones();
  });

  group('NotificationService timezone resolution', () {
    test('resolves Asia/Jakarta for WIB (+7h) offset', () {
      final loc = NotificationService.resolveMatchingLocation(
        const Duration(hours: 7),
      );
      expect(loc, isNotNull);
      expect(loc!.name, equals('Asia/Jakarta'));
      expect(loc.currentTimeZone.offset, equals(const Duration(hours: 7)));
    });

    test('resolves Asia/Makassar for WITA (+8h) and Asia/Jayapura for WIT (+9h)', () {
      final wita = NotificationService.resolveMatchingLocation(
        const Duration(hours: 8),
      );
      final wit = NotificationService.resolveMatchingLocation(
        const Duration(hours: 9),
      );

      expect(wita?.name, equals('Asia/Makassar'));
      expect(wit?.name, equals('Asia/Jayapura'));
    });

    test('scheduled 08:00 wall-clock stays 08:00 in Asia/Jakarta instead of 08:00 UTC', () {
      final jakarta = NotificationService.resolveMatchingLocation(
        const Duration(hours: 7),
      )!;
      tz.setLocalLocation(jakarta);

      final localTarget = DateTime(2026, 12, 2, 8, 0);
      final tzTarget = tz.TZDateTime.from(localTarget, tz.local);

      expect(tzTarget.hour, equals(8));
      expect(tzTarget.minute, equals(0));
      expect(tzTarget.timeZoneOffset, equals(const Duration(hours: 7)));
    });
  });
}
