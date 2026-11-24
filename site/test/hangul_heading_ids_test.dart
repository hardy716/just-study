import 'package:jaspr_content/jaspr_content.dart';
import 'package:site/src/hangul_heading_ids.dart';
import 'package:test/test.dart';

/// 제목 id는 앵커 링크의 주소다. 중복되면 링크가 엉뚱한 곳으로 가고,
/// 중복 id 자체가 유효하지 않은 HTML이다.
///
/// `package:markdown`은 ASCII가 아닌 글자를 전부 버려서 한국어 제목이
/// 서로 같은 id가 된다. 아무 경고도 없이 통과한다 — 그래서 테스트로 붙든다.
void main() {
  Future<List<Node>> apply(List<Node> nodes) =>
      const HangulHeadingIds().apply(_FakePage(), nodes);

  // markdown이 만들어 주는 망가진 id를 흉내낸다.
  ElementNode heading(String level, String text) =>
      ElementNode(level, {'id': '--'}, [TextNode(text)]);

  String? idOf(Node node) => (node as ElementNode).attributes['id'];

  test('한글 제목에서 한글을 버리지 않는다', () async {
    final result = await apply([heading('h2', '어떤 활동이 있나요')]);

    expect(idOf(result.single), '어떤-활동이-있나요');
  });

  test('서로 다른 한글 제목은 서로 다른 id를 갖는다', () async {
    final result = await apply([
      heading('h2', '어떤 활동이 있나요'),
      heading('h2', '누구를 위한 것인가요'),
    ]);

    expect(idOf(result[0]), isNot(idOf(result[1])));
  });

  test('같은 제목이 두 번 나오면 뒤에 번호가 붙는다', () async {
    final result = await apply([
      heading('h2', '어떤 활동이 있나요'),
      heading('h2', '어떤 활동이 있나요'),
    ]);

    expect(idOf(result[0]), '어떤-활동이-있나요');
    expect(idOf(result[1]), '어떤-활동이-있나요-2');
  });

  test('중첩된 제목도 집합을 공유한다', () async {
    // 형제가 아니라 자식으로 들어와도 중복을 봐야 한다.
    final result = await apply([
      heading('h2', '같은 제목'),
      ElementNode('div', {}, [heading('h3', '같은 제목')]),
    ]);

    final nested = (result[1] as ElementNode).children!.single;

    expect(idOf(result[0]), '같은-제목');
    expect(idOf(nested), '같은-제목-2');
  });

  test('제목이 아닌 요소는 건드리지 않는다', () async {
    final result = await apply([
      ElementNode('p', {'id': 'keep'}, [TextNode('문단')]),
    ]);

    expect(idOf(result.single), 'keep');
  });

  test('글자가 하나도 없는 제목은 원래 id를 둔다', () async {
    // 이미지만 있는 제목 같은 경우다. 빈 id를 만드는 것보다 낫다.
    final result = await apply([ElementNode('h2', {'id': 'orig'}, [])]);

    expect(idOf(result.single), 'orig');
  });
}

class _FakePage implements Page {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
