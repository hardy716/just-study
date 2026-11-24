import 'package:material_ui/material_ui.dart';

import '../../../domain/models/difficulty.dart';

/// 난이도 칸이 선택됐을 때 쓰는 색 한 쌍.
@immutable
class DifficultyColor {
  const DifficultyColor({required this.background, required this.foreground});

  final Color background;
  final Color foreground;
}

/// 난이도별 강조 색. 신호등 순서(노랑·초록·빨강)를 따른다.
///
/// 색이 `domain`이 아니라 여기 있는 이유는 [Difficulty]가 순수 Dart이기
/// 때문이다 — 모델이 `dart:ui`의 Color를 들면 위젯 없이 테스트할 수 없게
/// 된다. kanban-board가 보드 색을 `ui/core/themes/board_color.dart`에 둔
/// 것과 같은 자리다.
///
/// 전경색이 색마다 다른 것이 핵심이다. 노란 배경에 흰 글씨를 얹으면
/// 대비가 2:1도 안 나와 쉰 살 넘은 눈에는 글자가 사라진다. 세 쌍 모두
/// 대비 4.5:1 이상이고, 그것을 테스트가 지킨다.
DifficultyColor difficultyColorOf(Difficulty difficulty) =>
    switch (difficulty) {
      // Yellow 600. 더 어두운 노랑(Yellow 800 #F9A825)은 녹색 채널이
      // 168까지 떨어져 주황으로 보인다. 밝은 쪽으로 올리되 Yellow 500은
      // 형광에 가까워 눈이 피로하므로 한 단계 아래로 잡았다.
      // 밝은 배경이라 글씨는 검정이어야 읽힌다.
      Difficulty.easy => const DifficultyColor(
          background: Color(0xFFFDD835),
          foreground: Color(0xFF1C1B1F),
        ),
      // Green 800.
      Difficulty.normal => const DifficultyColor(
          background: Color(0xFF2E7D32),
          foreground: Colors.white,
        ),
      // Red 800. 오답 표시(colorScheme.error)보다 어둡게 잡아 둘이
      // 같은 빨강으로 보이지 않게 한다.
      Difficulty.hard => const DifficultyColor(
          background: Color(0xFFC62828),
          foreground: Colors.white,
        ),
    };
