import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:just_study/domain/generators/question_generator_factory.dart';
import 'package:just_study/domain/models/difficulty.dart';
import 'package:just_study/domain/models/question.dart';
import 'package:just_study/domain/models/quiz_type.dart';

void main() {
  const factory = QuestionGeneratorFactory();

  test('유형마다 그 유형의 문제를 내는 생성기를 돌려준다', () {
    expect(factory.create(QuizType.clock).next(), isA<ClockQuestion>());
    expect(
        factory.create(QuizType.arithmetic).next(), isA<ArithmeticQuestion>());
    expect(factory.create(QuizType.memory).next(), isA<MemoryQuestion>());
    expect(factory.create(QuizType.word).next(), isA<MemoryQuestion>());
    expect(factory.create(QuizType.color).next(), isA<ColorQuestion>());
  });

  test('시드를 넘기면 같은 문제가 나온다', () {
    final a = QuestionGeneratorFactory(random: Random(42));
    final b = QuestionGeneratorFactory(random: Random(42));

    expect(a.create(QuizType.clock).next(), b.create(QuizType.clock).next());
  });

  test('난이도가 생성기까지 전달된다', () {
    // 쉬움 시계는 오전·오후가 없고, 어려움 기억하기는 단어가 7개다.
    final easyClock =
        factory.create(QuizType.clock, difficulty: Difficulty.easy).next()
            as ClockQuestion;
    expect(easyClock.showMeridiem, isFalse);

    final hardMemory =
        factory.create(QuizType.memory, difficulty: Difficulty.hard).next()
            as MemoryQuestion;
    expect(hardMemory.words, hasLength(7));

    final easyMath = factory
        .create(QuizType.arithmetic, difficulty: Difficulty.easy)
        .next() as ArithmeticQuestion;
    expect(easyMath.left, lessThan(10));
  });

  test('난이도를 주지 않으면 보통이다', () {
    final q = factory.create(QuizType.memory).next() as MemoryQuestion;

    expect(q.words, hasLength(5));
  });

  test('순서 기억하기는 순서를 묻고, 단어 기억하기는 묻지 않는다', () {
    final memory = factory.create(QuizType.memory).next() as MemoryQuestion;
    final word = factory.create(QuizType.word).next() as MemoryQuestion;

    expect(memory.ordered, isTrue);
    expect(word.ordered, isFalse);
  });

  test('단어 기억하기도 난이도마다 단어 수가 다르다', () {
    const counts = {
      Difficulty.easy: 3,
      Difficulty.normal: 5,
      Difficulty.hard: 7,
    };

    for (final entry in counts.entries) {
      final q = factory.create(QuizType.word, difficulty: entry.key).next()
          as MemoryQuestion;

      expect(q.words, hasLength(entry.value), reason: '${entry.key}');
    }
  });

  test('단어 기억하기의 노출 시간도 10초다', () {
    final q = factory.create(QuizType.word, difficulty: Difficulty.hard).next()
        as MemoryQuestion;

    expect(q.exposure, const Duration(seconds: 10));
  });

  test('색깔 고르기는 색 문제를 낸다', () {
    final q = factory.create(QuizType.color).next() as ColorQuestion;

    expect(q.choices, hasLength(5));
    expect(q.choices, contains(q.word));
  });

  test('색깔 고르기도 난이도가 전달된다', () {
    final easy = factory.create(QuizType.color, difficulty: Difficulty.easy)
        .next() as ColorQuestion;
    final hard = factory.create(QuizType.color, difficulty: Difficulty.hard)
        .next() as ColorQuestion;

    expect(easy.isCongruent, isTrue, reason: '쉬움은 글자 색이 낱말과 같다');
    expect(hard.isCongruent, isFalse);
    expect(hard.choices, contains(hard.word.neighbor),
        reason: '어려움은 이웃 색이 보기에 있다');
  });
}
