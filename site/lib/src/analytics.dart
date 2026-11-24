import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

/// Cloudflare Web Analytics 비컨.
///
/// 토큰은 `content/site.yaml`의 `analyticsToken` 한 곳에만 둔다. 비어 있으면
/// 아무것도 내보내지 않는다 — 켜고 끄는 스위치가 한 줄이다. 같은 값을
/// `tool/build_site.sh`가 읽어 Flutter 앱의 `index.html`에도 넣는다.
///
/// 쿠키를 쓰지 않아서 동의 배너가 필요 없다. 읽는 사람이 50~60대인 화면에
/// 배너를 하나 더 띄우는 건 생각보다 큰 비용이다.
Component? analyticsBeacon(Object? token) {
  if (token is! String) return null;

  final trimmed = token.trim();
  if (trimmed.isEmpty) return null;

  // 토큰은 JSON 문자열 안에 들어간다. 따옴표가 섞이면 비컨 설정이 통째로
  // 깨지는데 브라우저는 조용히 넘어간다. 빌드 때 터뜨리는 편이 낫다.
  if (!_validToken.hasMatch(trimmed)) {
    throw ArgumentError.value(
      token,
      'analyticsToken',
      'Cloudflare 비컨 토큰은 영숫자여야 한다',
    );
  }

  return script(
    src: 'https://static.cloudflareinsights.com/beacon.min.js',
    defer: true,
    attributes: {
      'type': 'module',
      'data-cf-beacon': '{"token": "$trimmed"}',
    },
  );
}

final _validToken = RegExp(r'^[A-Za-z0-9]+$');
