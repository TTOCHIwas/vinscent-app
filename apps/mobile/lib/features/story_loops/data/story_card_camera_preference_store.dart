import 'package:shared_preferences/shared_preferences.dart';

abstract interface class StoryCardCameraPreferenceStore {
  Future<bool> readGridEnabled();

  Future<void> writeGridEnabled(bool enabled);
}

class SharedPreferencesStoryCardCameraPreferenceStore
    implements StoryCardCameraPreferenceStore {
  SharedPreferencesStoryCardCameraPreferenceStore({
    SharedPreferencesAsync? preferences,
  }) : _preferences = preferences;

  static const _gridKey = 'vinscent.story_card.camera_grid_enabled';

  SharedPreferencesAsync? _preferences;

  SharedPreferencesAsync get _client =>
      _preferences ??= SharedPreferencesAsync();

  @override
  Future<bool> readGridEnabled() async {
    return await _client.getBool(_gridKey) ?? false;
  }

  @override
  Future<void> writeGridEnabled(bool enabled) {
    return _client.setBool(_gridKey, enabled);
  }
}
