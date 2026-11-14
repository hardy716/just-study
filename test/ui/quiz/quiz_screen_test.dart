import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_study/domain/generators/question_generator.dart';
import 'package:just_study/domain/models/question.dart';
import 'package:just_study/domain/models/quiz_type.dart';
import 'package:just_study/ui/quiz/view_models/quiz_viewmodel.dart';
import 'package:just_study/ui/quiz/widgets/quiz_screen.dart';

/// 늘 47 + 38 을 내는 생성기. 정답은 85, 보기의 2번 자리다.
class _FixedArithmeticGenerator implements QuestionGenerator {
  @override
  Question next() => const ArithmeticQuestion(
        left: 47,
        right: 38,
        isAddition: true,
        choices: [75, 83, 85, 86, 95],
        answerIndex: 2,
      );
}

Widget _app({int total = 10}) => MaterialApp(
      home: QuizScreen(
        type: QuizType.arithmetic,
        viewModel: QuizViewModel(
          generator: _FixedArithmeticGenerator(),
          totalQuestions: total,
        ),
      ),
    );

void main() {
  testWidgets('식과 보기 다섯 개가 보인다', (tester) async {
    await tester.pumpWidget(_app());

    expect(find.text('47 + 38 = ?'), findsOneWidget);
    for (final choice in [75, 83, 85, 86, 95]) {
      expect(find.text('$choice'), findsOneWidget);
    }
    expect(find.text('1 / 10'), findsOneWidget);
  });

  testWidgets('틀리면 안내가 뜨고 힌트 버튼이 생긴다', (tester) async {
    await tester.pumpWidget(_app());

    expect(find.text('힌트 보기'), findsNothing);

    await tester.tap(find.text('75'));
    await tester.pump();

    expect(find.text('다시 한 번 해보세요'), findsOneWidget);
    expect(find.text('힌트 보기'), findsOneWidget);
  });

  testWidgets('힌트를 누르면 도움말이 보인다', (tester) async {
    await tester.pumpWidget(_app());

    await tester.tap(find.text('75'));
    await tester.pump();

    // 힌트 버튼은 보기 다섯 개 아래라 기본 뷰포트(800x600) 밖에 있다.
    // 실제 앱은 SingleChildScrollView라 스크롤되지만 테스트는 올려줘야 한다.
    await tester.ensureVisible(find.text('힌트 보기'));
    await tester.pump();
    await tester.tap(find.text('힌트 보기'));
    await tester.pump();

    expect(find.textContaining('일의 자리'), findsOneWidget);
  });

  testWidgets('정답이면 다음 문제로 넘어간다', (tester) async {
    await tester.pumpWidget(_app());

    await tester.tap(find.text('85'));
    await tester.pump();

    expect(find.text('2 / 10'), findsOneWidget);
  });

  testWidgets('마지막 문제를 맞히면 결과가 보인다', (tester) async {
    await tester.pumpWidget(_app(total: 2));

    await tester.tap(find.text('85'));
    await tester.pump();
    await tester.tap(find.text('85'));
    await tester.pump();

    expect(find.text('다 하셨습니다'), findsOneWidget);
    expect(find.text('2개'), findsOneWidget);
  });

  testWidgets('화면이 사라지면 ViewModel을 끊는다', (tester) async {
    final viewModel = QuizViewModel(generator: _FixedArithmeticGenerator());

    await tester.pumpWidget(MaterialApp(
      home: QuizScreen(type: QuizType.arithmetic, viewModel: viewModel),
    ));
    await tester.pumpWidget(const MaterialApp(home: SizedBox()));

    // dispose된 ChangeNotifier에 리스너를 달면 던진다 — 끊겼다는 증거다.
    expect(() => viewModel.addListener(() {}), throwsFlutterError);
  });
}
