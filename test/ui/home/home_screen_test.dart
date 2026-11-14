import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:just_study/domain/models/difficulty.dart';
import 'package:just_study/domain/models/quiz_type.dart';
import 'package:just_study/routing/routes.dart';
import 'package:just_study/ui/home/widgets/home_screen.dart';

import '../../support/fake_settings.dart';

/// 어디로 가려 했는지만 받아 두는 라우터. 퀴즈 화면은 세우지 않는다 —
/// 홈이 만드는 **주소**가 이 테스트의 대상이다.
({Widget app, List<String> visited}) harness() {
  final visited = <String>[];

  final router = GoRouter(
    initialLocation: Routes.homePath,
    routes: [
      GoRoute(
        path: Routes.homePath,
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: Routes.quizPath,
        builder: (context, state) {
          visited.add(state.uri.toString());
          return const SizedBox();
        },
      ),
    ],
  );

  return (app: withTheme(MaterialApp.router(routerConfig: router)), visited: visited);
}

void main() {
  testWidgets('유형 버튼 셋과 난이도 셋이 모두 보인다', (tester) async {
    await tester.pumpWidget(harness().app);

    for (final type in QuizType.values) {
      expect(find.text(type.label), findsOneWidget);
    }
    for (final d in Difficulty.values) {
      expect(find.text(d.label), findsOneWidget);
    }
  });

  testWidgets('기본 난이도는 보통이다', (tester) async {
    final h = harness();
    await tester.pumpWidget(h.app);

    await tester.tap(find.text(QuizType.clock.label));
    await tester.pumpAndSettle();

    expect(h.visited.single, '/quiz/clock?level=normal');
  });

  testWidgets('고른 난이도가 주소에 실린다', (tester) async {
    final h = harness();
    await tester.pumpWidget(h.app);

    await tester.tap(find.text(Difficulty.hard.label));
    await tester.pump();
    await tester.tap(find.text(QuizType.memory.label));
    await tester.pumpAndSettle();

    expect(h.visited.single, '/quiz/memory?level=hard');
  });

  testWidgets('난이도를 바꿔도 유형을 누를 때까지는 이동하지 않는다', (tester) async {
    final h = harness();
    await tester.pumpWidget(h.app);

    await tester.tap(find.text(Difficulty.easy.label));
    await tester.pumpAndSettle();

    expect(h.visited, isEmpty);
  });
}
