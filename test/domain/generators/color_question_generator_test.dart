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

  test('쉬움과 보통에는 이웃 쌍이 단 한 번도 나오지 않는다', () {
    // "가끔 나온다"로는 부족하다. 세 단계가 모두 열 색을 쓰던 때는 보통의
    // 44.7%에 이웃 쌍이 우연히 들어가 보통이 절반쯤 어려움이었다. 쉬움·보통이
    // 쌍에서 한쪽씩만 쓰므로 이제 우연히도 불가능하고, 그것을 0으로 못 박는다.
    for (final d in [Difficulty.easy, Difficulty.normal]) {
      final g = ColorQuestionGenerator(difficulty: d, random: Random(11));
      var withNeighbor = 0;

      for (var i = 0; i < 500; i++) {
        final q = g.next();
        if (q.choices.contains(q.word.neighbor)) withNeighbor++;
      }

      expect(withNeighbor, 0, reason: '$d — 보통이 어려움과 같아진다');
    }
  });

  test('쉬움과 보통은 짙은 다섯 색만 쓴다', () {
    // 연보라·하늘처럼 이웃이 있는 밝은 쪽은 어려움 몫이다. 보기에 끼면
    // 거기서부터 색을 가리는 눈을 재게 되는데, 그건 보통이 잴 것이 아니다.
    const plain = {'red', 'orange', 'green', 'blue', 'purple'};

    for (final d in [Difficulty.easy, Difficulty.normal]) {
      final g = ColorQuestionGenerator(difficulty: d, random: Random(3));

      for (var i = 0; i < 200; i++) {
        final q = g.next();

        expect(q.choices.map((c) => c.name).toSet(), plain, reason: '$d');
        expect(plain, contains(q.word.name), reason: '$d 낱말');
        expect(plain, contains(q.ink.name), reason: '$d 글자 색');
      }
    }
  });

  test('어려움은 밝은 쪽 색도 쓴다', () {
    // 어려움만 열 색을 다 쓴다. 안 그러면 쉬움·보통과 보기가 같아진다.
    final g = ColorQuestionGenerator(
        difficulty: Difficulty.hard, random: Random(5));
    const light = {'pink', 'yellow', 'lime', 'sky', 'lavender'};
    var withLight = 0;

    for (var i = 0; i < 200; i++) {
      if (g.next().choices.any((c) => light.contains(c.name))) withLight++;
    }

    expect(withLight, greaterThan(150),
        reason: '어려움인데 짙은 다섯만 나오면 보통과 다를 게 없다');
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
