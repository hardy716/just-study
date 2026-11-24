import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:just_study/ui/core/themes/theme.dart';
import 'package:material_ui/material_ui.dart';

/// WCAG 명도 대비. 1(같은 색)에서 21(검정과 흰색)까지다.
///
/// `test/ui/core/difficulty_color_test.dart`의 같은 이름 함수를 그대로
/// 옮겼다 — 그 파일의 것은 private이 아니지만 다른 테스트 파일이라 가져다
/// 쓸 수 없어 똑같이 둔다.
double contrastRatio(Color a, Color b) {
  final l1 = a.computeLuminance();
  final l2 = b.computeLuminance();
  final hi = math.max(l1, l2);
  final lo = math.min(l1, l2);

  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  for (final entry in {
    '밝은': AppTheme.lightTheme,
    '어두운': AppTheme.darkTheme,
  }.entries) {
    final themeName = entry.key;
    final scheme = entry.value.colorScheme;

    test('$themeName 테마: 고른 단어 글자와 바탕의 대비가 4.5:1 이상이다', () {
      // memory_body의 고른 버튼은 onSecondaryContainer 글자를
      // secondaryContainer 바탕에 얹는다. 본문 읽기 기준(WCAG AA 4.5:1)을
      // 적용한다.
      final ratio =
          contrastRatio(scheme.secondaryContainer, scheme.onSecondaryContainer);

      expect(
        ratio,
        greaterThanOrEqualTo(4.5),
        reason: '$themeName 테마: 대비가 ${ratio.toStringAsFixed(2)}:1 뿐이다',
      );
    });

    test('$themeName 테마: 고른 단어 테두리와 바탕의 대비가 3:1 이상이다', () {
      // 채운 색만으로는 상태를 알리는 데 필요한 3:1(WCAG 1.4.11)에 못
      // 미친다(1.23:1) — primary 테두리가 그 몫을 한다. surface를 기준으로
      // 삼는 이유는 버튼이 실제로 그 위에 올라가기 때문이다.
      final ratio = contrastRatio(scheme.primary, scheme.surface);

      expect(
        ratio,
        greaterThanOrEqualTo(3.0),
        reason: '$themeName 테마: 대비가 ${ratio.toStringAsFixed(2)}:1 뿐이다',
      );
    });
  }
}
