/// 과제 난이도. 라우트 쿼리 파라미터로도 쓰이므로 [name]이 URL에 들어간다.
///
/// 세 단계를 두는 이유는 같은 사람이 날마다 다르기 때문이다 — 컨디션이
/// 안 좋은 날 Hard만 있으면 그날은 아예 건너뛰게 되고, 매일 이어 가는
/// 것이 이 도구의 전제다.
///
/// **난이도는 세션 안에서 고정이다.** 중간에 올리거나 내리면 그날 기록을
/// 어제와 비교할 수 없다.
enum Difficulty {
  easy('쉬움'),
  normal('보통'),
  hard('어려움');

  const Difficulty(this.label);

  final String label;

  /// 알 수 없는 문자열은 [normal]로 떨어뜨린다 — 주소창을 손으로 고친
  /// 경우인데, 오류를 내 봐야 쓰는 사람이 할 수 있는 일이 없다.
  static Difficulty parse(String? raw) => Difficulty.values.firstWhere(
        (d) => d.name == raw,
        orElse: () => Difficulty.normal,
      );
}
