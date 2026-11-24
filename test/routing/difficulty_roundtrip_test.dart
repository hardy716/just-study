import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:just_study/domain/generators/question_generator.dart';
import 'package:just_study/domain/models/difficulty.dart';
import 'package:just_study/domain/models/question.dart';
import 'package:just_study/domain/models/quiz_type.dart';
import 'package:just_study/routing/routes.dart';
import 'package:just_study/ui/home/widgets/home_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_settings.dart';
import 'package:just_study/ui/quiz/view_models/quiz_viewmodel.dart';
import 'package:just_study/ui/quiz/widgets/quiz_screen.dart';

class _FixedGenerator implements QuestionGenerator {
  @override
  Question next() => const ArithmeticQuestion(
        left: 47,
        right: 38,
        isAddition: true,
        choices: [75, 83, 85, 86, 95],
        answerIndex: 2,
      );
}

/// 홈과 퀴즈를 모두 세우는 라우터. 난이도가 둘 사이를 오가는지 본다.
Widget harness({int total = 10}) {
  final router = GoRouter(
    initialLocation: Routes.homePath,
    routes: [
      GoRoute(
        path: Routes.homePath,
        builder: (context, state) => HomeScreen(
          initialDifficulty:
              Difficulty.parse(state.uri.queryParameters[Routes.levelQuery]),
        ),
      ),
      GoRoute(
        path: Routes.quizPath,
        builder: (context, state) {
          final difficulty =
              Difficulty.parse(state.uri.queryParameters[Routes.levelQuery]);
          return QuizScreen(
            type: QuizType.values.byName(state.pathParameters['type']!),
            difficulty: difficulty,
            viewModel: QuizViewModel(
              generator: _FixedGenerator(),
              totalQuestions: total,
            ),
          );
        },
      ),
    ],
  );

  return withTheme(MaterialApp.router(routerConfig: router));
}

/// 난이도 칸이 지금 선택돼 있는지. 선택된 칸만 굵은 글씨다.
bool isSelected(WidgetTester tester, Difficulty d) {
  final text = tester.widget<Text>(find.text(d.label));
  return text.style?.fontWeight == FontWeight.w700;
}

void main() {
  testWidgets('그만두고 홈으로 와도 고른 난이도가 남아 있다', (tester) async {
    await tester.pumpWidget(harness());

    await tester.tap(find.text(Difficulty.hard.label));
    await tester.pump();
    await tester.tap(find.text(QuizType.arithmetic.label));
    await tester.pumpAndSettle();

    // 앱바의 닫기 버튼으로 그만둔다.
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    expect(isSelected(tester, Difficulty.hard), isTrue,
        reason: '어려움으로 시작했는데 홈에서 풀려 있다');
    expect(isSelected(tester, Difficulty.normal), isFalse);
  });

  testWidgets('다 풀고 처음으로를 눌러도 고른 난이도가 남아 있다', (tester) async {
    await tester.pumpWidget(harness(total: 1));

    await tester.tap(find.text(Difficulty.easy.label));
    await tester.pump();
    await tester.tap(find.text(QuizType.arithmetic.label));
    await tester.pumpAndSettle();

    await tester.tap(find.text('85')); // 정답 — 한 문제뿐이라 끝난다
    await tester.pumpAndSettle();
    await tester.tap(find.text('처음으로'));
    await tester.pumpAndSettle();

    expect(isSelected(tester, Difficulty.easy), isTrue,
        reason: '쉬움으로 시작했는데 홈에서 풀려 있다');
  });

  testWidgets('주소에 난이도가 없으면 보통이다', (tester) async {
    await tester.pumpWidget(harness());

    expect(isSelected(tester, Difficulty.normal), isTrue);
  });
}
