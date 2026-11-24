import 'package:jaspr/jaspr.dart';
import 'package:site/src/analytics.dart';
import 'package:test/test.dart';

/// 비컨은 토큰이 있을 때만 나가야 한다. 빈 값으로 켜지면 토큰 없는 요청이
/// Cloudflare로 계속 날아가고, 대시보드에는 아무것도 안 쌓인다.
void main() {
  Map<String, String>? attrsOf(Component? c) =>
      (c as dynamic)?.attributes as Map<String, String>?;

  test('토큰이 없으면 비컨을 내보내지 않는다', () {
    expect(analyticsBeacon(null), isNull);
  });

  test('토큰이 비어 있으면 비컨을 내보내지 않는다', () {
    expect(analyticsBeacon(''), isNull);
    expect(analyticsBeacon('   '), isNull);
  });

  test('문자열이 아니면 비컨을 내보내지 않는다', () {
    // site.yaml에 숫자만 적으면 YAML이 int로 읽는다.
    expect(analyticsBeacon(12345), isNull);
  });

  test('토큰이 있으면 Cloudflare 비컨을 내보낸다', () {
    final attrs = attrsOf(analyticsBeacon('abc123def456'));

    expect(attrs?['data-cf-beacon'], '{"token": "abc123def456"}');
    expect(attrs?['type'], 'module');
  });

  test('앞뒤 공백은 떼고 쓴다', () {
    final attrs = attrsOf(analyticsBeacon('  abc123  '));

    expect(attrs?['data-cf-beacon'], '{"token": "abc123"}');
  });

  test('따옴표가 섞인 토큰은 빌드를 세운다', () {
    // JSON 문자열 안에 들어가므로 따옴표가 있으면 설정이 깨진다.
    // 브라우저는 조용히 넘어가니 빌드 때 터뜨린다.
    expect(() => analyticsBeacon('ab"c'), throwsArgumentError);
    expect(() => analyticsBeacon('ab c'), throwsArgumentError);
  });
}
