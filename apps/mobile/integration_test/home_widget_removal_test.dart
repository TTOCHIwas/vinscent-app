import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:vinscent/features/home_widgets/data/home_widget_platform_store.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('iOS removes widget keys even when already absent', (
    tester,
  ) async {
    const store = PluginHomeWidgetStore();
    const key = 'widget_test_removal';
    await store.write(key, 'test');
    expect(await store.read(key), 'test');
    await store.remove(key);
    expect(await store.read(key), isNull);
    await store.remove(key);
    expect(await store.read(key), isNull);
  }, skip: !Platform.isIOS);
}
