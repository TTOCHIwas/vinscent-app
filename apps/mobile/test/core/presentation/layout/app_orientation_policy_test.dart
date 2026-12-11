// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vinscent/core/presentation/layout/app_orientation_policy.dart';

void main() {
  testWidgets('휴대폰 회전과 폴더블 접힘은 실제 디스플레이 짧은 변으로 판단한다', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final calls = <List<dynamic>>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemChrome.setPreferredOrientations') {
          calls.add(call.arguments as List<dynamic>);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    tester.view.devicePixelRatio = 2.625;
    tester.view.display.size = const Size(2340, 1080);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.display.resetSize);
    await tester.pumpWidget(const AppOrientationPolicy(child: SizedBox()));
    await tester.pump();
    expect(calls, [
      ['DeviceOrientation.portraitUp'],
    ]);
    tester.view.display.size = const Size(1080, 2340);
    await tester.pump();
    expect(calls.length, 1);
    tester.view.display.size = const Size(2400, 1800);
    await tester.pump();
    expect(calls.last, isEmpty);
    tester.view.physicalSize = const Size(800, 1200);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pump();
    expect(calls.length, 2);
    tester.view.display.size = const Size(1080, 2340);
    await tester.pump();
    expect(calls.last, ['DeviceOrientation.portraitUp']);
  });
}
