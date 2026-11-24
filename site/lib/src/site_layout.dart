import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';
import 'package:jaspr_content/jaspr_content.dart';

import 'analytics.dart';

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

    // 소개 글을 읽는 동안 앱을 미리 당겨 둔다.
    //
    // Flutter 웹은 첫 프레임까지 2.25MB 를 받아야 해서 3G 에서 12.4초 동안
    // 빈 화면이다(실측). 그런데 이 페이지에 온 사람은 글을 몇 초 읽은 뒤에
    // 버튼을 누른다 — 그 몇 초가 그냥 버려지고 있었다.
    //
    // `prefetch` 는 브라우저가 한가할 때 낮은 우선순위로 받으므로 이 페이지가
    // 느려지지 않는다. canvaskit 과 글꼴은 다른 도메인이라 연결만 미리 연다.
    yield link(rel: 'prefetch', href: '/app/flutter_bootstrap.js');
    yield link(rel: 'prefetch', href: '/app/main.dart.js');
    yield link(
      rel: 'preconnect',
      href: 'https://www.gstatic.com',
      attributes: {'crossorigin': ''},
    );
    yield link(
      rel: 'preconnect',
      href: 'https://fonts.gstatic.com',
      attributes: {'crossorigin': ''},
    );

    // content/site.yaml 의 analyticsToken 이 비어 있으면 아무것도 안 나간다.
    if (analyticsBeacon(page.data.site['analyticsToken']) case final beacon?) {
      yield beacon;
    }
  }

  @override
  Component buildBody(Page page, Component child) => main_([child]);
}
