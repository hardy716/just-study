import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';

import '../data/repositories/settings/settings_repository.dart';
import '../data/repositories/settings/settings_repository_local.dart';
import '../data/services/shared_preferences_service.dart';
import '../domain/generators/question_generator_factory.dart';
import '../ui/core/view_models/theme_viewmodel.dart';

/// 앱의 의존성 목록.
///
/// 공식 구조의 **유일한** 배선 지점이다. 위젯 트리 어디에서도 `new`로
/// 의존성을 만들지 않는다 — 여기 한 곳만 바꾸면 전체 배선이 바뀌고, 그게
/// 테스트에서 가짜를 끼우는 방법이기도 하다. 구현체(`SettingsRepositoryLocal`
/// 등)의 이름을 적는 파일도 여기 하나다.
///
/// [sharedPreferences]만 선택 인자가 아니다 — `SharedPreferences.getInstance()`가
/// 비동기라 여기서 늦게 만들 수 없다. `main()`이 한 번 기다려 넘긴다.
///
/// [factory]는 테스트가 시드 고정 생성기를 끼울 때만 넘긴다.
List<SingleChildWidget> providers({
  required SharedPreferencesService sharedPreferences,
  QuestionGeneratorFactory? factory,
}) =>
    [
      Provider.value(value: sharedPreferences),

      // 기기에 남는 설정. 테마는 계정이 아니라 기기에 묶인다.
      Provider<SettingsRepository>(
        create: (context) => SettingsRepositoryLocal(
          preferences: context.read(),
        ),
      ),

      Provider<QuestionGeneratorFactory>(
        create: (_) => factory ?? const QuestionGeneratorFactory(),
      ),

      // 화면에 묶이지 않는 유일한 ViewModel이라 여기서 만든다. lazy를 끄는
      // 이유는 생성자가 저장된 테마를 읽기 때문이다 — 첫 프레임에 필요하다.
      ChangeNotifierProvider(
        create: (context) => ThemeViewModel(settingsRepository: context.read()),
        lazy: false,
      ),
    ];
