import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:just_study/domain/generators/clock_question_generator.dart';
import 'package:just_study/domain/models/difficulty.dart';

void main() {
  ClockQuestionGenerator gen(Difficulty d) =>
      ClockQuestionGenerator(difficulty: d, random: Random(7));

  group('쉬움', () {
    test('12시간제다 — 오전·오후를 보여주지 않고 시는 1..12다', () {
      final g = gen(Difficulty.easy);

      for (var i = 0; i < 200; i++) {
        final q = g.next();

        expect(q.showMeridiem, isFalse);
        expect(q.hour24, inInclusiveRange(1, 12));
        expect(q.hour24, q.displayHour);
        expect(q.isAfternoon, isFalse);
      }
    });

    test('분은 5의 배수다', () {
      final g = gen(Difficulty.easy);

      for (var i = 0; i < 200; i++) {
        expect(g.next().minute % 5, 0);
      }
    });
  });

  group('보통', () {
    test('24시간제다 — 오전·오후를 보여주고 시는 1..23이다', () {
      final g = gen(Difficulty.normal);

      for (var i = 0; i < 200; i++) {
        final q = g.next();

        expect(q.showMeridiem, isTrue);
        expect(q.hour24, inInclusiveRange(1, 23));
      }
    });

    test('분은 5의 배수다', () {
      final g = gen(Difficulty.normal);

      for (var i = 0; i < 200; i++) {
        expect(g.next().minute % 5, 0);
      }
    });

    test('오전과 오후가 모두 나온다', () {
      final g = gen(Difficulty.normal);
      final kinds = {for (var i = 0; i < 50; i++) g.next().isAfternoon};

      expect(kinds, {true, false});
    });
  });

  group('어려움', () {
    test('24시간제이고 분이 1분 단위다', () {
      final g = gen(Difficulty.hard);
      final minutes = <int>{};

      for (var i = 0; i < 300; i++) {
        final q = g.next();

        expect(q.showMeridiem, isTrue);
        expect(q.hour24, inInclusiveRange(1, 23));
        expect(q.minute, inInclusiveRange(0, 59));
        minutes.add(q.minute);
      }

      // 5의 배수가 아닌 분이 실제로 나온다 — 안 나오면 보통과 같다.
      expect(minutes.any((m) => m % 5 != 0), isTrue);
    });
  });

  test('시계에 그릴 숫자는 어느 난이도에서나 1..12다', () {
    for (final d in Difficulty.values) {
      final g = gen(d);
      for (var i = 0; i < 100; i++) {
        expect(g.next().displayHour, inInclusiveRange(1, 12));
      }
    }
  });

  test('같은 시드면 같은 문제가 나온다', () {
    final a = ClockQuestionGenerator(
            difficulty: Difficulty.normal, random: Random(42))
        .next();
    final b = ClockQuestionGenerator(
            difficulty: Difficulty.normal, random: Random(42))
        .next();

    expect(a, b);
  });
}
