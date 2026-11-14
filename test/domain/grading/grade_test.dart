import 'package:flutter_test/flutter_test.dart';
import 'package:just_study/domain/grading/grade.dart';
import 'package:just_study/domain/models/answer.dart';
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

  test('문제와 답의 종류가 어긋나면 오답', () {
    expect(
      isCorrect(const ClockQuestion(hour24: 15, minute: 5), const ChoiceAnswer(0)),
      isFalse,
    );
  });
}
