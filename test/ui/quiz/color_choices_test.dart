import 'package:flutter_test/flutter_test.dart';
import 'package:just_study/domain/models/answer.dart';
import 'package:just_study/domain/models/color_name.dart';
import 'package:just_study/domain/models/question.dart';
import 'package:just_study/ui/core/themes/quiz_color.dart';
import 'package:just_study/ui/core/themes/theme.dart';
import 'package:just_study/ui/quiz/widgets/color_choices.dart';
import 'package:material_ui/material_ui.dart';

const _question = ColorQuestion(
  word: ColorName.green,
  ink: ColorName.purple,
  choices: [
    ColorName.purple,
    ColorName.yellow,
    ColorName.green,
    ColorName.blue,
    ColorName.red,
  ],
);

Widget _app({List<Answer>? submitted, ThemeData? theme}) => MaterialApp(
      theme: theme ?? AppTheme.lightTheme,
      home: Scaffold(
        body: SingleChildScrollView(
          child: ColorChoices(
            question: _question,
            onSubmit: (a) => submitted?.add(a),
          ),
        ),
      ),
    );

/// `index`번째 동그라미에 칠해진 색.
Color _swatchColor(WidgetTester tester, int index) {
  // 지금 스와치 아래 Container는 하나뿐이라 `.first`는 사실상 없어도 된다.
  // 나중에 바깥을 한 겹 더 감쌀 때 맨 바깥을 집도록 박아 두는 것이다.
  final box = tester.widget<Container>(find
      .descendant(
        of: find.byKey(ValueKey('swatch-$index')),
        matching: find.byType(Container),
      )
      .first);

  return (box.decoration! as BoxDecoration).color!;
}

void main() {
  testWidgets('무엇을 하라는 것인지 화면이 알려 준다', (tester) async {
    // 다른 네 과제는 모두 지시문이 있는데 이것만 빠져 있었다. 낱말 하나와
    // 동그라미 다섯만 보고는 글자를 고르라는 건지 색을 고르라는 건지
    // 알 수 없다 — 인지 저하가 있는 사람에게는 더 그렇다.
    await tester.pumpWidget(_app());

    expect(find.text('글자가 뜻하는 색을 골라 주세요'), findsOneWidget);
  });

  testWidgets('지시문이 낱말보다 위에 있다', (tester) async {
    // 낱말을 읽은 뒤에 지시문을 찾게 되면 순서가 뒤집힌다.
    await tester.pumpWidget(_app());

    final prompt = tester.getTopLeft(find.text('글자가 뜻하는 색을 골라 주세요'));
    final word = tester.getTopLeft(find.text('초록'));

    expect(prompt.dy, lessThan(word.dy));
  });

  testWidgets('낱말이 글자 색으로 칠해져 보인다', (tester) async {
    await tester.pumpWidget(_app());

    final text = tester.widget<Text>(find.text('초록'));

    // 낱말은 '초록'인데 칠해진 색은 보라다. 이 어긋남이 과제의 전부다.
    expect(text.style?.color,
        quizColorOf(ColorName.purple, Brightness.light));
  });

  testWidgets('보기 다섯이 제 색으로 보인다', (tester) async {
    await tester.pumpWidget(_app());

    for (var i = 0; i < _question.choices.length; i++) {
      expect(_swatchColor(tester, i),
          quizColorOf(_question.choices[i], Brightness.light),
          reason: '$i번째 동그라미');
    }
  });

  testWidgets('동그라미를 누르면 그 자리가 답으로 올라간다', (tester) async {
    final submitted = <Answer>[];
    await tester.pumpWidget(_app(submitted: submitted));

    await tester.tap(find.byKey(const ValueKey('swatch-2')));
    await tester.pump();

    expect((submitted.single as ChoiceAnswer).index, 2);
  });

  testWidgets('동그라미가 최소 탭 크기를 지킨다', (tester) async {
    // 색 동그라미는 글자가 없어서 작게 만들기 쉽다. 손가락이 정확하지
    // 않다는 전제는 여기에도 똑같이 적용된다.
    await tester.pumpWidget(_app());

    for (var i = 0; i < _question.choices.length; i++) {
      final size = tester.getSize(find.byKey(ValueKey('swatch-$i')));

      expect(size.height, greaterThanOrEqualTo(AppTheme.minTapHeight));
      expect(size.width, greaterThanOrEqualTo(AppTheme.minTapHeight));
    }
  });

  testWidgets('어두운 테마에서는 다른 색값을 쓴다', (tester) async {
    await tester.pumpWidget(_app(theme: AppTheme.darkTheme));

    expect(_swatchColor(tester, 2),
        quizColorOf(ColorName.green, Brightness.dark));
  });

  testWidgets('동그라미에 색 이름을 붙이지 않는다', (tester) async {
    // 스크린리더에 '초록색'이라고 읽어 주면 색을 못 보는 사람이 글자만
    // 맞춰 풀 수 있게 되고, 그건 이 과제가 재려는 것이 아니다. 자리만
    // 알려 준다. 색을 보지 않고는 풀 수 없는 과제라는 사실은 숨기지 않는다.
    await tester.pumpWidget(_app());

    for (final c in ColorName.values) {
      expect(find.bySemanticsLabel('${c.label}색'), findsNothing);
    }
    expect(find.bySemanticsLabel('3번 보기'), findsOneWidget);
  });
}
