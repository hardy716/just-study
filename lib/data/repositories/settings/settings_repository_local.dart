import 'package:flutter/material.dart';

import '../../services/shared_preferences_service.dart';
import 'settings_repository.dart';

/// 기기 저장소에 남기는 [SettingsRepository].
///
/// 테마는 계정이 아니라 기기에 묶인다 — 같은 사람이 폰과 태블릿에서
/// 다른 밝기를 원할 수 있고, 이 앱에는 계정 자체가 없다.
class SettingsRepositoryLocal implements SettingsRepository {
  SettingsRepositoryLocal({required SharedPreferencesService preferences})
      : _preferences = preferences;

  final SharedPreferencesService _preferences;

  @override
  ThemeMode? get themeMode => _preferences.themeMode;

  @override
  Future<void> setThemeMode(ThemeMode mode) =>
      _preferences.setThemeMode(mode);
}
