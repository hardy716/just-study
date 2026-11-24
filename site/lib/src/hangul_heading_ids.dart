import 'package:jaspr_content/jaspr_content.dart';

/// 제목 id를 한글을 살려서 다시 만든다.
///
/// `package:markdown`의 자동 id 생성기는 ASCII가 아닌 글자를 전부 버린다.
/// 그래서 '어떤 활동이 있나요'와 '누구를 위한 것인가요'가 **똑같이** `--`가
/// 된다. 중복 id는 유효하지 않은 HTML이고 앵커 링크가 깨지는데, 아무
/// 경고도 없이 통과한다. 실측해서 확인했다.
///
/// HTML5는 id에 한글을 허용한다(공백만 안 된다). 그래서 버리지 않고 남긴다.
/// 주소창에서는 퍼센트 인코딩되지만 브라우저가 알아서 보여 준다.
///
/// flutter.dev도 같은 자리에 `HeaderIdDeduplicationExtension`을 둔다 —
/// 다만 그쪽은 영어라서 중복만 풀면 되고, 우리는 한글을 지켜야 한다.
class HangulHeadingIds implements PageExtension {
  const HangulHeadingIds();

  static final _heading = RegExp(r'^h[1-6]$', caseSensitive: false);
  static final _drop = RegExp(r'[^\p{L}\p{N}\s_-]', unicode: true);
  static final _space = RegExp(r'\s+');

  @override
  Future<List<Node>> apply(Page page, List<Node> nodes) async {
    // 집합은 페이지당 **하나**여야 한다. 노드마다 새로 만들면 형제 제목끼리
    // 중복을 못 보고 조용히 통과한다 — 처음에 그렇게 썼다가 실측에서 잡혔다.
    final seen = <String>{};
    return [for (final node in nodes) _walk(node, seen)];
  }

  Node _walk(Node node, Set<String> seen) {
    if (node is! ElementNode) return node;

    final children = node.children;
    final rebuilt = children == null
        ? null
        : [for (final child in children) _walk(child, seen)];

    Node keep() => rebuilt == null
        ? node
        : ElementNode(node.tag, node.attributes, rebuilt);

    if (!_heading.hasMatch(node.tag)) return keep();

    final slug = _slug(_text(children));
    if (slug.isEmpty) return keep();

    var id = slug;
    for (var n = 2; !seen.add(id); n++) {
      id = '$slug-$n';
    }

    return ElementNode(node.tag, {...node.attributes, 'id': id}, rebuilt);
  }

  /// 제목 안의 글자만 모은다. `## **굵은** 제목`처럼 중첩돼 있어도 된다.
  static String _text(List<Node>? nodes) {
    if (nodes == null) return '';
    final buffer = StringBuffer();
    for (final node in nodes) {
      switch (node) {
        case TextNode(:final text):
          buffer.write(text);
        case ElementNode(:final children):
          buffer.write(_text(children));
        case _:
          break;
      }
    }
    return buffer.toString();
  }

  static String _slug(String text) =>
      text.trim().toLowerCase().replaceAll(_drop, '').replaceAll(_space, '-');
}
