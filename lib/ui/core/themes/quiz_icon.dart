import 'package:material_ui/material_ui.dart';

import '../../../domain/models/quiz_type.dart';

/// 과제마다 다른 그림.
///
/// 홈의 버튼 다섯이 색도 크기도 모양도 같아서 **글자를 읽어야만** 구분됐다.
/// 매번 읽어야 하는 목록은 기억에 남지 않는다 — 읽는 사람이 인지 저하가
/// 있거나 그 예방이 목적이라면 더 그렇다. 그림은 글자보다 먼저 눈에 들어와
/// "늘 세 번째 것"을 손이 기억하게 한다.
///
/// 글자를 대신하지 않고 **옆에 붙는다**. 그림만 두면 무슨 과제인지 모르는
/// 사람이 생긴다.
///
/// 이 매핑이 `ui/`에 있는 이유는 [QuizType]이 `domain/`에 살기 때문이다.
/// `domain/`은 Flutter를 모른다 — [IconData]를 거기 두면 아키텍처 테스트가
/// 막는다. `quizColorOf`가 같은 이유로 여기 있다.
IconData quizIconOf(QuizType type) => switch (type) {
      QuizType.clock => Icons.schedule,
      QuizType.arithmetic => Icons.calculate_outlined,
      QuizType.memory => Icons.format_list_numbered,
      QuizType.word => Icons.grid_view,
      QuizType.color => Icons.palette_outlined,
    };
