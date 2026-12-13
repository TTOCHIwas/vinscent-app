import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/features/notifications/data/device_push_cleanup.dart';

void main() {
  for (final scenario in ['ok', 'empty', 'lookup', 'rpc', 'both']) {
    test('로그아웃 토큰 해제 $scenario', () async {
      final events = <String>[];
      final cleanup = DevicePushCleanup(
        readToken: () async {
          events.add('lookup');
          if (scenario == 'lookup') throw Exception('lookup');
          return scenario == 'empty' ? null : 'device';
        },
        deactivate: (token) async {
          expect(token, 'device');
          events.add('rpc');
          if (scenario != 'ok') throw Exception('rpc');
        },
        deleteToken: () async {
          events.add('delete');
          if (scenario == 'both') throw Exception('delete');
        },
      );
      if (scenario == 'both') {
        await expectLater(cleanup.run(), throwsException);
      } else {
        await cleanup.run();
      }
      expect(events, [
        'lookup',
        if (!['empty', 'lookup'].contains(scenario)) 'rpc',
        if (scenario != 'ok') 'delete',
      ]);
    });
  }
}
