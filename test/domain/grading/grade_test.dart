import 'package:flutter_test/flutter_test.dart';
import 'package:just_study/domain/grading/grade.dart';
import 'package:just_study/domain/models/answer.dart';
import 'package:just_study/domain/models/color_name.dart';
import 'package:just_study/domain/models/question.dart';

void main() {
  group('시계', () {
    const question = ClockQuestion(hour24: 15, minute: 5);

    test('시와 분이 모두 맞으면 정답', () {
      expect(isCorrect(question, const ClockAnswer(hour: 15, minute: 5)), isTrue);
    });

    test('분이 틀리면 오답', () {
      expect(
          isCorrect(question, const ClockAnswer(hour: 15, minute: 25)), isFalse);
    });

    test('오전·오후가 다르면 오답', () {
      expect(
          isCorrect(question, const ClockAnswer(hour: 3, minute: 5)), isFalse);
    });
  });

  group('덧셈·뺄셈', () {
    const question = ArithmeticQuestion(
      left: 47,
      right: 38,
      isAddition: true,
      choices: [75, 83, 85, 86, 95],
      answerIndex: 2,
    );

    test('정답 위치를 고르면 정답', () {
      expect(isCorrect(question, const ChoiceAnswer(2)), isTrue);
    });

    test('다른 위치를 고르면 오답', () {
      expect(isCorrect(question, const ChoiceAnswer(3)), isFalse);
    });
  });

  group('순서 기억', () {
    const question = MemoryQuestion(
      words: ['사과', '의자', '바다', '연필', '구름'],
      options: ['구름', '의자', '사과', '나무', '바다', '가방', '연필', '창문'],
    );

    test('순서까지 같으면 정답', () {
      expect(
        isCorrect(
            question, const SequenceAnswer(['사과', '의자', '바다', '연필', '구름'])),
        isTrue,
      );
    });

    test('단어는 같지만 순서가 다르면 오답', () {
      expect(
        isCorrect(
            question, const SequenceAnswer(['의자', '사과', '바다', '연필', '구름'])),
        isFalse,
      );
    });

    test('개수가 모자라면 오답', () {
      expect(isCorrect(question, const SequenceAnswer(['사과', '의자'])), isFalse);
    });
  });

  group('단어 기억 (순서 무관)', () {
    const question = MemoryQuestion(
      words: ['사과', '의자', '바다', '연필', '구름'],
      options: ['구름', '의자', '사과', '나무', '바다', '가방', '연필', '창문'],
      ordered: false,
    );

    test('본 순서 그대로 골라도 정답', () {
      expect(
        isCorrect(
            question, const SequenceAnswer(['사과', '의자', '바다', '연필', '구름'])),
        isTrue,
      );
    });

    test('단어가 같으면 순서가 달라도 정답', () {
      expect(
        isCorrect(
            question, const SequenceAnswer(['구름', '연필', '바다', '의자', '사과'])),
        isTrue,
      );
    });

    test('하나라도 다른 단어가 섞이면 오답', () {
      expect(
        isCorrect(
            question, const SequenceAnswer(['사과', '의자', '바다', '연필', '나무'])),
        isFalse,
      );
    });

    test('개수가 모자라면 오답', () {
      expect(isCorrect(question, const SequenceAnswer(['사과', '의자'])), isFalse);
    });

    test('개수가 많으면 오답', () {
      // 화면은 다 고른 순간 제출하므로 지금은 닿지 않는다. 채점이 화면의
      // 그 성질에 기대지 않는다는 것을 고정해 둔다.
      expect(
        isCorrect(
          question,
          const SequenceAnswer(['사과', '의자', '바다', '연필', '구름', '나무']),
        ),
        isFalse,
      );
    });

    test('같은 단어를 두 번 고르면 개수가 맞아도 오답', () {
      // 화면이 중복 선택을 막고 있지만 채점이 거기에 기대지는 않는다.
      expect(
        isCorrect(
            question, const SequenceAnswer(['사과', '사과', '바다', '연필', '구름'])),
        isFalse,
      );
    });

    test('보여준 단어에 중복이 있어도 안 보여준 단어는 통과하지 못한다', () {
      // 생성기는 서로 다른 단어만 뽑으므로 앱에서는 닿지 않는다. 단어
      // 은행을 주입받는 생성기가 있어서 테스트로는 닿고, 그때 옛 구현은
      // 길이가 같고 actual에 중복이 없고 containsAll이 참이라 **틀린
      // 답에 정답을 줬다** — 보여준 적 없는 '연필'이 통과했다.
      const dupes = MemoryQuestion(
        words: ['사과', '사과', '바다'],
        options: ['사과', '바다', '연필', '나무'],
        ordered: false,
      );

      expect(
        isCorrect(dupes, const SequenceAnswer(['사과', '바다', '연필'])),
        isFalse,
      );
    });
  });

  test('문제와 답의 종류가 어긋나면 오답', () {
    expect(
      isCorrect(const ClockQuestion(hour24: 15, minute: 5), const ChoiceAnswer(0)),
      isFalse,
    );
  });

  test('MemoryQuestion은 값으로 같아지지 않는다', () {
    // quiz_body가 Key를 인스턴스 같음으로 만들고, memory_body의
    // didUpdateWidget도 identical로 비교한다. 여기에 `==`를 넣으면 단어가
    // 우연히 같은 다음 문제에서 노출이 건너뛰어진다 — 안 보여준 단어를
    // 맞히라고 하게 되고, 아무 오류도 나지 않는다.
    final a = MemoryQuestion(words: ['사과', '의자'], options: const ['사과', '의자']);
    final b = MemoryQuestion(words: ['사과', '의자'], options: const ['사과', '의자']);

    expect(a == b, isFalse);
  });

  group('색깔 고르기', () {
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

    test('낱말이 말하는 색을 고르면 정답', () {
      expect(isCorrect(question, const ChoiceAnswer(2)), isTrue);
    });

    test('글자에 칠해진 색을 고르면 오답', () {
      // 이 과제에서 가장 흔한 오답이다 — 눈이 먼저 간 쪽을 고른 것이다.
      expect(isCorrect(question, const ChoiceAnswer(0)), isFalse);
    });

    test('엉뚱한 색을 고르면 오답', () {
      expect(isCorrect(question, const ChoiceAnswer(3)), isFalse);
    });
  });
}
