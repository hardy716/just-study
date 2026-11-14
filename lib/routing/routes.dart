import '../domain/models/difficulty.dart';
import '../domain/models/quiz_type.dart';

/// 앱의 경로와 이름.
///
/// 경로 문자열을 손으로 조립하는 코드가 [quizOf] 하나뿐이도록 모아 둔다.
abstract final class Routes {
  static const homePath = '/';
  static const homeName = 'home';

  /// `:type`에는 [QuizType.name]이 그대로 들어간다.
  static const quizPath = '/quiz/:type';
  static const quizName = 'quiz';

  /// 난이도를 담는 쿼리 파라미터 이름.
  ///
  /// 경로가 아니라 쿼리인 이유는 기본값이 있기 때문이다 — 없으면
  /// [Difficulty.normal]이고, 알 수 없는 값도 거기로 떨어진다.
  /// 주소에 남으므로 새로고침해도 난이도가 유지된다.
  static const levelQuery = 'level';

  static String quizOf(QuizType type, Difficulty difficulty) =>
      '/quiz/${type.name}?$levelQuery=${difficulty.name}';

  /// 난이도를 들고 홈으로. 퀴즈를 그만두거나 다 끝낸 뒤 돌아가는 자리다.
  ///
  /// 홈이 난이도를 **주소에서** 받아야 하는 이유는 화면 상태가 라우트를
  /// 떠나면 사라지기 때문이다. 그냥 '/'로 보내면 어려움으로 풀던 사람이
  /// 돌아올 때마다 보통으로 되돌아간다.
  static String homeOf(Difficulty difficulty) =>
      '$homePath?$levelQuery=${difficulty.name}';
}
