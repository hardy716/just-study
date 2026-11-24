import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:just_study/domain/models/difficulty.dart';
import 'package:just_study/ui/core/themes/difficulty_color.dart';
import 'package:material_ui/material_ui.dart';

/// WCAG 명도 대비. 1(같은 색)에서 21(검정과 흰색)까지다.
double contrastRatio(Color a, Color b) {
  final l1 = a.computeLuminance();
  final l2 = b.computeLuminance();
  final hi = math.max(l1, l2);
  final lo = math.min(l1, l2);

  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  test('난이도마다 다른 색을 쓴다', () {
    final backgrounds =
        Difficulty.values.map((d) => difficultyColorOf(d).background).toSet();

    expect(backgrounds, hasLength(Difficulty.values.length));
  });

  test('글자와 배경의 대비가 4.5:1 이상이다', () {
    // 쉰 살 넘은 눈이 읽어야 한다. WCAG AA의 일반 본문 기준을 그대로
    // 적용한다 — 버튼 글씨가 20px이라 큰 글씨 기준(3:1)을 써도 되지만
    // 그 여유를 쓰지 않는다.
    for (final d in Difficulty.values) {
      final c = difficultyColorOf(d);
      final ratio = contrastRatio(c.background, c.foreground);

      expect(
        ratio,
        greaterThanOrEqualTo(4.5),
        reason: '${d.label}: 대비가 ${ratio.toStringAsFixed(2)}:1 뿐이다',
      );
    }
  });

  test('밝은 배경에는 어두운 글씨가 온다', () {
    // 노란 칸에 흰 글씨를 얹는 실수를 막는 가드다.
    for (final d in Difficulty.values) {
      final c = difficultyColorOf(d);
      if (c.background.computeLuminance() <= 0.3) continue;

      expect(
        c.foreground.computeLuminance(),
        lessThan(0.1),
        reason: '${d.label}: 배경이 밝은데 글씨도 밝다',
      );
    }
  });
}
