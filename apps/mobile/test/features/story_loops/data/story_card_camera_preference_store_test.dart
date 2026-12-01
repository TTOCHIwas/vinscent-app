import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vinscent/features/story_loops/data/story_card_camera_preference_store.dart';

void main() {
  test('처음 사용하는 기기의 촬영 격자는 꺼져 있다', () async {
    final store = SharedPreferencesStoryCardCameraPreferenceStore(
      preferences: _MemoryPreferences(),
    );

    expect(await store.readGridEnabled(), isFalse);
  });

  test('새 저장소 인스턴스에서도 마지막 격자 켜기와 끄기를 복원한다', () async {
    final preferences = _MemoryPreferences();
    final store = SharedPreferencesStoryCardCameraPreferenceStore(
      preferences: preferences,
    );
    await store.writeGridEnabled(true);
    final reopened = SharedPreferencesStoryCardCameraPreferenceStore(
      preferences: preferences,
    );

    expect(await reopened.readGridEnabled(), isTrue);
    await reopened.writeGridEnabled(false);
    expect(await store.readGridEnabled(), isFalse);
  });
}

class _MemoryPreferences implements SharedPreferencesAsync {
  final values = <String, bool>{};

  @override
  Future<bool?> getBool(String key) async => values[key];

  @override
  Future<void> setBool(String key, bool value) async {
    values[key] = value;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
