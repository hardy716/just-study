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
}
