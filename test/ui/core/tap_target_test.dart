import 'package:flutter_test/flutter_test.dart';
import 'package:just_study/ui/core/themes/theme.dart';
import 'package:material_ui/material_ui.dart';

/// 버튼 최소 높이. `difficulty_color_test.dart`가 명도 대비를 지키는 것과
/// 같은 자리다 — 읽는 사람이 50~60대라는 전제를 테스트가 붙들어 둔다.
///
/// 세 버튼 종류를 **모두** 본다. 원래 `TextButton`만 빠져 있었고, 그래서
/// '하나 지우기'와 '힌트 보기'가 Material 기본값인 48px로 그려지고 있었다.
/// 규칙이 상수로 적혀 있어도 적용을 잊으면 아무도 모른다.
void main() {
  double? height(ButtonStyle? style) =>
      style?.minimumSize?.resolve(const <WidgetState>{})?.height;

  for (final entry in {
    '라이트': AppTheme.lightTheme,
    '다크': AppTheme.darkTheme,
  }.entries) {
    group(entry.key, () {
      final theme = entry.value;

      test('FilledButton이 최소 높이를 지킨다', () {
        expect(height(theme.filledButtonTheme.style),
            greaterThanOrEqualTo(AppTheme.minTapHeight));
      });

      test('OutlinedButton이 최소 높이를 지킨다', () {
        expect(height(theme.outlinedButtonTheme.style),
            greaterThanOrEqualTo(AppTheme.minTapHeight));
      });

      test('TextButton이 최소 높이를 지킨다', () {
        expect(height(theme.textButtonTheme.style),
            greaterThanOrEqualTo(AppTheme.minTapHeight));
      });

      test('TextButton의 너비는 내용에 맞춘다', () {
        // `Size.fromHeight`를 쓰면 너비가 무한이 되어 글자만 있는 버튼이
        // 줄 전체를 차지한다. 높이만 강제해야 한다.
        final width = theme.textButtonTheme.style?.minimumSize
            ?.resolve(const <WidgetState>{})?.width;

        expect(width, 0);
      });
    });
  }
}
