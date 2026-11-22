# 색깔 고르기(Stroop) 과제 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 낱말이 말하는 색과 글자에 칠해진 색이 어긋나게 보여 주고, 다섯 개의 색 동그라미 중 **낱말이 말하는 색**을 고르게 하는 다섯 번째 과제를 만든다.

**Architecture:** `domain/`은 `dart:ui`를 쓸 수 없으므로(아키텍처 테스트가 막는다) 문제 모델은 `Color`가 아니라 **색 이름**(`ColorName` enum)을 들고, 색값은 `ui/core/themes/quiz_color.dart`가 테마별로 붙인다 — `difficultyColorOf`와 같은 자리, 같은 이유다. 답은 새 타입을 만들지 않고 `ChoiceAnswer(index)`를 그대로 쓴다(덧셈과 뺄셈과 똑같다).

**Tech Stack:** Flutter 3.41 / Dart 3 · provider · go_router · flutter_test

---

## 과제 정의

보라색으로 칠해진 낱말 **「초록」**이 보이고, 보기는 색 동그라미 다섯이다. **초록 동그라미**를 고르면 정답이다 — 고르는 것은 **글자의 뜻**이고, 글자에 칠해진 색은 방해 요소다.

| 난이도 | 글자 색 | 보기 구성 |
|---|---|---|
| 쉬움 | 뜻과 **같다**(초록 낱말이 초록으로 칠해짐) | 정답 + 무작위 4 |
| 보통 | 뜻과 **다르다** | 정답 + **글자 색** + 무작위 3 |
| 어려움 | 뜻과 **다르다** | 정답 + 글자 색 + **정답의 이웃 색** + 무작위 |

보기는 **세 난이도 모두 5개**다. 틀리면 넘어가지 않는 규칙, 한 세션 10문제는 다른 과제와 같다.

---

## 색 팔레트 — 먼저 읽을 것

이 과제의 어려운 부분은 로직이 아니라 색이다. 세 가지를 동시에 만족해야 한다.

1. **낱말이 읽혀야 한다.** 글자가 잉크 색으로 칠해지므로, 열 색 전부가 그 테마 배경에서 읽혀야 한다.
2. **이웃 쌍은 색조가 가깝되 밝기가 달라야 한다.** 어려움의 혼동이 여기서 나온다. 동시에, 적록 색각 이상(남성 약 8%)인 분도 **밝기로는** 가를 수 있어야 한다.
3. **이웃이 아닌 쌍은 확실히 달라야 한다.** 의도하지 않은 혼동이 생기면 보통 난이도가 어려움보다 어려워진다.

아래 값은 전부 계산해서 고른 것이다. 라이트는 배경 `#F8F9FF`, 다크는 `#111418` 기준이다(`ColorScheme.fromSeed(#2E5C8A)`가 만드는 실제 값).

### 라이트 테마

| 이웃 쌍 | 어두운 쪽 | 배경 대비 | 밝은 쪽 | 배경 대비 | 쌍 사이 |
|---|---|---|---|---|---|
| 빨강 · 분홍 | `#8E0000` | 9.29:1 | `#D81B60` | 4.71:1 | 1.97:1 |
| 주황 · 노랑 | `#824600` | 7.07:1 | `#9A7D00` | 3.77:1 | 1.88:1 |
| 초록 · 연두 | `#145A17` | 7.98:1 | `#4E8C1E` | 3.92:1 | 2.03:1 |
| 파랑 · 하늘 | `#0A3D91` | 9.57:1 | `#0277BD` | 4.57:1 | 2.09:1 |
| 보라 · 연보라 | `#4A148C` | 11.29:1 | `#9035C9` | 5.65:1 | 2.00:1 |

### 다크 테마

| 이웃 쌍 | 어두운 쪽 | 배경 대비 | 밝은 쪽 | 배경 대비 | 쌍 사이 |
|---|---|---|---|---|---|
| 빨강 · 분홍 | `#E53935` | 4.37:1 | `#FF9EC4` | 9.62:1 | 2.20:1 |
| 주황 · 노랑 | `#E07A1F` | 6.13:1 | `#FFE066` | 14.16:1 | 2.31:1 |
| 초록 · 연두 | `#3EA14A` | 5.63:1 | `#B9F07A` | 13.90:1 | 2.47:1 |
| 파랑 · 하늘 | `#4D8FE8` | 5.64:1 | `#9FDCFF` | 12.45:1 | 2.21:1 |
| 보라 · 연보라 | `#A765E0` | 4.91:1 | `#D2A2FA` | 9.05:1 | 1.84:1 |

이웃이 아닌 쌍의 최소 색차는 라이트 ΔE 30.2(파랑↔보라), 다크 ΔE 33.6(파랑↔연보라)이다. 의도한 이웃 쌍의 색차는 23.8~58.3이다.

**ΔE가 의도한 쌍과 사고를 갈라 주지는 않는다.** 라이트에서 의도한 주황↔노랑이 29.8, 파랑↔하늘이 29.4인데 가장 가까운 사고 쌍이 30.2다 — 0.35밖에 차이가 없다. 둘을 실제로 가르는 것은 **밝기**다: 의도한 쌍은 색조가 붙어 있으면서도 전부 명도 대비 1.8:1 이상이고, 사고 쌍은 그 조건을 맞출 이유가 없다. ΔE 검사는 "우연히 너무 가까운 쌍이 없는지"를 보는 하한선일 뿐이다.

**기준을 4.5:1이 아니라 3:1로 잡는다.** 이 저장소는 난이도 색에서 "큰 글씨 기준(3:1)을 써도 되지만 그 여유를 쓰지 않는다"고 적어 두었다. 여기서는 쓴다. 낱말은 56px 굵은 글씨라 WCAG의 큰 글씨 기준에 확실히 들어가고, 4.5:1을 강요하면 라이트 테마의 노랑이 `#7A6400` 언저리로 내려가 **갈색과 구별되지 않는다** — 색을 고르는 과제에서 색을 못 알아보게 만들면 기준을 지킨 의미가 없다. 대신 그 결정을 테스트와 주석에 적어 둔다.

**라이트 테마의 노랑(`#9A7D00`)은 짙은 금색으로 보인다.** 배경이 거의 흰색이라 어쩔 수 없다. 다크에서는 `#FFE066`으로 제대로 노랗다.

---

## File Structure

| 파일 | 하는 일 |
|---|---|
| `lib/domain/models/color_name.dart` | **새로** — 색 이름 열 가지와 이웃 관계. 순수 Dart |
| `lib/ui/core/themes/quiz_color.dart` | **새로** — 색 이름 → 실제 색. 테마별 두 벌 |
| `lib/domain/models/question.dart` | `ColorQuestion` 추가 |
| `lib/domain/grading/grade.dart` | 채점 한 줄 |
| `lib/domain/grading/hint.dart` | 힌트 분기 |
| `lib/ui/quiz/widgets/color_choices.dart` | **새로** — 낱말 하나와 동그라미 다섯 |
| `lib/ui/quiz/widgets/quiz_body.dart` | 화면 연결 한 가지 |
| `lib/domain/generators/color_question_generator.dart` | **새로** — 난이도별 문제 생성 |
| `lib/domain/generators/question_generator_factory.dart` | 배선 |
| `lib/domain/models/quiz_type.dart` | `color('색깔 고르기')` 추가 |
| `lib/ui/home/widgets/home_screen.dart` | 버튼이 다섯이 되면서 줄 간격 조정 |

**손대지 않는 것:** `lib/routing/`(주소는 `QuizType.name`으로 조립된다), `lib/domain/models/answer.dart`(`ChoiceAnswer`를 그대로 쓴다), `lib/ui/quiz/view_models/`.

---

## 실행 순서와 한 가지 제약

번호 순이다. 다만 **Task 3이 왜 큰지**를 먼저 알아야 한다.

`hintFor`(`hint.dart:12`)와 `quiz_body.dart:72`의 `switch`는 sealed `Question`에 대해 **exhaustive**다 — `default`가 없다. 그래서 `ColorQuestion`을 `question.dart`에 추가하는 순간 두 파일이 **컴파일되지 않는다.** 모델만 따로 커밋할 수 없고, 모델·힌트·화면 연결·화면 위젯이 한 덩어리여야 한다. Task 3이 그 덩어리다.

(`isCorrect`는 `_ => false`가 있어서 깨지지는 않는다. 그래서 더 위험하다 — 고치는 것을 잊으면 **모든 색 문제가 조용히 오답**이 된다. Task 3의 테스트가 그것을 잡는다.)

**`domain/` 파일의 주석에 금지어를 쓰지 마라.** `layer_rule_test.dart:52`는
import 줄만 보는 것이 아니라 **모든 줄**에서 `dart:ui`와 `package:flutter/`를
찾는다. 주석에 "`dart:ui`를 쓸 수 없다"고 적는 것만으로 그 테스트가 빨개진다.
`lib/domain/` 아래 파일에서는 "순수 Dart다" 같은 표현으로 돌려 적는다.
(Task 1에서 실제로 걸렸다.)

**누적 테스트 개수는 적지 않는다.** 지난 계획에서 그 숫자가 네 번 틀렸고, 그때마다 남은 태스크를 전부 고쳐야 했다. 각 태스크는 **자기 파일의 개수**만 적고, 전체 개수는 Task 8에서 한 번 세어 README에 적는다.

---

## Task 1: 색 이름과 이웃 관계

**Files:**
- Create: `lib/domain/models/color_name.dart`
- Test: `test/domain/models/color_name_test.dart`

- [ ] **Step 1: Write the failing test**

`test/domain/models/color_name_test.dart`를 새로 만든다.

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:just_study/domain/models/color_name.dart';

void main() {
  test('색이 열 가지다', () {
    expect(ColorName.values, hasLength(10));
  });

  test('한글 이름이 서로 다르다 — 낱말로 화면에 뜬다', () {
    expect(ColorName.values.map((c) => c.label).toSet(), hasLength(10));
  });

  test('이웃은 서로를 가리킨다', () {
    // 짝이 어긋나면 어려움에서 "정답의 이웃"과 "이웃의 정답"이 달라진다.
    for (final c in ColorName.values) {
      expect(c.neighbor.neighbor, c, reason: '${c.label}의 짝이 어긋난다');
    }
  });

  test('자기 자신이 이웃인 색은 없다', () {
    for (final c in ColorName.values) {
      expect(c.neighbor, isNot(c), reason: '${c.label}');
    }
  });

  test('이웃 관계가 다섯 쌍으로 갈라진다', () {
    // 열 색이 두 개씩 짝을 이뤄야 한다. 셋이 물리면 어려움의 오답
    // 구성이 난이도마다 달라진다.
    final pairs = {
      for (final c in ColorName.values)
        {c.name, c.neighbor.name}.toList()..sort()
    }.map((p) => p.join('-')).toSet();

    expect(pairs, hasLength(5));
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/domain/models/color_name_test.dart`
Expected: 컴파일 실패 — `Error when reading 'lib/domain/models/color_name.dart': No such file or directory`

- [ ] **Step 3: Write the enum**

`lib/domain/models/color_name.dart`를 새로 만든다.

```dart
/// 과제에 쓰는 색 이름 열 가지.
///
/// **색값은 여기 없다.** 이름만 들고, 실제 색은 `ui/core/themes/quiz_color.dart`
/// 가 테마에 맞춰 붙인다 — `Difficulty`와 `difficultyColorOf`가 갈라져
/// 있는 것과 같은 이유다. 이 계층을 순수 Dart로 두어야 위젯 없이 테스트할 수
/// 있기 때문이다.
///
/// 열 가지를 **다섯 쌍**으로 묶었다. 쌍 안의 둘은 색조가 이웃이라
/// 어려움에서 함께 내면 헷갈리고, 대신 밝기를 벌려 뒀다 — 적록 색각
/// 이상인 분도 밝기로는 가를 수 있게 하기 위해서다. 그 밝기 차이는
/// 색값에 들어 있으므로 `quiz_color_test.dart`가 지킨다.
enum ColorName {
  red('빨강'),
  pink('분홍'),
  orange('주황'),
  yellow('노랑'),
  green('초록'),
  lime('연두'),
  blue('파랑'),
  sky('하늘'),
  purple('보라'),
  lavender('연보라');

  const ColorName(this.label);

  /// 화면에 낱말로 뜨는 한글 이름.
  final String label;

  /// 색조가 가장 가까운 색. 어려움에서 오답으로 끼워 넣는다.
  ///
  /// 서로를 가리킨다(`a.neighbor.neighbor == a`). 어긋나면 "정답의
  /// 이웃"과 "이웃의 정답"이 달라져 난이도가 색마다 들쭉날쭉해진다.
  ColorName get neighbor => switch (this) {
        ColorName.red => ColorName.pink,
        ColorName.pink => ColorName.red,
        ColorName.orange => ColorName.yellow,
        ColorName.yellow => ColorName.orange,
        ColorName.green => ColorName.lime,
        ColorName.lime => ColorName.green,
        ColorName.blue => ColorName.sky,
        ColorName.sky => ColorName.blue,
        ColorName.purple => ColorName.lavender,
        ColorName.lavender => ColorName.purple,
      };
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/domain/models/color_name_test.dart`
Expected: PASS — 5개

- [ ] **Step 5: Confirm `domain/`이 깨끗한지**

Run: `flutter test test/architecture/layer_rule_test.dart`
Expected: PASS — 6개. 특히 `'domain/은 Flutter에 의존하지 않는다'`가 초록이어야 한다.

- [ ] **Step 6: Commit**

```bash
git add lib/domain/models/color_name.dart test/domain/models/color_name_test.dart
git commit -m "feat: 색 이름 열 가지와 이웃 관계"
```

---

## Task 2: 팔레트

**Files:**
- Create: `lib/ui/core/themes/quiz_color.dart`
- Test: `test/ui/core/quiz_color_test.dart`

- [ ] **Step 1: Write the failing test**

`test/ui/core/quiz_color_test.dart`를 새로 만든다. `difficulty_color_test.dart`의 모양을 따른다 — 그 파일의 `contrastRatio`는 그쪽 파일 안에 있으므로 여기에 다시 적는다(테스트끼리 import하지 않는다).

```dart
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_study/domain/models/color_name.dart';
import 'package:just_study/ui/core/themes/quiz_color.dart';
import 'package:just_study/ui/core/themes/theme.dart';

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
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/ui/core/quiz_color_test.dart`
Expected: 컴파일 실패 — `Error when reading 'lib/ui/core/themes/quiz_color.dart'`

- [ ] **Step 3: Write the palette**

`lib/ui/core/themes/quiz_color.dart`를 새로 만든다.

```dart
import 'package:flutter/material.dart';

import '../../../domain/models/color_name.dart';

/// 색 이름에 실제 색을 붙인다.
///
/// `domain/`이 `dart:ui`를 모르기 때문에 이 자리가 따로 있다 —
/// `Difficulty`와 `difficultyColorOf`가 갈라져 있는 것과 같다.
///
/// **테마마다 두 벌이다.** 낱말이 이 색으로 칠해져 화면에 뜨므로, 라이트
/// 에서는 전부 배경보다 어두워야 하고 다크에서는 전부 밝아야 한다. 한 벌로
/// 맞추려 하면 둘 다 만족하는 좁은 띠에 열 색을 욱여넣게 되어, 이웃 쌍의
/// 밝기 차이가 사라진다.
///
/// 기준을 4.5:1이 아니라 **3:1**로 잡았다. `difficulty_color.dart`는 "큰
/// 글씨 기준을 써도 되지만 그 여유를 쓰지 않는다"고 적었는데, 여기서는
/// 쓴다. 낱말은 56px 굵은 글씨라 큰 글씨 기준에 확실히 들어가고, 4.5를
/// 강요하면 라이트의 노랑이 `#7A6400` 언저리로 내려가 갈색과 구별되지
/// 않는다 — 색을 고르는 과제에서 색을 못 알아보게 만들면 기준을 지킨
/// 의미가 없다.
///
/// 이웃 쌍(빨강·분홍처럼)은 색조를 붙이고 **밝기를 벌렸다.** 정상 시각에는
/// 헷갈리고, 적록 색각 이상인 분은 밝기로 가를 수 있다. 그 수치는
/// `quiz_color_test.dart`가 지킨다.
Color quizColorOf(ColorName name, Brightness brightness) =>
    brightness == Brightness.dark ? _dark[name]! : _light[name]!;

/// 라이트 테마(배경 `#F8F9FF`). 전부 배경보다 어둡다.
///
/// 노랑이 짙은 금색으로 보이는 것은 어쩔 수 없다 — 거의 흰 배경에서
/// 읽히면서 노랗기까지 한 색은 없다. 다크에서는 제대로 노랗다.
const _light = <ColorName, Color>{
  ColorName.red: Color(0xFF8E0000),
  ColorName.pink: Color(0xFFD81B60),
  ColorName.orange: Color(0xFF824600),
  ColorName.yellow: Color(0xFF9A7D00),
  ColorName.green: Color(0xFF145A17),
  ColorName.lime: Color(0xFF4E8C1E),
  ColorName.blue: Color(0xFF0A3D91),
  ColorName.sky: Color(0xFF0277BD),
  ColorName.purple: Color(0xFF4A148C),
  ColorName.lavender: Color(0xFF9035C9),
};

/// 다크 테마(배경 `#111418`). 전부 배경보다 밝다.
///
/// **보라와 연보라는 손대지 마라.** 이 둘의 명도 대비가 1.84:1로, 테스트가
/// 요구하는 1.8에 2.4%밖에 여유가 없다. 나머지 열여덟 색은 20% 넘게 남는다.
/// 팔레트에서 유일하게 아슬한 자리이고, "보라를 좀 더 보라답게" 같은 손질
/// 한 번에 빨개진다.
const _dark = <ColorName, Color>{
  ColorName.red: Color(0xFFE53935),
  ColorName.pink: Color(0xFFFF9EC4),
  ColorName.orange: Color(0xFFE07A1F),
  ColorName.yellow: Color(0xFFFFE066),
  ColorName.green: Color(0xFF3EA14A),
  ColorName.lime: Color(0xFFB9F07A),
  ColorName.blue: Color(0xFF4D8FE8),
  ColorName.sky: Color(0xFF9FDCFF),
  ColorName.purple: Color(0xFFA765E0),
  ColorName.lavender: Color(0xFFD2A2FA),
};
```

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/ui/core/quiz_color_test.dart`
Expected: PASS — 10개 (테마 둘 × 5개)

실패하는 항목이 있으면 **색값을 고치지 말고 멈추고 보고하라.** 위 값은 계산으로 고른 것이고, 한 색만 움직여도 다른 쌍의 ΔE가 같이 흔들린다.

- [ ] **Step 5: Commit**

```bash
git add lib/ui/core/themes/quiz_color.dart test/ui/core/quiz_color_test.dart
git commit -m "feat: 색 이름에 테마별 색값을 붙인다"
```

- [ ] **Step 6: Tidy one misleading line in Task 1's test (리뷰에서 넘어온 것)**

`test/domain/models/color_name_test.dart`의 `'이웃 관계가 다섯 쌍으로 갈라진다'`가
바깥 `{}`로 중복을 지우는 것처럼 보이는데, 그 안에 모이는 것은 `List<String>`이라
Dart에서 **동일성 비교**를 한다 — 바깥 집합은 아무것도 지우지 않고 늘 10개다.
실제로 중복을 지우는 것은 뒤의 `.toSet()`이다. 테스트는 맞게 동작하지만, 하지
않는 일을 하는 것처럼 적혀 있다.

바꾸기 전:
```dart
    final pairs = {
      for (final c in ColorName.values)
        {c.name, c.neighbor.name}.toList()..sort()
    }.map((p) => p.join('-')).toSet();
```

바꾼 뒤:
```dart
    final pairs = ColorName.values
        .map((c) => ([c.name, c.neighbor.name]..sort()).join('-'))
        .toSet();
```

Run: `flutter test test/domain/models/color_name_test.dart`
Expected: PASS — 5개

teeth check: `ColorName.green => ColorName.lime`을 **잠깐** `ColorName.blue`로 바꾸면
이 테스트가 쌍 6개로 실패해야 한다. 되돌린다.

```bash
git add test/domain/models/color_name_test.dart
git commit -m "test: 하지 않는 중복 제거를 하는 것처럼 적힌 줄을 고친다"
```

---

## Task 3: 문제 · 채점 · 힌트 · 화면

한 덩어리인 이유는 위 '실행 순서와 한 가지 제약'에 적었다 — `ColorQuestion`을 추가하는 순간 `hint.dart`와 `quiz_body.dart`가 컴파일되지 않는다.

**Files:**
- Modify: `lib/domain/models/question.dart`
- Modify: `lib/domain/grading/grade.dart`
- Modify: `lib/domain/grading/hint.dart`
- Create: `lib/ui/quiz/widgets/color_choices.dart`
- Modify: `lib/ui/quiz/widgets/quiz_body.dart`
- Test: `test/domain/grading/grade_test.dart`, `test/domain/grading/hint_test.dart`
- Test: `test/ui/quiz/color_choices_test.dart` (새로)

- [ ] **Step 1: Add the model**

`lib/domain/models/question.dart`의 맨 끝(`MemoryQuestion` 클래스 뒤)에 붙인다.

```dart

/// 낱말이 말하는 색과 글자에 칠해진 색이 어긋나는 문제.
///
/// 고르는 것은 **[word]** 다. [ink]는 방해 요소일 뿐이고, 그 어긋남이
/// 이 과제의 전부다 — 읽은 것과 본 것이 다를 때 읽은 쪽을 붙잡는 일.
///
/// 색이 아니라 색 **이름**을 든다. 이 계층은 순수 Dart다.
final class ColorQuestion extends Question {
  const ColorQuestion({
    required this.word,
    required this.ink,
    required this.choices,
  });

  /// 글자로 적히는 낱말. **이것이 정답이다.**
  final ColorName word;

  /// 글자에 칠해지는 색.
  ///
  /// 쉬움에서는 [word]와 같다 — 방해가 없다. 보통·어려움에서는 다르고,
  /// 보기에도 끼어 있어 고를 때 한 번 더 걸리게 한다.
  final ColorName ink;

  /// 보기 다섯. [word]가 반드시 들어 있다.
  ///
  /// 덧셈과 뺄셈은 보기를 오름차순으로 두지만 여기는 섞는다. 색에는
  /// 자연스러운 순서가 없어서, 고정 순서를 두면 "늘 세 번째가 정답"
  /// 같은 자리 외우기가 생긴다.
  final List<ColorName> choices;

  /// [choices]에서 정답의 자리.
  ///
  /// 따로 들지 않고 찾는다 — 들고 있으면 [choices]와 어긋날 수 있고,
  /// 어긋나면 맞는 답이 오답이 된다.
  int get answerIndex => choices.indexOf(word);

  /// 낱말과 글자 색이 같은가. 쉬움만 true다.
  bool get isCongruent => word == ink;

  @override
  String toString() =>
      'ColorQuestion(${word.label} 낱말 / ${ink.label} 글자)';
}
```

같은 파일 맨 위에 import를 더한다.

바꾸기 전:
```dart
/// 한 문제. 자기 정답을 안다. 채점은 `grading/grade.dart`가 한다 —
```

바꾼 뒤:
```dart
import 'color_name.dart';

/// 한 문제. 자기 정답을 안다. 채점은 `grading/grade.dart`가 한다 —
```

(`answer.dart`가 `MemoryQuestion.ordered`를 doc 링크 대신 코드 스팬으로 적은 것과 헷갈리지 마라. 그쪽은 **설명에서만** 가리키는 것이라 import를 피했고, 여기는 `ColorQuestion`이 `ColorName`을 **실제로 들고 있어서** import가 있어야 한다.)

- [ ] **Step 2: Run the analyzer to see what breaks**

Run: `flutter analyze`
Expected: 오류 **두 개**, 정확히 아래 두 자리다. 이것이 Task 3이 한 덩어리인 이유다.

```
error • The type 'Question' isn't exhaustively matched by the switch cases since it doesn't match the pattern 'ColorQuestion()' • lib/domain/grading/hint.dart:12:60
error • The type 'Question' isn't exhaustively matched by the switch cases since it doesn't match the pattern 'ColorQuestion()' • lib/ui/quiz/widgets/quiz_body.dart:72:9
```

`grade.dart`는 **깨지지 않는다** — `_ => false`가 받기 때문이다. 그래서 더 위험하다.

- [ ] **Step 3: Write the failing grading test**

`test/domain/grading/grade_test.dart`의 `main`을 닫는 `}` 앞에 넣는다. 파일 맨 위에 `import 'package:just_study/domain/models/color_name.dart';`를 더한다.

```dart
  group('색깔 고르기', () {
    const question = ColorQuestion(
      word: ColorName.green,
      ink: ColorName.purple,
      choices: [
        ColorName.purple,
        ColorName.yellow,
        ColorName.green,
        ColorName.blue,
        ColorName.red,
      ],
    );

    test('낱말이 말하는 색을 고르면 정답', () {
      expect(isCorrect(question, const ChoiceAnswer(2)), isTrue);
    });

    test('글자에 칠해진 색을 고르면 오답', () {
      // 이 과제에서 가장 흔한 오답이다 — 눈이 먼저 간 쪽을 고른 것이다.
      expect(isCorrect(question, const ChoiceAnswer(0)), isFalse);
    });

    test('엉뚱한 색을 고르면 오답', () {
      expect(isCorrect(question, const ChoiceAnswer(3)), isFalse);
    });
  });
```

- [ ] **Step 4: Branch the grading**

`lib/domain/grading/grade.dart`의 `switch`에 한 줄을 더한다.

바꾸기 전:
```dart
      (MemoryQuestion q, SequenceAnswer a) => q.ordered
          ? _sameSequence(q.words, a.words)
          : _sameWords(q.words, a.words),
      _ => false,
```

바꾼 뒤:
```dart
      (MemoryQuestion q, SequenceAnswer a) => q.ordered
          ? _sameSequence(q.words, a.words)
          : _sameWords(q.words, a.words),
      // 보기를 고르는 것은 덧셈과 뺄셈과 같다. 다른 것은 무엇이 정답
      // 자리인가뿐이고, 그건 문제가 안다.
      (ColorQuestion q, ChoiceAnswer a) => q.answerIndex == a.index,
      _ => false,
```

`_ => false`가 있어서 이 줄을 빠뜨려도 **컴파일은 된다.** 빠뜨리면 모든 색 문제가 오답이 되고, 틀리면 안 넘어가는 규칙 때문에 사람이 갇힌다. Step 3의 테스트가 그것을 잡는다.

- [ ] **Step 5: Write the failing hint test**

`test/domain/grading/hint_test.dart`의 `main`을 닫는 `}` 앞에 넣는다. 맨 위에 `import 'package:just_study/domain/models/color_name.dart';`를 더한다.

```dart
  group('색깔 고르기 힌트', () {
    const question = ColorQuestion(
      word: ColorName.green,
      ink: ColorName.purple,
      choices: [
        ColorName.purple,
        ColorName.yellow,
        ColorName.green,
        ColorName.blue,
        ColorName.red,
      ],
    );

    test('아직 틀린 답이 없으면 푸는 법을 알려준다', () {
      final hint = hintFor(question);

      expect(hint, contains('읽은'));
      expect(hint, isNot(contains('초록')), reason: '정답을 말하면 안 된다');
    });

    test('글자 색을 고른 사람에게는 그것을 짚는다', () {
      // 보기 0번이 글자 색(보라)이다. 가장 흔한 오답이라 할 말이 따로 있다.
      final hint = hintFor(question, const ChoiceAnswer(0));

      expect(hint, contains('글자 색'));
      expect(hint, isNot(contains('초록')), reason: '정답을 말하면 안 된다');
    });

    test('엉뚱한 색을 고른 사람에게는 일반적인 말을 한다', () {
      final hint = hintFor(question, const ChoiceAnswer(3));

      expect(hint, isNot(contains('끌리셨습니다')));
      expect(hint, contains('읽은'));
    });
  });
```

- [ ] **Step 6: Branch the hint**

`lib/domain/grading/hint.dart`에 두 군데를 고친다.

(a) `switch`에 가지를 더한다.

바꾸기 전:
```dart
      MemoryQuestion(:final words) => '본 단어 중 하나는 "${words.first}"입니다.',
    };
```

바꾼 뒤:
```dart
      MemoryQuestion(:final words) => '본 단어 중 하나는 "${words.first}"입니다.',
      ColorQuestion q => _colorHint(q, lastAnswer),
    };
```

(b) `_clockHint` 함수 **앞**에 넣는다.

```dart
/// 색깔 고르기 힌트.
///
/// 이 과제의 오답은 거의 한 가지다 — 눈이 먼저 간 글자 색을 고르는 것.
/// 그 사람에게 "읽은 낱말을 고르세요"라고만 하면 자기가 무엇을 했는지
/// 모른 채 같은 실수를 반복한다. 무엇에 끌렸는지를 먼저 말해 준다.
String _colorHint(ColorQuestion q, Answer? last) {
  final pickedInk = last is ChoiceAnswer &&
      last.index >= 0 &&
      last.index < q.choices.length &&
      q.choices[last.index] == q.ink;

  if (pickedInk) {
    return '글자 색에 끌리셨습니다. 글자가 무슨 색으로 쓰였는지는 보지 마시고, '
        '읽은 낱말이 말하는 색을 고르세요.';
  }

  return '글자에 칠해진 색은 답과 상관이 없습니다. 읽은 낱말이 말하는 색을 '
      '고르면 됩니다.';
}
```

- [ ] **Step 7: Write the failing screen test**

`test/ui/quiz/color_choices_test.dart`를 새로 만든다.

```dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_study/domain/models/answer.dart';
import 'package:just_study/domain/models/color_name.dart';
import 'package:just_study/domain/models/question.dart';
import 'package:just_study/ui/core/themes/quiz_color.dart';
import 'package:just_study/ui/core/themes/theme.dart';
import 'package:just_study/ui/quiz/widgets/color_choices.dart';

const _question = ColorQuestion(
  word: ColorName.green,
  ink: ColorName.purple,
  choices: [
    ColorName.purple,
    ColorName.yellow,
    ColorName.green,
    ColorName.blue,
    ColorName.red,
  ],
);

Widget _app({List<Answer>? submitted, ThemeData? theme}) => MaterialApp(
      theme: theme ?? AppTheme.lightTheme,
      home: Scaffold(
        body: SingleChildScrollView(
          child: ColorChoices(
            question: _question,
            onSubmit: (a) => submitted?.add(a),
          ),
        ),
      ),
    );

/// `index`번째 동그라미에 칠해진 색.
Color _swatchColor(WidgetTester tester, int index) {
  // 지금 스와치 아래 Container는 하나뿐이라 `.first`는 사실상 없어도 된다.
  // 나중에 바깥을 한 겹 더 감쌀 때 맨 바깥을 집도록 박아 두는 것이다.
  final box = tester.widget<Container>(find
      .descendant(
        of: find.byKey(ValueKey('swatch-$index')),
        matching: find.byType(Container),
      )
      .first);

  return (box.decoration! as BoxDecoration).color!;
}

void main() {
  testWidgets('낱말이 글자 색으로 칠해져 보인다', (tester) async {
    await tester.pumpWidget(_app());

    final text = tester.widget<Text>(find.text('초록'));

    // 낱말은 '초록'인데 칠해진 색은 보라다. 이 어긋남이 과제의 전부다.
    expect(text.style?.color,
        quizColorOf(ColorName.purple, Brightness.light));
  });

  testWidgets('보기 다섯이 제 색으로 보인다', (tester) async {
    await tester.pumpWidget(_app());

    for (var i = 0; i < _question.choices.length; i++) {
      expect(_swatchColor(tester, i),
          quizColorOf(_question.choices[i], Brightness.light),
          reason: '$i번째 동그라미');
    }
  });

  testWidgets('동그라미를 누르면 그 자리가 답으로 올라간다', (tester) async {
    final submitted = <Answer>[];
    await tester.pumpWidget(_app(submitted: submitted));

    await tester.tap(find.byKey(const ValueKey('swatch-2')));
    await tester.pump();

    expect((submitted.single as ChoiceAnswer).index, 2);
  });

  testWidgets('동그라미가 최소 탭 크기를 지킨다', (tester) async {
    // 색 동그라미는 글자가 없어서 작게 만들기 쉽다. 손가락이 정확하지
    // 않다는 전제는 여기에도 똑같이 적용된다.
    await tester.pumpWidget(_app());

    for (var i = 0; i < _question.choices.length; i++) {
      final size = tester.getSize(find.byKey(ValueKey('swatch-$i')));

      expect(size.height, greaterThanOrEqualTo(AppTheme.minTapHeight));
      expect(size.width, greaterThanOrEqualTo(AppTheme.minTapHeight));
    }
  });

  testWidgets('어두운 테마에서는 다른 색값을 쓴다', (tester) async {
    await tester.pumpWidget(_app(theme: AppTheme.darkTheme));

    expect(_swatchColor(tester, 2),
        quizColorOf(ColorName.green, Brightness.dark));
  });

  testWidgets('동그라미에 색 이름을 붙이지 않는다', (tester) async {
    // 스크린리더에 '초록색'이라고 읽어 주면 색을 못 보는 사람이 글자만
    // 맞춰 풀 수 있게 되고, 그건 이 과제가 재려는 것이 아니다. 자리만
    // 알려 준다. 색을 보지 않고는 풀 수 없는 과제라는 사실은 숨기지 않는다.
    await tester.pumpWidget(_app());

    for (final c in ColorName.values) {
      expect(find.bySemanticsLabel('${c.label}색'), findsNothing);
    }
    expect(find.bySemanticsLabel('3번 보기'), findsOneWidget);
  });
}
```

- [ ] **Step 8: Write the screen**

`lib/ui/quiz/widgets/color_choices.dart`를 새로 만든다.

```dart
import 'package:flutter/material.dart';

import '../../../domain/models/answer.dart';
import '../../../domain/models/question.dart';
import '../../core/themes/quiz_color.dart';
import '../../core/themes/theme.dart';

// `color_name.dart`는 import하지 않는다. 이 파일은 `ColorName`을 이름으로
// 부르지 않고 `question.word`·`question.choices[i]`로만 다루므로, 넣으면
// unused_import 경고가 나서 `flutter analyze`가 빨개진다.

/// 낱말 하나와 색 동그라미 다섯.
///
/// 고르는 즉시 제출한다 — `ArithmeticChoices`와 같다. 보기가 곧 답인
/// 문제에 확인 단계를 한 번 더 두면 "골랐는데 왜 안 넘어가지"를 겪는다.
///
/// 낱말을 크게(56px) 두는 이유는 이 과제가 **읽기와 보기가 싸우는** 것이기
/// 때문이다. 작게 두면 읽기 전에 색이 먼저 들어와 싸움 자체가 일어나지
/// 않는다.
class ColorChoices extends StatelessWidget {
  const ColorChoices({
    super.key,
    required this.question,
    required this.onSubmit,
  });

  final ColorQuestion question;
  final ValueChanged<Answer> onSubmit;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;

    return Column(
      children: [
        Text(
          question.word.label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 56,
            fontWeight: FontWeight.w700,
            color: quizColorOf(question.ink, brightness),
          ),
        ),
        const SizedBox(height: 40),
        Wrap(
          spacing: 16,
          runSpacing: 16,
          alignment: WrapAlignment.center,
          children: [
            for (var i = 0; i < question.choices.length; i++)
              _Swatch(
                key: ValueKey('swatch-$i'),
                color: quizColorOf(question.choices[i], brightness),
                position: i + 1,
                onTap: () => onSubmit(ChoiceAnswer(i)),
              ),
          ],
        ),
      ],
    );
  }
}

/// 색 동그라미 하나.
///
/// 테두리를 두르는 이유는 밝은 색 때문이다. 라이트 테마의 연두나 다크
/// 테마의 하늘처럼 배경에 가까운 색은 테두리가 없으면 동그라미가 어디
/// 있는지 보이지 않는다. 채운 색이 내용이고, 테두리는 그 내용이 놓인
/// 자리를 알려 준다.
///
/// **고름·정답 표시를 색으로 하지 마라.** 테마의 의미색이 팔레트와 겹친다 —
/// 라이트의 `colorScheme.error`(`#BA1A1A`)와 팔레트 빨강(`#8E0000`)은 ΔE
/// 13.9뿐이고, 다크의 `primary`(`#A0CAFD`)와 하늘(`#9FDCFF`)은 12.2다. 동그라미에
/// 그런 색을 덧칠하면 빨강 보기가 "틀렸다"로, 하늘 보기가 "골랐다"로 읽힌다.
/// 상태를 알려야 하면 테두리 두께나 모양으로 하라.
///
/// 스크린리더에는 **자리만** 알려 준다('3번 보기'). 색 이름을 읽어 주면
/// 색을 못 보는 사람이 글자만 맞춰 풀 수 있게 되는데, 그건 이 과제가
/// 재려는 것이 아니다 — 색을 보지 않고는 풀 수 없는 과제라는 사실을
/// 숨기지 않는 쪽을 골랐다.
class _Swatch extends StatelessWidget {
  const _Swatch({
    super.key,
    required this.color,
    required this.position,
    required this.onTap,
  });

  final Color color;
  final int position;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$position번 보기',
      child: InkResponse(
        onTap: onTap,
        // 동그라미 반지름과 같게 둔다. 크게 두면 눌렀을 때 번지는 자국이
        // 칠해진 테두리 밖으로 삐져나온다.
        radius: (AppTheme.minTapHeight + 8) / 2,
        child: Container(
          width: AppTheme.minTapHeight + 8,
          height: AppTheme.minTapHeight + 8,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(
              color: Theme.of(context).colorScheme.outline,
              width: 2,
            ),
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 9: Connect it to the body**

`lib/ui/quiz/widgets/quiz_body.dart`의 `switch`에 가지를 더하고, 맨 위에 `import 'color_choices.dart';`를 더한다.

바꾸기 전:
```dart
          MemoryQuestion q => MemoryBody(
              key: ValueKey(identityHashCode(q)),
              question: q,
              onSubmit: viewModel.submit,
            ),
        },
```

바꾼 뒤:
```dart
          MemoryQuestion q => MemoryBody(
              key: ValueKey(identityHashCode(q)),
              question: q,
              onSubmit: viewModel.submit,
            ),
          ColorQuestion q => ColorChoices(
              key: ValueKey(q),
              question: q,
              onSubmit: viewModel.submit,
            ),
        },
```

- [ ] **Step 10: Run everything**

Run: `flutter test test/domain/grading/ test/ui/quiz/color_choices_test.dart`
Expected: PASS — `grade_test.dart` 20개 · `hint_test.dart` 18개 · `color_choices_test.dart` 6개

Run: `flutter test`
Expected: `All tests passed!`

Run: `flutter analyze`
Expected: `No issues found!`

- [ ] **Step 11: Teeth check**

세 가지를 **하나씩** 깨 보고 되돌린다.

(a) `grade.dart`에서 `ColorQuestion` 줄을 지운다(`_ => false`가 받으므로 컴파일은 된다).
Expected: FAIL — `'낱말이 말하는 색을 고르면 정답'`

(b) `_colorHint`의 `pickedInk` 분기를 `if (false)`로 바꾼다.
Expected: FAIL — `'글자 색을 고른 사람에게는 그것을 짚는다'`

(c) `_Swatch`의 `width`/`height`에서 `+ 8`을 지우고 `AppTheme.minTapHeight - 8`로 바꾼다.
Expected: FAIL — `'동그라미가 최소 탭 크기를 지킨다'`

셋 중 하나라도 통과하면 멈추고 보고한다. 끝나면 `git diff`가 의도한 모습인지 확인한다.

- [ ] **Step 12: Commit**

```bash
git add lib/domain/models/question.dart lib/domain/grading/grade.dart \
  lib/domain/grading/hint.dart lib/ui/quiz/widgets/color_choices.dart \
  lib/ui/quiz/widgets/quiz_body.dart test/domain/grading/grade_test.dart \
  test/domain/grading/hint_test.dart test/ui/quiz/color_choices_test.dart
git commit -m "feat: 색깔 고르기 문제와 화면"
```

---

## Task 4: 생성기

**Files:**
- Create: `lib/domain/generators/color_question_generator.dart`
- Test: `test/domain/generators/color_question_generator_test.dart`

- [ ] **Step 1: Write the failing test**

`test/domain/generators/color_question_generator_test.dart`를 새로 만든다.

```dart
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:just_study/domain/generators/color_question_generator.dart';
import 'package:just_study/domain/models/difficulty.dart';

// `color_name.dart`는 import하지 않는다. 이 파일은 `ColorName`을 이름으로
// 부르지 않고 `q.word.neighbor`로만 스친다 — 넣으면 unused_import가 난다.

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
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/domain/generators/color_question_generator_test.dart`
Expected: 컴파일 실패 — `Error when reading 'lib/domain/generators/color_question_generator.dart'`

- [ ] **Step 3: Write the generator**

`lib/domain/generators/color_question_generator.dart`를 새로 만든다.

```dart
import 'dart:math';

import '../models/color_name.dart';
import '../models/difficulty.dart';
import '../models/question.dart';
import 'question_generator.dart';

/// 낱말이 말하는 색과 글자 색이 어긋나는 문제.
///
/// 난이도는 **방해의 종류**로 올린다. 보기 개수는 세 단계가 모두 다섯이다 —
/// 개수를 함께 올리면 무엇이 어려워졌는지가 섞인다.
///
/// | | 글자 색 | 보기에 반드시 들어가는 것 |
/// |---|---|---|
/// | 쉬움 | 낱말과 같음 | 정답 |
/// | 보통 | 낱말과 다름 | 정답 · 글자 색 |
/// | 어려움 | 낱말과 다름 | 정답 · 글자 색 · 정답의 이웃 색 |
///
/// 쉬움에 방해를 아예 두지 않는 것은 이 저장소의 "과제는 그대로, 조건만"
/// 원칙에서 한 걸음 벗어난다. 그래도 그렇게 둔 이유는, 읽기와 보기가 싸우는
/// 과제를 처음 만나는 사람에게 규칙부터 익힐 자리가 필요해서다 — 쉬움에서
/// 배우는 것은 "낱말을 고른다"는 규칙이고, 그 규칙은 세 단계가 같다.
class ColorQuestionGenerator implements QuestionGenerator {
  ColorQuestionGenerator({
    this.difficulty = Difficulty.normal,
    Random? random,
  }) : _random = random ?? Random();

  final Difficulty difficulty;
  final Random _random;

  /// 보기 개수. 세 난이도가 같다.
  static const choiceCount = 5;

  @override
  ColorQuestion next() {
    // 섞어 놓고 앞에서 떼어 쓴다. 그래서 한 문제 안에 같은 색이 두 번
    // 들어가지 않는다 — 같은 색 동그라미가 둘이면 정답이 둘이 된다.
    final pool = List<ColorName>.of(ColorName.values)..shuffle(_random);

    final word = pool.first;
    final ink = difficulty == Difficulty.easy
        ? word
        : pool.firstWhere((c) => c != word);

    // 반드시 들어가야 하는 것부터 넣고, 모자라는 자리를 섞인 순서대로
    // 채운다. 쉬움에서는 ink가 곧 word라 집합이 하나로 줄어든다.
    final choices = <ColorName>{word, ink};
    if (difficulty == Difficulty.hard) choices.add(word.neighbor);

    for (final c in pool) {
      if (choices.length == choiceCount) break;
      choices.add(c);
    }

    return ColorQuestion(
      word: word,
      ink: ink,
      // 다시 섞는다. 넣은 순서를 그대로 두면 정답이 늘 앞자리에 선다.
      choices: choices.toList()..shuffle(_random),
    );
  }
}
```

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test/domain/generators/color_question_generator_test.dart`
Expected: PASS — 7개

Run: `flutter analyze`
Expected: `No issues found!` — 여기서 막아야 Task 5까지 경고가 따라가지 않는다.

- [ ] **Step 5: Teeth check**

`choices.toList()..shuffle(_random)`에서 `..shuffle(_random)`을 **잠깐** 지운다.
Expected: FAIL — `'정답 자리가 한곳에 몰리지 않는다'`

되돌리고 `git diff`를 확인한다.

- [ ] **Step 6: Commit**

```bash
git add lib/domain/generators/color_question_generator.dart \
  test/domain/generators/color_question_generator_test.dart
git commit -m "feat: 색깔 고르기 문제 생성기"
```

---

## Task 5: 과제를 켠다

여기까지 오면 문제·채점·힌트·화면·생성기가 다 있고, 아무도 쓰지 않는 상태다. 이 태스크가 켠다 — 홈에 버튼이 생기고 `/quiz/color`가 열린다.

**버튼이 다섯이 되면 홈이 접힌다. 실측값이다.** 800x600에서 마지막 버튼의 아래 끝이 **625px** — 화면 밖으로 25px 나간다. 간격을 12로 줄여도 609px로 여전히 넘친다. 간격 8에 더해 위쪽 두 칸(32px)까지 24로 줄여야 **577px**로 들어온다.

**그런데 그 전에 고칠 것이 있다.** `home_screen_test.dart`의 `harness()`가 `ThemeData`를 넘기지 않는다 — 저장소에서 유일하게 `AppTheme`를 빠뜨린 UI 테스트다. 그래서 버튼이 운영의 64px이 아니라 Material 기본 48px로 그려지고, 같은 배치가 하네스에서는 550px로 측정된다. **운영에 없는 배치를 재고 있는 것이다.** 이 상태로 픽셀 가드를 넣으면 간격 16이든 12든 전부 초록으로 통과하면서 아무것도 알려 주지 않는다. Step 1(c)에서 하네스부터 고친다.

**Files:**
- Modify: `lib/domain/models/quiz_type.dart`
- Modify: `lib/domain/generators/question_generator_factory.dart`
- Modify: `lib/ui/home/widgets/home_screen.dart`
- Test: `test/domain/models/quiz_type_test.dart`
- Test: `test/domain/generators/question_generator_factory_test.dart`
- Test: `test/ui/home/home_screen_test.dart`

- [ ] **Step 1: Write the failing tests**

(a) `test/domain/models/quiz_type_test.dart`에서 개수를 고치고 한 테스트를 더한다.

바꾸기 전:
```dart
  test('유형이 네 가지다', () {
    expect(QuizType.values, hasLength(4));
  });
```

바꾼 뒤:
```dart
  test('유형이 다섯 가지다', () {
    expect(QuizType.values, hasLength(5));
  });

  test('색깔 고르기가 있다', () {
    expect(QuizType.color.label, '색깔 고르기');
    // name이 주소에 그대로 들어간다 — /quiz/color
    expect(QuizType.color.name, 'color');
  });
```

같은 파일의 나머지 두 테스트에서 `hasLength(4)`를 `hasLength(5)`로 바꾼다.

(b) `test/domain/generators/question_generator_factory_test.dart`의 `main`을 닫는 `}` 앞에 넣는다. **import는 더하지 않는다** — 두 테스트는 `ColorQuestion`·`QuizType`·`Difficulty`만 이름으로 부르고 `ColorName`은 `hard.word.neighbor`로만 스친다. 넣으면 `unused_import`로 Step 6의 `flutter analyze`가 빨개진다(Task 3의 `color_choices.dart`와 같은 이유다).

```dart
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
```

같은 파일 첫 테스트에 한 줄을 더한다.

바꾸기 전:
```dart
    expect(factory.create(QuizType.word).next(), isA<MemoryQuestion>());
  });
```

바꾼 뒤:
```dart
    expect(factory.create(QuizType.word).next(), isA<MemoryQuestion>());
    expect(factory.create(QuizType.color).next(), isA<ColorQuestion>());
  });
```

(c) `test/ui/home/home_screen_test.dart`를 고친다. **하네스부터다.**

이 파일의 `harness()`만 `ThemeData`를 넘기지 않아 버튼이 48px로 그려진다. 픽셀을 재는 테스트를 더하기 전에 이것부터 고쳐야 한다 — 안 고치면 운영에 없는 배치를 재게 된다.

바꾸기 전:
```dart
  return (app: withTheme(MaterialApp.router(routerConfig: router)), visited: visited);
```

바꾼 뒤:
```dart
  return (
    app: withTheme(MaterialApp.router(
      theme: AppTheme.lightTheme,
      routerConfig: router,
    )),
    visited: visited,
  );
```

맨 위에 `import 'package:just_study/ui/core/themes/theme.dart';`를 더한다. 나머지 여섯 테스트는 그대로 통과한다.

그다음 첫 테스트 이름을 고치고 한 테스트를 더한다.

바꾸기 전:
```dart
  testWidgets('유형 버튼 넷과 난이도 셋이 모두 보인다', (tester) async {
```

바꾼 뒤:
```dart
  testWidgets('유형 버튼 다섯과 난이도 셋이 모두 보인다', (tester) async {
```

그리고 `main`을 닫는 `}` 앞에 넣는다.

```dart
  testWidgets('다섯 번째 버튼까지 화면 안에 들어온다', (tester) async {
    // 간격을 줄이기 전에는 625px이었다 — 화면(600) 밖이다. 이 테스트는
    // 하네스가 AppTheme를 쓸 때만 뜻이 있다. 테마 없이 재면 버튼이 48px로
    // 그려져 간격을 어떻게 두든 통과한다.
    await tester.pumpWidget(harness().app);

    final last = find.widgetWithText(FilledButton, QuizType.values.last.label);

    expect(tester.getBottomRight(last).dy, lessThan(600),
        reason: '마지막 버튼이 화면 밖이면 스크롤해야 누를 수 있다');
  });

  testWidgets('버튼 높이는 줄이지 않았다', (tester) async {
    // 자리를 만든 방법이 "버튼을 작게"가 아니라 "간격을 좁게"여야 한다.
    // 64px은 손가락이 정확하지 않아도 눌리라고 정해 둔 값이다.
    await tester.pumpWidget(harness().app);

    for (final type in QuizType.values) {
      expect(
        tester.getSize(find.widgetWithText(FilledButton, type.label)).height,
        AppTheme.minTapHeight,
        reason: type.label,
      );
    }
  });
```

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test/domain/models/quiz_type_test.dart`
Expected: 컴파일 실패 — `The getter 'color' isn't defined for the type 'QuizType'`

- [ ] **Step 3: Add the enum value**

`lib/domain/models/quiz_type.dart`를 바꾼다.

바꾸기 전:
```dart
  memory('순서 기억하기'),
  word('단어 기억하기');
```

바꾼 뒤:
```dart
  memory('순서 기억하기'),
  word('단어 기억하기'),
  color('색깔 고르기');
```

같은 파일의 docstring에 한 문단을 더한다.

바꾸기 전:
```dart
/// 선언 순서가 홈의 버튼 순서다. 기억 과제 둘을 붙여 둔 이유는 매일 같은
/// 자리를 누르는 사람 때문이다 — 비슷한 것이 떨어져 있으면 고를 때마다
/// 넷을 다시 읽는다.
```

바꾼 뒤:
```dart
/// 선언 순서가 홈의 버튼 순서다. 기억 과제 둘을 붙여 둔 이유는 매일 같은
/// 자리를 누르는 사람 때문이다 — 비슷한 것이 떨어져 있으면 고를 때마다
/// 다섯을 다시 읽는다.
///
/// 색깔 고르기를 맨 끝에 둔 것은 성격이 달라서다. 앞의 넷은 아는 것을
/// 꺼내는 과제이고, 이것은 읽은 것과 본 것이 싸울 때 읽은 쪽을 붙잡는
/// 과제다.
```

- [ ] **Step 4: Wire the factory**

`lib/domain/generators/question_generator_factory.dart`에 분기를 더하고, 맨 위에 `import 'color_question_generator.dart';`를 더한다.

바꾸기 전:
```dart
        // 같은 생성기다. 순서를 묻지 않는다는 것만 다르다.
        QuizType.word => MemoryQuestionGenerator(
            difficulty: difficulty,
            ordered: false,
            random: _random,
          ),
      };
```

바꾼 뒤:
```dart
        // 같은 생성기다. 순서를 묻지 않는다는 것만 다르다.
        QuizType.word => MemoryQuestionGenerator(
            difficulty: difficulty,
            ordered: false,
            random: _random,
          ),

        QuizType.color => ColorQuestionGenerator(
            difficulty: difficulty,
            random: _random,
          ),
      };
```

- [ ] **Step 5: Make room for the fifth button**

`lib/ui/home/widgets/home_screen.dart`의 버튼 루프를 바꾼다.

세 군데를 줄인다 — 제목 아래 32, 난이도 칸 아래 32, 버튼 사이 16.

바꾸기 전:
```dart
                  const SizedBox(height: 32),
                  _DifficultyPicker(
                    selected: _difficulty,
                    onChanged: (d) => setState(() => _difficulty = d),
                  ),
                  const SizedBox(height: 32),
                  for (final type in QuizType.values) ...[
                    FilledButton(
                      onPressed: () =>
                          context.go(Routes.quizOf(type, _difficulty)),
                      child: Text(type.label),
                    ),
                    const SizedBox(height: 16),
                  ],
```

바꾼 뒤:
```dart
                  // 여백 셋을 함께 줄였다(32·32·16 → 24·24·8). 유형이
                  // 다섯이 되면서 800x600에서 마지막 버튼의 아래 끝이
                  // 625px — 화면 밖으로 25px 나갔다. 간격만 12로 줄여서는
                  // 609px로 모자라고, 셋을 같이 줄여야 577px로 들어온다.
                  //
                  // **버튼 높이(64)는 건드리지 않는다.** 자리를 만드는 방법이
                  // "버튼을 작게"가 되면 안 된다 — 매일 누르는 자리고,
                  // 손가락이 정확하지 않다는 전제가 그 숫자다.
                  const SizedBox(height: 24),
                  _DifficultyPicker(
                    selected: _difficulty,
                    onChanged: (d) => setState(() => _difficulty = d),
                  ),
                  const SizedBox(height: 24),
                  for (final type in QuizType.values) ...[
                    FilledButton(
                      onPressed: () =>
                          context.go(Routes.quizOf(type, _difficulty)),
                      child: Text(type.label),
                    ),
                    const SizedBox(height: 8),
                  ],
```

- [ ] **Step 6: Run everything**

Run: `flutter test test/domain/models/quiz_type_test.dart test/domain/generators/question_generator_factory_test.dart test/ui/home/home_screen_test.dart`
Expected: PASS — `quiz_type_test.dart` 5개 · `question_generator_factory_test.dart` 9개 · `home_screen_test.dart` 8개

Run: `flutter test`
Expected: `All tests passed!` — 182개

Run: `flutter analyze`
Expected: `No issues found!`

- [ ] **Step 7: Confirm the two numbers**

값은 이미 안다. 고친 배치에서 마지막 버튼의 아래 끝은 **577px**이고, 여백을 되돌리면 **625px**다. 임시 테스트로 `tester.getBottomRight(...).dy`를 찍어 둘 다 확인하고 파일을 지운다(`debugPrint`를 쓰려면 `package:flutter/foundation.dart`를 import해야 컴파일된다).

577이 아닌 값이 나오면 멈추고 보고하라.

그리고 되돌린 상태에서 Step 1(c)의 가드가 **실제로 실패하는지** 본다 — 여백 셋을 32·32·16으로 잠깐 되돌리면 `'다섯 번째 버튼까지 화면 안에 들어온다'`가 625px로 실패해야 한다. 통과하면 하네스 테마 수정이 안 먹은 것이다.

- [ ] **Step 8: Commit**

```bash
git add lib/domain/models/quiz_type.dart \
  lib/domain/generators/question_generator_factory.dart \
  lib/ui/home/widgets/home_screen.dart \
  test/domain/models/quiz_type_test.dart \
  test/domain/generators/question_generator_factory_test.dart \
  test/ui/home/home_screen_test.dart
git commit -m "feat: 색깔 고르기 유형 추가"
```

---

## Task 6: 홈에서 주소까지

유형을 하나 늘렸는데 홈의 버튼 생성과 라우터는 고치지 않았다. 그게 의도대로 동작하는지 끝에서 확인한다.

**Files:**
- Test: `test/ui/home/home_screen_test.dart`

- [ ] **Step 1: Write the test**

`main`을 닫는 `}` 앞에 넣는다.

```dart
  testWidgets('색깔 고르기를 누르면 그 주소로 간다', (tester) async {
    final h = harness();
    await tester.pumpWidget(h.app);

    await tester.tap(find.text(Difficulty.hard.label));
    await tester.pump();
    await tester.tap(find.text(QuizType.color.label));
    await tester.pumpAndSettle();

    expect(h.visited.single, '/quiz/color?level=hard');
  });
```

- [ ] **Step 2: Run it**

Run: `flutter test test/ui/home/home_screen_test.dart`
Expected: **첫 실행에 통과한다** — 홈이 `QuizType.values`를 돌고 라우터가 `QuizType.name`으로 조립하기 때문이다. 그것이 이 태스크에서 확인하려던 사실이다.

통과하지 않으면 거기서 멈추고 보고한다. `lib/`을 고쳐서 통과시키지 마라 — 실패는 홈이나 `Routes.quizOf`가 유형을 손으로 적고 있다는 뜻이고, 그건 따로 알아야 할 설계 문제다.

- [ ] **Step 3: Commit**

```bash
git add test/ui/home/home_screen_test.dart
git commit -m "test: 홈에서 색깔 고르기 주소까지 이어지는지 본다"
```

---

## Task 7: README

**Files:**
- Modify: `README.md`

- [ ] **Step 1: Fix the task table**

바꾸기 전:
```markdown
### 과제 네 종류
```

바꾼 뒤:
```markdown
### 과제 다섯 종류
```

그리고 표의 마지막 줄 뒤에 한 줄을 더한다.

바꾸기 전:
```markdown
| **단어 기억하기** | 같은 노출 뒤 본 단어를 **모두** 탭. 순서는 보지 않습니다 |
```

바꾼 뒤:
```markdown
| **단어 기억하기** | 같은 노출 뒤 본 단어를 **모두** 탭. 순서는 보지 않습니다 |
| **색깔 고르기** | 보라색으로 쓴 「초록」을 보고 **초록** 동그라미를 탭. 읽은 것과 본 것이 싸웁니다 |
```

- [ ] **Step 2: Add a section on the new task**

`### 난이도 세 단계` 섹션 **바로 앞**에 넣는다.

```markdown
### 읽은 것과 본 것이 싸울 때

색깔 고르기만 성격이 다릅니다. 앞의 넷은 아는 것을 꺼내는 과제인데, 이것은 **고르지 않는 법**을 익히는 과제입니다.

보라색으로 칠해진 「초록」을 보면 눈에는 보라가 먼저 들어옵니다. 그런데 골라야 하는 것은 읽은 낱말이 말하는 색, 초록입니다. 읽기는 자동으로 일어나서 끄기가 어렵고, 그 자동을 한 번 멈춰 세우는 것이 이 과제의 전부입니다.

| 난이도 | 글자 색 | 보기에 반드시 들어가는 것 |
|---|---|---|
| 쉬움 | 낱말과 **같음** — 방해가 없습니다 | 정답 |
| 보통 | 낱말과 다름 | 정답 · **글자 색** |
| 어려움 | 낱말과 다름 | 정답 · 글자 색 · **정답의 이웃 색**(초록이면 연두) |

보기는 세 단계 모두 다섯입니다. 개수까지 함께 올리면 무엇이 어려워졌는지가 섞입니다.

쉬움에 방해를 아예 두지 않은 것은 "과제는 그대로 두고 조건만 올린다"에서 한 걸음 벗어납니다. 그래도 그렇게 둔 이유는, 싸움이 일어나는 과제를 처음 만나는 사람에게 규칙부터 익힐 자리가 필요해서입니다 — 쉬움에서 배우는 것은 "낱말을 고른다"는 규칙이고, 그 규칙은 세 단계가 같습니다.

**힌트는 무엇에 끌렸는지를 먼저 말합니다.** 글자 색을 고른 사람에게 "읽은 낱말을 고르세요"라고만 하면 자기가 무엇을 했는지 모른 채 같은 실수를 반복합니다.
```

- [ ] **Step 2b: Add the colour row to the difficulty table**

난이도 표에 색깔이 빠져 있으면 표 하나만 보고는 이 과제의 난이도를 알 수 없다.

바꾸기 전:
```markdown
| 기억(순서·단어) | 단어 3개 | 단어 5개 | 단어 7개 |
```

바꾼 뒤:
```markdown
| 기억(순서·단어) | 단어 3개 | 단어 5개 | 단어 7개 |
| 색깔 | 글자 색이 낱말과 **같음** | 글자 색이 다름 | + 정답의 **이웃 색** |
```

- [ ] **Step 3: Add a section on the palette**

`### 접근성도 테스트로 지킵니다` 섹션의 목록 **바로 뒤**에 넣는다.

바꾸기 전:
```markdown
- 버튼 최소 높이 64px (Material 기본은 48)
- 본문 20~22px
```

바꾼 뒤:
```markdown
- 버튼 최소 높이 64px (Material 기본은 48)
- 본문 20~22px

#### 색깔 고르기의 색은 계산해서 골랐습니다

색 열 가지를 **다섯 쌍**으로 묶고, 쌍 안의 둘은 색조를 붙이되 **밝기를 벌렸습니다**. 어려움에서 초록 옆에 연두를 놓는 것이 이 쌍입니다.

밝기를 벌린 이유는 색각 이상 때문입니다. 적록을 구별하기 어려운 분이 남성의 약 8%인데, 색조만 붙여 놓으면 그분들에게 어려움은 **풀 수 없는 문제**가 됩니다. 밝기가 다르면 색이 같아 보여도 가릴 수 있습니다.

테마마다 색값이 두 벌입니다. 낱말이 그 색으로 칠해져 뜨므로 라이트에서는 전부 배경보다 어두워야 하고 다크에서는 밝아야 합니다. 한 벌로 맞추면 양쪽을 다 만족하는 좁은 띠에 열 색을 욱여넣게 되어 쌍의 밝기 차이가 사라집니다.

테스트가 **다섯 가지**를 봅니다 — 열 색이 서로 다른지, 배경 대비가 3:1 이상인지, 이웃 쌍의 밝기 차가 1.8:1 이상인지, **이웃이 아닌 쌍의 색차(ΔE)가 25 이상인지**, 그리고 **이웃 쌍이 ΔE 65 이상으로 벌어지지는 않았는지.**

네 번째가 없으면 우연히 붙은 쌍이 일부러 붙여 놓은 쌍보다 헷갈려서 보통이 어려움보다 어려워집니다. 실제로 처음 고른 값에서 라이트의 빨강과 주황이 ΔE 22.9로 의도한 어느 쌍보다 가까웠습니다. 다섯 번째는 **반대쪽**을 막습니다 — 아래쪽만 보면 빨강과 분홍이 ΔE 80까지 멀어져도 테스트는 전부 초록이고, 어려움이 조용히 보통과 같아진 것을 아무도 못 봅니다. 두 테마에 각각 걸려 열 번 돕니다.

여기서만 기준을 4.5:1이 아니라 **3:1**로 잡았습니다. 낱말이 56px 굵은 글씨라 WCAG의 큰 글씨 기준에 들어가고, 4.5를 강요하면 라이트의 노랑이 갈색과 구별되지 않습니다 — 색을 고르는 과제에서 색을 못 알아보게 만들면 기준을 지킨 의미가 없습니다.

**색을 보지 않고는 풀 수 없는 과제입니다.** 동그라미에 색 이름을 붙이면 스크린리더로도 풀리지만 그건 다른 과제가 됩니다. 자리만 알려 주고('3번 보기'), 이 과제가 시각에 기대고 있다는 사실을 숨기지 않기로 했습니다.

**이 과제만큼은 어둡게 보기에서 색이 더 선명합니다.** 밝은 배경에서는 열 색이 전부 배경보다 어두워야 읽히는데, 그 조건에서 노랑은 짙은 금색 말고는 나올 수가 없습니다. 어둡게 보기에서는 `#FFE066`으로 제대로 노랗습니다 — 색이 흐릿하게 느껴지면 홈 우상단에서 바꿔 보세요.
```

- [ ] **Step 4: Commit**

```bash
git add README.md
git commit -m "docs: 색깔 고르기를 README에 반영"
```

---

## Task 8: 전체 검증

**Files:** 없음 (확인만 한다)

- [ ] **Step 1: Run everything**

Run: `flutter test`
Expected: `All tests passed!` — **실제로 나온 숫자를 적어 두라.** 그 숫자를 Step 4에서 README에 넣는다.

Run: `flutter analyze`
Expected: `No issues found!`

Run: `flutter test test/architecture/layer_rule_test.dart`
Expected: PASS — 6개. 특히 `'domain/은 Flutter에 의존하지 않는다'`와 `'생성기 구현체 이름을 아는 파일은 팩토리와 자기 자신뿐이다'`.

- [ ] **Step 2: Confirm the architecture rule knows the new generator**

`test/architecture/layer_rule_test.dart`의 `implNames`와 `allowed` 목록은 손으로 관리된다. 새 생성기가 빠져 있으면 규칙이 그만큼 공허해진다.

**이 편집은 지금 빨간 것을 고치는 것이 아니다.** `ColorQuestionGenerator`는 현재 팩토리와 자기 자신 밖에서는 등장하지 않으므로, 목록에 넣기 전에도 테스트는 6개 초록이다. 넣는 이유는 **앞으로 깨질 수 있게** 하는 것이다 — 지금은 화면이 이 생성기를 직접 import해도 아무도 모른다.

Run: `grep -n "QuestionGenerator'" test/architecture/layer_rule_test.dart` 로 목록을 확인하고, `ColorQuestionGenerator`와 `lib/domain/generators/color_question_generator.dart`를 각각 더한다.

바꾸기 전:
```dart
      'MemoryQuestionGenerator',
    ];
```

바꾼 뒤:
```dart
      'MemoryQuestionGenerator',
      'ColorQuestionGenerator',
    ];
```

바꾸기 전:
```dart
      'lib/domain/generators/memory_question_generator.dart',
    };
```

바꾼 뒤:
```dart
      'lib/domain/generators/memory_question_generator.dart',
      'lib/domain/generators/color_question_generator.dart',
    };
```

Run: `flutter test test/architecture/layer_rule_test.dart`
Expected: PASS — 6개

그리고 **넣은 것이 실제로 검사되는지** 본다. `allowed`에서 `'lib/domain/generators/color_question_generator.dart'` 한 줄을 **잠깐** 지운다.

Expected: FAIL — `lib/domain/generators/color_question_generator.dart: ColorQuestionGenerator`

되돌리고 `git diff`를 확인한다. 통과하면 이름이 `implNames`에 안 들어간 것이다.

- [ ] **Step 2.5: Cover the one branch nothing tests**

`quiz_body.dart`의 `ColorQuestion q => ColorChoices(...)` 여섯 줄을 **아무 테스트도 지나가지 않는다.** `quiz_screen_test.dart`는 덧셈만 세우고, `color_choices_test.dart`는 위젯을 직접 마운트한다. 채점·힌트·위젯에는 각각 테스트가 있는데 **그 셋을 잇는 switch 한 줄만** 비어 있다.

그래서 "열었더니 빈 화면"이나 "힌트가 안 붙었다"를 브라우저를 열어야만 알 수 있고, 지금 Step 6의 수동 항목 몇 개가 그 일을 대신하고 있다. 테스트로 내린다.

`test/ui/quiz/quiz_screen_test.dart` 맨 위에 import를 더한다.

```dart
import 'package:just_study/domain/models/color_name.dart';
```

그리고 기존 `_FixedArithmeticGenerator` 아래에 생성기를 하나 더 둔다.

```dart
/// 늘 보라색으로 쓴 「초록」을 내는 생성기. 정답은 0번, 글자 색은 1번 자리다.
class _FixedColorGenerator implements QuestionGenerator {
  @override
  Question next() => const ColorQuestion(
        word: ColorName.green,
        ink: ColorName.purple,
        choices: [
          ColorName.green,
          ColorName.purple,
          ColorName.lime,
          ColorName.red,
          ColorName.sky,
        ],
      );
}
```

`main`을 닫는 `}` 앞에 테스트를 넣는다.

```dart
  testWidgets('색깔 고르기도 화면에 뜨고, 글자 색을 고르면 그 힌트가 나온다', (tester) async {
    // quiz_body.dart의 ColorQuestion 분기를 지나가는 유일한 테스트다.
    // 채점·힌트·위젯은 각각 테스트가 있는데, 그 셋을 잇는 switch 한 줄만
    // 아무도 보지 않는다 — 비어 있으면 "열었더니 빈 화면"을 손으로
    // 브라우저를 열어야만 안다.
    await tester.pumpWidget(MaterialApp(
      home: QuizScreen(
        type: QuizType.color,
        viewModel: QuizViewModel(
          generator: _FixedColorGenerator(),
          totalQuestions: 10,
        ),
      ),
    ));

    expect(find.text('초록'), findsOneWidget);

    // 1번 자리가 글자 색(보라)이다 — 가장 흔한 오답.
    await tester.tap(find.byKey(const ValueKey('swatch-1')));
    await tester.pump();

    // 힌트 버튼은 보기 아래라 기본 뷰포트 밖이다(이 파일 60행 참고).
    final hintButton = find.text('힌트 보기');
    await tester.ensureVisible(hintButton);
    await tester.tap(hintButton);
    await tester.pump();

    expect(find.textContaining('글자 색에 끌리셨습니다'), findsOneWidget);
  });
```

Run: `flutter test test/ui/quiz/quiz_screen_test.dart`
Expected: PASS — 7개

**teeth check:** `quiz_body.dart`의 `ColorQuestion` 가지를 **잠깐** `ColorQuestion _ => const SizedBox.shrink(),`로 바꾼다.
Expected: FAIL — `'색깔 고르기도 화면에 뜨고…'`가 `초록`을 못 찾는다.
되돌리고 `git diff`를 확인한다.

- [ ] **Step 3: Count the files**

Run: `find lib -name '*.dart' | wc -l`
Expected: **36** — 이번에 넷이 는다(`color_name.dart`, `quiz_color.dart`, `color_choices.dart`, `color_question_generator.dart`). 실측으로 확인된 값이다. 다르면 멈추고 보고하라.

전체 테스트는 **184개**여야 한다(Task 6의 1개 + Step 2.5의 1개 포함). 다르면 실제 숫자를 쓰고 왜 다른지 보고하라.

- [ ] **Step 4: Update the README numbers**

`README.md`에서 두 군데를 Step 1·3에서 **실제로 본 숫자**로 바꾼다.

바꾸기 전:
```markdown
`lib` 32파일, 테스트 **143개**.
```

바꾼 뒤 (숫자는 실제 값으로):
```markdown
`lib` 36파일, 테스트 **184개**.
```

바꾸기 전:
```markdown
flutter test              # 143개
```

바꾼 뒤 (숫자는 실제 값으로):
```markdown
flutter test              # 184개
```

또한 "과제를 늘렸는데 파일이 하나도 안 늘었습니다" 섹션의 제목과 첫 문장은 **단어 기억하기**에 대한 것이므로 그대로 둔다 — 색깔 고르기는 파일이 늘어난 과제이고, 그 차이는 아래 한 문장으로 적는다. 그 섹션 맨 끝에 붙인다.

```markdown

색깔 고르기는 반대였습니다 — 파일이 넷 늘었습니다. 기억 과제 둘은 뽑는 방식도 화면도 같아서 플래그 하나로 갈렸지만, 색 과제는 문제의 모양도 채점도 화면도 겹치는 것이 없습니다. 같은 모양을 억지로 재사용하면 `MemoryQuestion`에 색 필드가 달리고, 그때부터 두 과제가 서로를 끌고 다닙니다.
```

- [ ] **Step 5: Commit**

```bash
git add README.md test/architecture/layer_rule_test.dart
git commit -m "docs: 색깔 고르기 반영 후 숫자와 아키텍처 목록을 맞춘다"
```

- [ ] **Step 6: Check it by hand in the browser**

Run: `flutter run -d chrome`

**테스트가 이미 보는 것은 뺐다.** 버튼 다섯이 화면에 들어오는지(Task 5 가드), 난이도별 보기 구성(생성기 테스트), 두 가지 힌트 문구(힌트 테스트), 화면이 뜨는지(Step 2.5) — 이 넷은 손으로 또 보지 않는다. 아래는 **사람 눈이나 실제 브라우저만** 할 수 있는 것이다.

1. **쉬움**에서 색깔 고르기를 한 문제 풀어 본다 — 낱말과 글자 색이 같은 상태가 과제로서 말이 되는지. 너무 쉬워서 의미가 없다고 느껴지면 보고하라(난이도 축을 다시 볼 일이다)
2. **어려움**에서 정답이 초록이면 연두도 보기에 있다. 둘이 **헷갈리되 구별은 되는지** — 이 과제의 난이도가 사는 자리다
3. **라이트 테마에서 노랑**(`#9A7D00`)이 갈색과 구별되는지. 짙은 금색으로 보이는 것은 계산상 불가피하지만, 「노랑」을 읽고 어느 동그라미인지 망설이게 되면 보고하라
4. **다크 테마에서도** 같은 것을 본다. 특히 테두리가 밝은 색(하늘 `#9FDCFF`·연두 `#B9F07A`)의 자리를 알려 주는지 — 배경과 가까워 테두리가 유일한 단서다
5. **창을 좁게(≈360px) 줄여** 본다. 동그라미 다섯이 두 줄로 접히고(5×72 + 간격 4×16 = 424px), 56px 낱말이 잘리거나 동그라미와 겹치지 않는지. **위젯 테스트는 전부 800x600이라 좁은 창을 한 번도 본 적이 없다**
6. 동그라미를 눌렀을 때 **번지는 자국이 칠해진 테두리 밖으로 삐져나오지 않는지** — `color_choices.dart`의 `radius` 주석이 그렇다고 적어 두었지만 테스트는 없다
7. 주소창에 `/quiz/color?level=hard`를 직접 치고 **새로고침**해도 어려움이 유지되는지 — 리라이트와 `usePathUrlStrategy`가 걸린 자리라 브라우저에서만 확인된다

- [ ] **Step 7: Commit anything the hand check turned up**

고친 것이 있으면 커밋한다. 없으면 건너뛴다.

```bash
git status
```

---

## 범위에서 뺀 것

- **스크린샷** — `docs/images/`에 색깔 고르기 화면이 없고, 홈 스크린샷 넷은 버튼이 넷입니다. 지난번처럼 Chrome DevTools Protocol로 찍을 수 있으므로, 구현이 끝난 뒤 따로 하면 됩니다.
- **색각 이상 시뮬레이션 테스트** — 밝기 차이(1.8:1)로 대리 검증하고 있습니다. 실제 적록 변환 필터를 넣어 ΔE를 다시 재는 테스트까지는 두지 않았습니다. 넣는다면 `quiz_color_test.dart`에 protanopia·deuteranopia 변환 행렬을 더하는 일이고, 그건 따로 볼 일입니다.
- **쉬움의 방해 없음이 기록 비교에 미치는 영향** — 쉬움은 사실상 "색 이름 읽고 같은 색 고르기"라 다른 두 단계와 재는 것이 다릅니다. 난이도는 세션 안에서 고정이고 기록도 난이도별로 남으므로 섞이지는 않지만, 쉬움의 소요 시간을 보통과 나란히 놓고 보면 안 됩니다.
