import 'package:jaspr/server.dart';
import 'package:jaspr_content/jaspr_content.dart';
import 'package:jaspr_content/theme.dart';

import 'main.server.options.dart';
import 'src/hangul_heading_ids.dart';
import 'src/site_layout.dart';

/// 소개 페이지를 정적 HTML로 미리 렌더링한다.
///
/// Flutter 웹은 모든 것을 `<canvas>`에 그려서 크롤러가 읽을 본문이 0자다.
/// 그래서 색인될 글은 여기 따로 둔다 — Flutter 공식 FAQ가 권하는 방식이고,
/// flutter.dev와 dart.dev도 같은 패키지를 쓴다.
///
/// 구조는 공식 `sites/www/lib/main.server.dart`와 같다. `ContentApp.custom`에
/// 로더를 주고, 페이지별 설정을 [PageConfig.all]로 한 벌 만들어 넘긴다.
///
/// [ContentTheme]은 `jaspr_content.dart`가 아니라 `theme.dart`에 있다.
void main() {
  Jaspr.initializeApp(options: defaultServerOptions);

  runApp(
    ContentApp.custom(
      loaders: [FilesystemLoader('content', filterExtensions: {'.md'})],
      eagerlyLoadAllPages: true,
      configResolver: PageConfig.all(
        // content/ 안의 yaml을 파일 이름을 키로 삼아 올린다.
        // site.yaml -> page.data.site
        dataLoaders: [FilesystemDataLoader('content')],
        parsers: [const MarkdownParser()],
        // 한글 제목의 id를 다시 만든다. markdown 기본 생성기는 한글을
        // 버려서 서로 다른 제목이 같은 id가 된다.
        extensions: [const HangulHeadingIds()],
        layouts: [const SiteLayout()],
        // 직접 만든 CSS를 쓴다. 공식도 `ContentTheme.none()`을 쓰고
        // 자기 스타일시트를 붙인다.
        theme: const ContentTheme.none(),
      ),
    ),
  );
}
