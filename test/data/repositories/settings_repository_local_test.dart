import 'package:flutter_test/flutter_test.dart';
import 'package:just_study/data/repositories/settings/settings_repository_local.dart';
import 'package:just_study/data/services/shared_preferences_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<SettingsRepositoryLocal> repository([
    Map<String, Object> initial = const {},
  ]) async {
    SharedPreferences.setMockInitialValues(initial);
    return SettingsRepositoryLocal(
      preferences: await SharedPreferencesService.load(),
    );
  }

  test('저장한 적이 없으면 null이다', () async {
    expect((await repository()).themeMode, isNull);
  });

  test('저장한 값을 다시 읽는다', () async {
    final repo = await repository();

    await repo.setThemeMode(ThemeMode.dark);

    expect(repo.themeMode, ThemeMode.dark);
  });

  test('앱을 다시 열어도 남아 있다', () async {
    SharedPreferences.setMockInitialValues({});
    final first = SettingsRepositoryLocal(
      preferences: await SharedPreferencesService.load(),
    );
    await first.setThemeMode(ThemeMode.light);

    // 같은 저장소를 새로 연다.
    final second = SettingsRepositoryLocal(
      preferences: await SharedPreferencesService.load(),
    );

    expect(second.themeMode, ThemeMode.light);
  });

  test('알 수 없는 값이 들어 있으면 null로 떨어진다', () async {
    final repo = await repository({'theme_mode': 'nonsense'});

    expect(repo.themeMode, isNull);
  });
}
