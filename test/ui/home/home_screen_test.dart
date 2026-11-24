import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:just_study/domain/models/difficulty.dart';
import 'package:just_study/domain/models/quiz_type.dart';
import 'package:just_study/routing/routes.dart';
import 'package:just_study/ui/core/themes/quiz_icon.dart';
import 'package:just_study/ui/core/themes/theme.dart';
import 'package:just_study/ui/home/widgets/home_screen.dart';
import 'package:material_ui/material_ui.dart';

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

  return (
    app: withTheme(MaterialApp.router(
      theme: AppTheme.lightTheme,
      routerConfig: router,
    )),
    visited: visited,
  );
}

void main() {
  testWidgets('유형 버튼 다섯과 난이도 셋이 모두 보인다', (tester) async {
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

  testWidgets('단어 기억하기를 누르면 그 주소로 간다', (tester) async {
    final h = harness();
    await tester.pumpWidget(h.app);

    await tester.tap(find.text(Difficulty.easy.label));
    await tester.pump();
    await tester.tap(find.text(QuizType.word.label));
    await tester.pumpAndSettle();

    expect(h.visited.single, '/quiz/word?level=easy');
  });

  testWidgets('순서 기억하기와 단어 기억하기가 서로 다른 주소로 간다', (tester) async {
    // 둘이 같은 문제 클래스를 쓰므로, 주소가 겹치면 조용히 한 과제가 된다.
    // 한쪽만 눌러서는 이것을 못 본다 — 둘 다 눌러 주소를 **비교**해야 한다.
    final a = harness();
    await tester.pumpWidget(a.app);
    await tester.tap(find.text(QuizType.memory.label));
    await tester.pumpAndSettle();

    final b = harness();
    await tester.pumpWidget(b.app);
    await tester.tap(find.text(QuizType.word.label));
    await tester.pumpAndSettle();

    expect(a.visited.single, '/quiz/memory?level=normal');
    expect(b.visited.single, '/quiz/word?level=normal');
    expect(a.visited.single, isNot(b.visited.single));
  });

  testWidgets('다섯 번째 버튼까지 화면 안에 들어온다', (tester) async {
    // 간격을 줄이기 전에는 625px이었다 — 화면(600) 밖이다. 이 테스트는
    // 하네스가 AppTheme를 쓸 때만 뜻이 있다. 테마 없이 재면 버튼이 48px로
    // 그려져 간격을 어떻게 두든 통과한다.
    await tester.pumpWidget(harness().app);

    final last = find.widgetWithText(FilledButton, QuizType.values.last.label);

    expect(tester.getBottomRight(last).dy, lessThan(600),
        reason: '마지막 버튼이 화면 밖이면 스크롤해야 누를 수 있다');
  });

  testWidgets('과제마다 그림이 붙어 있다', (tester) async {
    // 다섯 버튼이 색도 크기도 모양도 같아서 글자를 읽어야만 구분됐다.
    await tester.pumpWidget(harness().app);

    for (final type in QuizType.values) {
      expect(
        find.descendant(
          of: find.widgetWithText(FilledButton, type.label),
          matching: find.byIcon(quizIconOf(type)),
        ),
        findsOneWidget,
        reason: '${type.label} 버튼에 그림이 없다',
      );
    }
  });

  testWidgets('그림이 세로로 같은 자리에 선다', (tester) async {
    // 글자 길이가 제각각이라 가운데 정렬하면 그림이 좌우로 흔들린다.
    // 줄을 이루지 못하면 눈이 훑을 기준선이 없다.
    await tester.pumpWidget(harness().app);

    final xs = {
      for (final type in QuizType.values)
        tester.getTopLeft(find.byIcon(quizIconOf(type))).dx,
    };

    expect(xs.length, 1, reason: '그림의 왼쪽 끝이 서로 다르다: $xs');
  });

  testWidgets('버튼 높이는 줄이지 않았다', (tester) async {
    // 자리를 만든 방법이 "버튼을 작게"가 아니라 "간격을 좁게"여야 한다.
    // 64px은 손가락이 정확하지 않아도 눌리라고 정해 둔 값이다.
    await tester.pumpWidget(harness().app);

    for (final type in QuizType.values) {
      expect(
        tester.getSize(find.widgetWithText(FilledButton, type.label)).height,
        AppTheme.minTapHeight,
        reason: type.label,
      );
    }
  });

  testWidgets('색깔 고르기를 누르면 그 주소로 간다', (tester) async {
    final h = harness();
    await tester.pumpWidget(h.app);

    await tester.tap(find.text(Difficulty.hard.label));
    await tester.pump();
    await tester.tap(find.text(QuizType.color.label));
    await tester.pumpAndSettle();

    expect(h.visited.single, '/quiz/color?level=hard');
  });
}
