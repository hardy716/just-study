import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:just_study/domain/generators/memory_question_generator.dart';
import 'package:just_study/domain/models/difficulty.dart';

void main() {
  MemoryQuestionGenerator gen(Difficulty d) =>
      MemoryQuestionGenerator(difficulty: d, random: Random(7));

  const expectedWords = {
    Difficulty.easy: 3,
    Difficulty.normal: 5,
    Difficulty.hard: 7,
  };

  test('난이도마다 외울 단어 수가 다르다', () {
    for (final entry in expectedWords.entries) {
      final g = gen(entry.key);

      for (var i = 0; i < 100; i++) {
        expect(g.next().words, hasLength(entry.value), reason: '${entry.key}');
      }
    }
  });

  test('노출 시간은 어느 난이도에서나 10초다', () {
    for (final d in Difficulty.values) {
      expect(gen(d).next().exposure, const Duration(seconds: 10), reason: '$d');
    }
  });

  test('보기는 외울 단어 + 오답 3개이고 모두 서로 다르다', () {
    for (final entry in expectedWords.entries) {
      final g = gen(entry.key);

      for (var i = 0; i < 100; i++) {
        final q = g.next();

        expect(q.options, hasLength(entry.value + 3), reason: '${entry.key}');
        expect(q.options.toSet(), hasLength(entry.value + 3));
        expect(q.words.toSet(), hasLength(entry.value));
        expect(q.options, containsAll(q.words));
      }
    }
  });

  test('보기 순서가 정답 순서를 그대로 드러내지 않는다', () {
    final g = gen(Difficulty.normal);
    var leaked = 0;

    for (var i = 0; i < 100; i++) {
      final q = g.next();
      if (q.options.take(q.words.length).toList().toString() ==
          q.words.toString()) {
        leaked++;
      }
    }

    expect(leaked, lessThan(5));
  });

  test('단어 목록을 주입하면 거기서만 뽑는다', () {
    final bank = ['가', '나', '다', '라', '마', '바', '사', '아', '자', '차'];
    final g = MemoryQuestionGenerator(
      difficulty: Difficulty.hard,
      random: Random(1),
      words: bank,
    );

    expect(bank, containsAll(g.next().options));
  });

  test('기본은 순서를 묻는 문제다', () {
    for (final d in Difficulty.values) {
      expect(gen(d).next().ordered, isTrue, reason: '$d');
    }
  });

  test('ordered: false면 순서를 묻지 않는 문제를 낸다', () {
    final g = MemoryQuestionGenerator(
      difficulty: Difficulty.easy,
      ordered: false,
      random: Random(7),
    );

    for (var i = 0; i < 100; i++) {
      final q = g.next();

      // 순서만 빠진다 — 단어 수, 보기 수, 노출 시간은 그대로다.
      expect(q.ordered, isFalse);
      expect(q.words, hasLength(3));
      expect(q.options, hasLength(6));
      expect(q.exposure, const Duration(seconds: 10));
    }
  });
}
