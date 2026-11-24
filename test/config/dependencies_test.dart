// 이 파일이 검증하는 것은 하나다: 앱 안의 모든 `context.read<T>()`가
// [providers]로 **실제로 풀린다**는 것.
//
// kanban-board에서 UseCase 하나가 목록에서 빠졌는데 analyze도 test도 전부
// 초록이었던 사고가 있었다 — 라우트의 `context.read()`는 타입 추론으로
// 조용히 컴파일되고, 화면 테스트는 ViewModel을 손으로 만들어 넣으니 DI
// 목록을 보지 않는다. 실패는 앱을 실행해 그 화면에 들어가는 순간에만
// 나타난다. 그 구멍을 닫는 자리가 여기다.
//
// 아래 목록은 `grep -rn 'context.read' lib/`의 결과를 손으로 옮긴 것이다.
// 새 의존성을 라우트에 추가하고 여기에 넣지 않으면 이 테스트는 막아주지
// 못한다 — 목록 자체는 자동으로 자라지 않는다.

import 'package:flutter_test/flutter_test.dart';
import 'package:just_study/config/dependencies.dart';
import 'package:just_study/data/repositories/settings/settings_repository.dart';
import 'package:just_study/data/services/shared_preferences_service.dart';
import 'package:just_study/domain/generators/question_generator_factory.dart';
import 'package:just_study/ui/core/view_models/theme_viewmodel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late SharedPreferencesService prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferencesService.load();
  });

  testWidgets('라우트가 읽는 타입이 전부 배선돼 있다', (tester) async {
    late BuildContext captured;

    await tester.pumpWidget(MultiProvider(
      providers: providers(sharedPreferences: prefs),
      child: Builder(builder: (context) {
        captured = context;
        return const SizedBox();
      }),
    ));

    expect(() => captured.read<QuestionGeneratorFactory>(), returnsNormally);
    expect(() => captured.read<SettingsRepository>(), returnsNormally);
    expect(() => captured.read<ThemeViewModel>(), returnsNormally);
    expect(() => captured.read<SharedPreferencesService>(), returnsNormally);
  });

  testWidgets('테스트가 가짜 팩토리를 끼울 수 있다', (tester) async {
    const injected = QuestionGeneratorFactory();
    late BuildContext captured;

    await tester.pumpWidget(MultiProvider(
      providers: providers(sharedPreferences: prefs, factory: injected),
      child: Builder(builder: (context) {
        captured = context;
        return const SizedBox();
      }),
    ));

    expect(captured.read<QuestionGeneratorFactory>(), same(injected));
  });
}
