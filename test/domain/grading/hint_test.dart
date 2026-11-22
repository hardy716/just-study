import 'package:flutter_test/flutter_test.dart';
import 'package:just_study/domain/grading/hint.dart';
import 'package:just_study/domain/models/answer.dart';
import 'package:just_study/domain/models/color_name.dart';
import 'package:just_study/domain/models/question.dart';

void main() {
  group('시계', () {
    // 오후 3시 5분. 시계 바늘은 3과 4 사이, 긴바늘은 1을 가리킨다.
    const afternoon = ClockQuestion(hour24: 15, minute: 5);

    test('아직 틀린 답이 없으면 일반적인 읽는 법을 알려준다', () {
      final hint = hintFor(afternoon);

      expect(hint, contains('짧은바늘'));
      expect(hint, contains('긴바늘'));
    });

    test('바늘 위치는 맞췄는데 오전·오후만 틀리면 그것을 짚는다', () {
      // 3이라고 썼다 — 바늘은 제대로 읽었고 12를 안 더했다.
      final hint = hintFor(afternoon, const ClockAnswer(hour: 3, minute: 5));

      expect(hint, contains('오후'));
      expect(hint, contains('12'));
    });

    test('시를 잘못 읽으면 짧은바늘이 어디 있는지 알려준다', () {
      final hint = hintFor(afternoon, const ClockAnswer(hour: 20, minute: 5));

      expect(hint, contains('짧은바늘'));
      expect(hint, contains('3과 4 사이'));
    });

    test('정각이면 짧은바늘이 정확히 그 숫자를 가리킨다고 알려준다', () {
      const sharp = ClockQuestion(hour24: 9, minute: 0);
      final hint = hintFor(sharp, const ClockAnswer(hour: 3, minute: 0));

      expect(hint, contains('짧은바늘'));
      expect(hint, contains('9를 정확히'));
    });

    test('시는 맞고 분만 틀리면 긴바늘이 가리키는 숫자를 알려준다', () {
      final hint = hintFor(afternoon, const ClockAnswer(hour: 15, minute: 30));

      expect(hint, contains('긴바늘'));
      expect(hint, contains('1을 가리키고'));
      expect(hint, isNot(contains('짧은바늘')));
    });

    test('숫자 하나가 5분이라는 것을 함께 알려준다', () {
      // "3을 가리킨다"만 말하면 3분으로 읽는다 — 15분이다.
      final hint = hintFor(
        const ClockQuestion(hour24: 9, minute: 15),
        const ClockAnswer(hour: 9, minute: 3),
      );

      expect(hint, contains('3을 가리키고'));
      expect(hint, contains('숫자 하나가 5분'));
    });

    test('0분이면 긴바늘은 12를 가리킨다', () {
      const sharp = ClockQuestion(hour24: 9, minute: 0);
      final hint = hintFor(sharp, const ClockAnswer(hour: 9, minute: 25));

      expect(hint, contains('12를 가리키고'));
    });

    test('쉬움에서는 오전·오후 이야기를 꺼내지 않는다', () {
      // 쉬움은 12시간제. 12시 문제에 3이라고 답해도 "12를 더하라"는
      // 말이 나오면 안 된다.
      const easy = ClockQuestion(hour24: 12, minute: 5, showMeridiem: false);
      final hint = hintFor(easy, const ClockAnswer(hour: 3, minute: 5));

      expect(hint, isNot(contains('오후')));
      expect(hint, isNot(contains('오전')));
      expect(hint, isNot(contains('12를 더해')));
      expect(hint, contains('짧은바늘'));
    });

    test('1분 단위면 긴바늘이 어느 두 숫자 사이인지 알려준다', () {
      // 23분 → 긴바늘은 4와 5 사이.
      const hard = ClockQuestion(hour24: 15, minute: 23);
      final hint = hintFor(hard, const ClockAnswer(hour: 15, minute: 25));

      expect(hint, contains('4와 5 사이'));
      // "한 칸"은 숫자 간격인지 작은 눈금인지 알 수 없다. 둘 다 말한다.
      expect(hint, contains('숫자 하나가 5분'));
      expect(hint, contains('작은 눈금 하나가 1분'));
    });

    test('1분 단위에서 0분대는 12와 1 사이로 말한다', () {
      const hard = ClockQuestion(hour24: 9, minute: 3);
      final hint = hintFor(hard, const ClockAnswer(hour: 9, minute: 5));

      expect(hint, contains('12와 1 사이'));
    });

    test('조사가 받침에 맞는다', () {
      // 55분 → 긴바늘이 11을 가리킨다. '십일'은 받침이 있으므로 '을'.
      expect(
        hintFor(const ClockQuestion(hour24: 9, minute: 55),
            const ClockAnswer(hour: 9, minute: 5)),
        contains('11을 가리키고'),
      );
      // 10분 → 2. '이'는 받침이 없으므로 '를'.
      expect(
        hintFor(const ClockQuestion(hour24: 9, minute: 10),
            const ClockAnswer(hour: 9, minute: 5)),
        contains('2를 가리키고'),
      );
    });
  });

  test('덧셈 힌트는 더하는 순서를 알려준다', () {
    final hint = hintFor(const ArithmeticQuestion(
      left: 47,
      right: 38,
      isAddition: true,
      choices: [75, 83, 85, 86, 95],
      answerIndex: 2,
    ));

    expect(hint, contains('일의 자리'));
    expect(hint, contains('더해'));
  });

  test('뺄셈 힌트는 빼는 순서를 알려준다', () {
    final hint = hintFor(const ArithmeticQuestion(
      left: 72,
      right: 25,
      isAddition: false,
      choices: [43, 45, 47, 53, 57],
      answerIndex: 2,
    ));

    expect(hint, contains('일의 자리'));
    expect(hint, contains('빼'));
  });

  test('순서 기억하기 힌트는 첫 단어를 알려준다', () {
    final hint = hintFor(const MemoryQuestion(
      words: ['사과', '의자', '바다', '연필', '구름'],
      options: ['구름', '의자', '사과', '나무', '바다', '가방', '연필', '창문'],
    ));

    // '첫 번째'까지 봐야 한다 — 단어만 보면 순서 없는 쪽 문구도 통과해서,
    // ordered 가지를 지워도 테스트가 초록으로 남는다.
    expect(hint, contains('첫 번째'));
    expect(hint, contains('사과'));
    expect(hint, isNot(contains('의자')));
  });

  test('단어 기억하기 힌트는 순서를 말하지 않는다', () {
    final hint = hintFor(const MemoryQuestion(
      words: ['사과', '의자', '바다', '연필', '구름'],
      options: ['구름', '의자', '사과', '나무', '바다', '가방', '연필', '창문'],
      ordered: false,
    ));

    expect(hint, contains('사과'));
    expect(hint, isNot(contains('의자')));
    expect(hint, isNot(contains('첫 번째')));
  });

  group('색깔 고르기 힌트', () {
    const question = ColorQuestion(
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

    test('아직 틀린 답이 없으면 푸는 법을 알려준다', () {
      final hint = hintFor(question);

      expect(hint, contains('읽은'));
      expect(hint, isNot(contains('초록')), reason: '정답을 말하면 안 된다');
    });

    test('글자 색을 고른 사람에게는 그것을 짚는다', () {
      // 보기 0번이 글자 색(보라)이다. 가장 흔한 오답이라 할 말이 따로 있다.
      final hint = hintFor(question, const ChoiceAnswer(0));

      expect(hint, contains('글자 색'));
      expect(hint, isNot(contains('초록')), reason: '정답을 말하면 안 된다');
    });

    test('엉뚱한 색을 고른 사람에게는 일반적인 말을 한다', () {
      final hint = hintFor(question, const ChoiceAnswer(3));

      expect(hint, isNot(contains('끌리셨습니다')));
      expect(hint, contains('읽은'));
    });
  });
}
