import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:just_study/domain/models/color_name.dart';
import 'package:just_study/ui/core/themes/quiz_color.dart';
import 'package:just_study/ui/core/themes/theme.dart';
import 'package:material_ui/material_ui.dart';

/// WCAG 명도 대비. 1(같은 색)에서 21(검정과 흰색)까지다.
double contrastRatio(Color a, Color b) {
  final l1 = a.computeLuminance();
  final l2 = b.computeLuminance();
  final hi = math.max(l1, l2);
  final lo = math.min(l1, l2);

  return (hi + 0.05) / (lo + 0.05);
}

/// CIE L*a*b* 색차(ΔE76). 20을 넘으면 한눈에 다른 색으로 보인다.
///
/// 기준을 20이 아니라 **25**로 잡는다. 이것은 지각 상수가 아니라 **분리
/// 기준**이다 — 사고로 가까워진 쌍이 일부러 붙여 놓은 쌍보다 멀어야 한다.
/// 실측으로 의도한 쌍은 23.8~58.3, 사고 쌍은 최소 30.2다. 25는 가장 가까운
/// 의도한 쌍 바로 위에 선다. 30으로 올리면 여유가 0.17뿐이라 반올림에
/// 빨개지고, 20으로 내리면 의도한 쌍보다 가까운 22짜리도 통과한다.
///
/// 명도 대비만으로는 부족하다 — 빨강과 초록은 밝기가 같아도 전혀 다른
/// 색이고, 반대로 짙은 빨강과 짙은 주황은 밝기가 달라도 둘 다 적갈색으로
/// 보인다. 의도하지 않은 혼동 쌍은 이 값으로만 잡힌다.
double deltaE(Color a, Color b) {
  List<double> lab(Color c) {
    double lin(double v) =>
        v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();

    final red = lin(((c.toARGB32() >> 16) & 0xFF) / 255);
    final green = lin(((c.toARGB32() >> 8) & 0xFF) / 255);
    final blue = lin((c.toARGB32() & 0xFF) / 255);

    // D65 백색점. y는 Yn이 1이라 나누지 않는다 — 이 사슬이 가장 자주
    // 틀리는 자리다.
    final x = (0.4124 * red + 0.3576 * green + 0.1805 * blue) / 0.95047;
    final y = 0.2126 * red + 0.7152 * green + 0.0722 * blue;
    final z = (0.0193 * red + 0.1192 * green + 0.9505 * blue) / 1.08883;

    double f(double t) =>
        t > 0.008856 ? math.pow(t, 1 / 3).toDouble() : 7.787 * t + 16 / 116;

    return [116 * f(y) - 16, 500 * (f(x) - f(y)), 200 * (f(y) - f(z))];
  }

  final labA = lab(a);
  final labB = lab(b);

  return math.sqrt(math.pow(labA[0] - labB[0], 2) +
      math.pow(labA[1] - labB[1], 2) +
      math.pow(labA[2] - labB[2], 2));
}

void main() {
  final themes = {
    '라이트': (Brightness.light, AppTheme.lightTheme.colorScheme.surface),
    '다크': (Brightness.dark, AppTheme.darkTheme.colorScheme.surface),
  };

  for (final entry in themes.entries) {
    final (brightness, surface) = entry.value;

    group(entry.key, () {
      test('모든 색에 값이 있고 서로 다르다', () {
        final colors =
            ColorName.values.map((c) => quizColorOf(c, brightness)).toSet();

        expect(colors, hasLength(ColorName.values.length));
      });

      test('낱말이 배경에서 읽힌다 (큰 글씨 3:1)', () {
        // 4.5:1이 아니라 3:1인 이유는 quiz_color.dart의 주석에 있다 —
        // 4.5를 강요하면 라이트의 노랑이 갈색이 된다.
        for (final c in ColorName.values) {
          final ratio = contrastRatio(quizColorOf(c, brightness), surface);

          expect(ratio, greaterThanOrEqualTo(3.0),
              reason: '${c.label}: ${ratio.toStringAsFixed(2)}:1 뿐이다');
        }
      });

      test('이웃 쌍은 밝기가 벌어져 있다', () {
        // 적록 색각 이상이어도 밝기로는 가를 수 있어야 한다. 이것이
        // 없으면 어려움은 색각 이상인 분에게 풀 수 없는 문제가 된다.
        for (final c in ColorName.values) {
          final ratio = contrastRatio(
              quizColorOf(c, brightness), quizColorOf(c.neighbor, brightness));

          expect(ratio, greaterThanOrEqualTo(1.8),
              reason: '${c.label}↔${c.neighbor.label}: '
                  '${ratio.toStringAsFixed(2)}:1 뿐이다');
        }
      });

      test('이웃이 아닌 색끼리는 확실히 다르다', () {
        // 이것이 깨지면 보통이 어려움보다 어려워진다 — 일부러 붙여 놓은
        // 쌍보다 우연히 붙은 쌍이 더 헷갈리게 된다.
        //
        // 건너뛰는 기준이 값이 아니라 **관계**(`a.neighbor == b`)다. 그래서
        // 의도한 쌍이 얼마나 가깝든 상관없이 정확히 그 쌍만 빠진다. 이것이
        // 성립하는 것은 이웃이 대칭이기 때문이고, 그 대칭은
        // `color_name_test.dart`가 지킨다 — 두 파일이 맞물려 있다.
        //
        // 하나씩 expect하지 않고 모아서 한 번에 본다. 색 하나가 움직이면
        // 최대 여덟 쌍이 함께 걸리는데, 첫 번째에서 멈추면 한 색이
        // 움직인 건지 전체가 움직인 건지 알 수 없다.
        final tooClose = <String>[];

        for (final a in ColorName.values) {
          for (final b in ColorName.values) {
            if (a == b || a.neighbor == b) continue;

            final d = deltaE(quizColorOf(a, brightness), quizColorOf(b, brightness));
            if (d < 25.0) {
              tooClose.add('${a.label}↔${b.label}: ΔE ${d.toStringAsFixed(1)}');
            }
          }
        }

        expect(tooClose, isEmpty, reason: tooClose.join('\n'));
      });

      test('이웃 쌍이 너무 멀어지지도 않는다', () {
        // 아래쪽만 막으면 반대로 벌어지는 것을 아무도 못 본다. 빨강과
        // 분홍이 ΔE 80까지 멀어지면 어려움의 혼동이 사라지는데, 테스트는
        // 전부 초록이다 — 어려움이 보통과 같아진 것을 모른 채 지나간다.
        for (final c in ColorName.values) {
          final d = deltaE(
              quizColorOf(c, brightness), quizColorOf(c.neighbor, brightness));

          expect(d, lessThan(65.0),
              reason: '${c.label}↔${c.neighbor.label}: ΔE '
                  '${d.toStringAsFixed(1)} — 헷갈리라고 붙여 놓은 쌍이다');
        }
      });
    });
  }
}
