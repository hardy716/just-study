import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:just_study/domain/generators/arithmetic_question_generator.dart';
import 'package:just_study/domain/models/difficulty.dart';

void main() {
  ArithmeticQuestionGenerator gen(Difficulty d) =>
      ArithmeticQuestionGenerator(difficulty: d, random: Random(7));

  test('쉬움은 한 자리끼리다', () {
    final g = gen(Difficulty.easy);

    for (var i = 0; i < 200; i++) {
      final q = g.next();

      expect(q.left, inInclusiveRange(1, 9));
      expect(q.right, inInclusiveRange(1, 9));
      expect(q.answer, greaterThanOrEqualTo(0));
    }
  });

  test('보통은 두 자리 ± 한 자리다', () {
    final g = gen(Difficulty.normal);

    for (var i = 0; i < 200; i++) {
      final q = g.next();

      expect(q.left, inInclusiveRange(10, 99));
      expect(q.right, inInclusiveRange(1, 9));
      expect(q.answer, greaterThanOrEqualTo(0));
    }
  });

  test('어려움은 두 자리끼리다', () {
    final g = gen(Difficulty.hard);

    for (var i = 0; i < 200; i++) {
      final q = g.next();

      expect(q.left, inInclusiveRange(10, 99));
      expect(q.right, inInclusiveRange(10, 99));
      expect(q.answer, greaterThanOrEqualTo(0));
    }
  });

  test('어느 난이도에서나 보기는 5개·중복 없음·오름차순이다', () {
    for (final d in Difficulty.values) {
      final g = gen(d);

      for (var i = 0; i < 150; i++) {
        final q = g.next();

        expect(q.choices, hasLength(5), reason: '$d');
        expect(q.choices.toSet(), hasLength(5), reason: '$d');
        expect(q.choices, orderedEquals([...q.choices]..sort()), reason: '$d');
        expect(q.choices[q.answerIndex], q.answer, reason: '$d');
        expect(q.choices.every((c) => c >= 0), isTrue, reason: '$d');
      }
    }
  });

  test('어느 난이도에서나 덧셈과 뺄셈이 모두 나온다', () {
    for (final d in Difficulty.values) {
      final g = gen(d);
      final kinds = {for (var i = 0; i < 50; i++) g.next().isAddition};

      expect(kinds, {true, false}, reason: '$d');
    }
  });
}
