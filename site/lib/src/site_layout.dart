import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_content/jaspr_content.dart';

/// 스타일시트를 붙인 레이아웃.
///
/// [EmptyLayout]은 `<main>`만 감싸 주고 `<head>`에는 frontmatter에서 온
/// 메타만 넣는다. `<link rel="stylesheet">`는 frontmatter로 만들 수 없어서
/// [buildHead]를 넓힌다.
///
/// `super.buildHead(page)`를 **반드시** 먼저 흘려보내야 한다. 그게 title과
/// og 태그를 만드는 자리다 — 빠뜨리면 SEO 메타가 통째로 사라진다.
class SiteLayout extends PageLayoutBase {
  const SiteLayout();

  @override
  String get name => 'site';

  @override
  Iterable<Component> buildHead(Page page) sync* {
    yield* super.buildHead(page);
    yield link(rel: 'stylesheet', href: '/styles.css');
  }

  @override
  Component buildBody(Page page, Component child) => main_([child]);
}
