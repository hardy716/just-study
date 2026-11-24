import 'package:flutter_test/flutter_test.dart';
import 'package:just_study/domain/generators/question_generator.dart';
import 'package:just_study/domain/models/color_name.dart';
import 'package:just_study/domain/models/question.dart';
import 'package:just_study/domain/models/quiz_type.dart';
import 'package:just_study/ui/quiz/view_models/quiz_viewmodel.dart';
import 'package:just_study/ui/quiz/widgets/quiz_screen.dart';
import 'package:material_ui/material_ui.dart';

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

/// 늘 보라색으로 쓴 「초록」을 내는 생성기. 정답은 0번, 글자 색은 1번 자리다.
class _FixedColorGenerator implements QuestionGenerator {
  @override
  Question next() => const ColorQuestion(
        word: ColorName.green,
        ink: ColorName.purple,
        choices: [
          ColorName.green,
          ColorName.purple,
          ColorName.lime,
          ColorName.red,
          ColorName.sky,
        ],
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

  testWidgets('색깔 고르기도 화면에 뜨고, 글자 색을 고르면 그 힌트가 나온다', (tester) async {
    // quiz_body.dart의 ColorQuestion 분기를 지나가는 유일한 테스트다.
    // 채점·힌트·위젯은 각각 테스트가 있는데, 그 셋을 잇는 switch 한 줄만
    // 아무도 보지 않는다 — 비어 있으면 "열었더니 빈 화면"을 손으로
    // 브라우저를 열어야만 안다.
    await tester.pumpWidget(MaterialApp(
      home: QuizScreen(
        type: QuizType.color,
        viewModel: QuizViewModel(
          generator: _FixedColorGenerator(),
          totalQuestions: 10,
        ),
      ),
    ));

    expect(find.text('초록'), findsOneWidget);

    // 1번 자리가 글자 색(보라)이다 — 가장 흔한 오답.
    await tester.tap(find.byKey(const ValueKey('swatch-1')));
    await tester.pump();

    // 힌트 버튼은 보기 아래라 기본 뷰포트 밖이다(이 파일 60행 참고).
    final hintButton = find.text('힌트 보기');
    await tester.ensureVisible(hintButton);
    await tester.tap(hintButton);
    await tester.pump();

    expect(find.textContaining('글자 색에 끌리셨습니다'), findsOneWidget);
  });
}
