import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:just_study/domain/generators/color_question_generator.dart';
import 'package:just_study/domain/models/difficulty.dart';

void main() {
  ColorQuestionGenerator gen(Difficulty d) =>
      ColorQuestionGenerator(difficulty: d, random: Random(7));

  test('어느 난이도에서나 보기는 다섯이고 서로 다르다', () {
    for (final d in Difficulty.values) {
      final g = gen(d);

      for (var i = 0; i < 100; i++) {
        final q = g.next();

        expect(q.choices, hasLength(5), reason: '$d');
        expect(q.choices.toSet(), hasLength(5), reason: '$d');
      }
    }
  });

  test('정답은 늘 보기 안에 있다', () {
    for (final d in Difficulty.values) {
      final g = gen(d);

      for (var i = 0; i < 100; i++) {
        final q = g.next();

        expect(q.choices, contains(q.word), reason: '$d');
        expect(q.answerIndex, isNonNegative, reason: '$d');
      }
    }
  });

  test('쉬움은 낱말과 글자 색이 같다', () {
    final g = gen(Difficulty.easy);

    for (var i = 0; i < 100; i++) {
      final q = g.next();

      expect(q.isCongruent, isTrue);
      expect(q.ink, q.word);
    }
  });

  test('보통과 어려움은 낱말과 글자 색이 다르고, 글자 색이 보기에 있다', () {
    // 글자 색이 보기에 없으면 끌릴 자리가 없어 방해가 절반으로 준다.
    for (final d in [Difficulty.normal, Difficulty.hard]) {
      final g = gen(d);

      for (var i = 0; i < 100; i++) {
        final q = g.next();

        expect(q.isCongruent, isFalse, reason: '$d');
        expect(q.choices, contains(q.ink), reason: '$d');
      }
    }
  });

  test('어려움은 정답의 이웃 색을 보기에 넣는다', () {
    final g = gen(Difficulty.hard);

    for (var i = 0; i < 100; i++) {
      final q = g.next();

      expect(q.choices, contains(q.word.neighbor));
    }
  });

  test('보통은 이웃 색을 일부러 넣지는 않는다', () {
    // 우연히 뽑힐 수는 있다. 늘 들어 있으면 보통과 어려움이 같아진다.
    final g = ColorQuestionGenerator(
        difficulty: Difficulty.normal, random: Random(11));
    var withNeighbor = 0;

    for (var i = 0; i < 100; i++) {
      final q = g.next();
      if (q.choices.contains(q.word.neighbor)) withNeighbor++;
    }

    expect(withNeighbor, lessThan(100),
        reason: '보통에서도 늘 이웃이 들어 있으면 어려움과 다를 게 없다');
  });

  test('정답 자리가 한곳에 몰리지 않는다', () {
    // 섞지 않으면 "늘 세 번째"가 되어 색을 안 보고도 풀 수 있다.
    final g = gen(Difficulty.normal);
    final positions = <int>{};

    for (var i = 0; i < 100; i++) {
      positions.add(g.next().answerIndex);
    }

    expect(positions, hasLength(5));
  });
}
