# SEO 소개 페이지 (Jaspr + jaspr_content) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 크롤러가 읽을 글이 **0자**인 사이트에, `jaspr_content`로 미리 렌더링한 한국어 소개 페이지를 루트에 두고 Flutter 앱을 `/app/`으로 옮겨 색인될 수 있는 상태를 만든다.

**Architecture:** Flutter 웹은 모든 것을 `<canvas>`에 그려서 본문이 0자다(실측). Flutter 공식 FAQ가 권하는 대로 **앱과 콘텐츠를 분리한다** — 저장소 안에 독립 패키지 `site/`를 두고 `jaspr_content`로 정적 HTML을 미리 생성해 루트에 올리고, 지금의 Flutter 앱은 `/app/`으로 내린다. 두 산출물을 `public/`에 합쳐 한 번에 배포한다.

**Tech Stack:** `jaspr ^0.24.0-beta.2` · `jaspr_content ^0.6.0-beta.1` · `markdown ^7.3.1` · Dart 3.14 · Firebase Hosting

---

## 이 계획의 근거 — 전부 실측했다

계획을 쓰기 전에 스파이크를 돌려서 확인한 것들이다. **추측이 아니다.**

| 확인한 것 | 결과 |
|---|---|
| 공식(flutter.dev, dart.dev, docs.flutter.dev)이 고정한 버전 | `jaspr ^0.24.0-beta.2`, `jaspr_content ^0.6.0-beta.1`, sdk `^3.14.0-0` |
| 그 스택이 우리 Dart 3.14.0에서 해석되는가 | 된다 (83 dependencies) |
| 생성된 HTML에 본문이 있는가 | `<h1>바로 공부</h1><p>하루 몇 분…</p>` — 있다 |
| `<html lang>` | frontmatter/`site.yaml`의 `lang`에서 자동 |
| og 태그를 손으로 써야 하는가 | **아니다.** `PageLayoutBase.buildHead`가 자동 생성 |
| sitemap.xml | `jaspr build --sitemap-domain`이 `lastmod`까지 자동 |
| 한글 제목의 id | **깨진다.** 아래 "함정" 참고 |

### 공식이 베타를 쓴다

중요한 사실 교정이다. `jaspr_content`의 **stable 최신은 0.5.4**이고, 0.6.x는 아직 베타다(`0.6.0-beta.1`, 2026-11-19 공개). 그런데 flutter.dev·dart.dev·docs.flutter.dev **셋 다 베타를 고정해 쓴다**:

```yaml
# flutter/website @ sites/www/pubspec.yaml
environment:
  sdk: ^3.14.0-0
dependencies:
  jaspr: ^0.24.0-beta.2
  jaspr_content: ^0.6.0-beta.1
  markdown: ^7.3.1
jaspr:
  mode: static
```

"공식처럼"은 곧 "베타를 쓴다"는 뜻이다. 이 계획은 그 선택을 따른다. **다르게 가고 싶으면 지금 말할 것** — stable 0.5.4로 내리면 `PageConfig.all`로 감싸는 0.6 구조가 아니라 0.5의 평평한 구조를 써야 해서 아래 코드가 통째로 달라진다.

그리고 이것이 **Flutter 업그레이드가 필요했던 이유**다. 공식 설정의 `sdk: ^3.14.0-0`을 Dart 3.11.5는 만족하지 못한다. (패키지 자체는 `^3.13.0`만 요구한다 — 3.14가 필요했던 건 공식 구성을 그대로 따르기 위해서다.)

---

## 미리 확인한 함정 — 여기서 시간을 버린다

### 1. 전역 Dart 도구가 전부 깨져 있다

Dart 3.11 → 3.14 점프가 **전역 활성 패키지의 스냅샷을 전부 무효화했다**. 실측:

```
flutterfire  Can't load Kernel binary: Invalid kernel binary format version (expected 141, found 127).
fvm          (같음)   jaspr (같음)   melos (같음)   patrol (같음)   very_good (같음)
metrics      Can't load Kernel binary: ... (expected 141, found 125).
```

`jaspr_cli`는 Task 1에서 되살린다. **나머지는 이 계획의 범위가 아니다** — 쓸 때 각자 `dart pub global activate <이름>` 하면 된다(버전이 함께 올라갈 수 있으니 다른 프로젝트에 영향이 있는지 보고 하라).

### 2. `jaspr create` 템플릿은 쓰지 않는다

`jaspr create -m static -r multi-page site`를 돌리면 **의존성 해석에 실패한다**:

```
[ERROR] Try upgrading your constraint on jaspr_router: dart pub add jaspr_router:^0.10.0-beta.2
[ERROR] Failed to get dependencies
```

템플릿의 `jaspr_router` 제약이 0.24 베타와 맞지 않는다. 게다가 템플릿은 `jaspr_content`가 아니라 Dart로 라우트를 쓰는 평범한 Jaspr 앱을 만든다. **손으로 쓴다** (Task 1이 전체 내용을 준다).

### 3. 한글 제목의 id가 충돌한다 — 조용히

`package:markdown`의 자동 id 생성기는 ASCII가 아닌 글자를 **전부 버린다**. 실측:

```html
<h1 id="-">바로 공부</h1>
<h2 id="--">어떤 활동이 있나요</h2>
<h2 id="--">누구를 위한 것인가요</h2>   <!-- 같은 id! -->
```

중복 id는 유효하지 않은 HTML이고 앵커 링크가 깨진다. **그리고 아무 경고도 없다.**

`{#custom-id}` 문법으로 피할 수 있나 시도했는데 **안 된다** — 본문에 그대로 새어 나온다(`<h1 id="--top">바로 공부 {#top}`). Task 2가 `PageExtension`으로 고친다.

### 4. 산출물의 98%가 죽은 코드다

`jaspr build`의 결과는 283개 파일 2.4MB인데, 그중 **진짜는 5개뿐**이다:

```
index.html  sitemap.xml  favicon.ico  images/logo.svg  .build.manifest
```

나머지 278개는 `packages/` 아래의 `intl` 날짜 데이터, `analyzer` 소스, dev_compiler JS다. `index.html`의 `<script>` 태그는 **0개**라 전부 도달 불가능하다. `packages/analyzer/src/wolf/README.md` 같은 게 웹에 노출되면 색인될 수도 있다.

`build_web_compilers`를 빼면 해결되나 시도했는데 **더 나빠진다** — 2756개 38MB. 웹 컴파일러 없이는 패키지 자산을 날것으로 복사한다. **필수 의존성이다.** Task 6이 복사 단계에서 걸러낸다.

### 5. 루트 `analysis_options.yaml`이 `site/`를 분석하려 든다

`site/`는 별도 패키지인데 루트 아래에 있어서 `flutter analyze`가 집어삼킬 수 있다. 루트는 `jaspr`를 모르니 "Target of URI doesn't exist"가 쏟아진다. Task 1이 제외한다.

### 6. `site/web/`이 비어 있으면 빌드가 실패한다

실행 중에 발견했다. `site/web/`에 파일이 하나도 없으면:

```
[BUILDER] [ERROR] No assets exist in web, skipping output.
[ERROR] FailureType: 73
```

`index.html`도 만들어지지 않는다. 그래서 Task 1이 `robots.txt`를 먼저 넣는다
(원래 Task 4에 있던 것을 앞으로 당겼다).

### 7. frontmatter의 `meta:`를 맵으로 쓰면 og 태그가 깨진다

실행 중에 발견했다. `meta:`를 맵으로 쓰면 `name=`으로 나온다:

```yaml
meta:
  og:type: website      # -> <meta name="og:type" ...>   틀렸다
```

Open Graph는 `property=`를 요구한다. `name="og:*"`는 **카카오톡과 페이스북이
무시한다** — 링크를 공유해도 미리보기가 안 뜬다. 리스트로 쓰면 적은 속성이
그대로 나간다:

```yaml
meta:
  - property: og:type
    content: website
```

`og:title`과 `og:description`은 `PageLayoutBase`가 알아서 `property=`로
만들어 주므로 `meta:`에 또 적지 않는다.

### 8. `ContentTheme`은 다른 파일에 있다

`package:jaspr_content/jaspr_content.dart`에 **없다**. `package:jaspr_content/theme.dart`를 따로 import해야 한다. 공식도 그렇게 한다.

그리고 레이아웃 이름은 `EmptyLayout` / `DocsLayout` / `BlogLayout` 셋뿐이다. `SimpleLayout`은 **없다**.

---

## 두 가지 결정 — 다르게 하고 싶으면 지금 말할 것

**결정 1 — 앱이 `/app/`으로 내려간다.** 지금 `https://hardy-just-study.web.app/`를 열면 앱이 뜬다. 이 작업 뒤에는 소개 페이지가 뜨고, 앱은 `/app/`이다. 루트에 글이 없으면 색인될 게 없으니 SEO 작업의 핵심이다. 사용자가 거의 없다고 하셨으니 지금이 옮기기 가장 싼 시점이다. 북마크한 사람은 소개 페이지를 보고 버튼을 한 번 더 누르게 된다.

**결정 2 — 한 번에 배포한다.** `site/`와 Flutter 앱을 각각 빌드해 `public/`에 합치고 `firebase deploy` 한 번으로 올린다. 호스팅 사이트를 둘로 나누지 않는다.

---

## File Structure

```
just-study/
├─ lib/ test/ web/          # Flutter 앱 — 그대로. web/ 메타만 Task 5에서 손본다
├─ site/                    # 새 독립 패키지 (워크스페이스 멤버 아님)
│  ├─ pubspec.yaml
│  ├─ analysis_options.yaml
│  ├─ content/
│  │  ├─ site.yaml          # lang, titleBase, favicon — 모든 페이지 공통
│  │  └─ index.md           # 소개 페이지 본문 + frontmatter(SEO 메타)
│  ├─ lib/
│  │  ├─ main.server.dart   # ContentApp.custom — 공식과 같은 모양
│  │  └─ src/
│  │     └─ hangul_heading_ids.dart
│  ├─ test/
│  │  └─ hangul_heading_ids_test.dart
│  └─ web/
│     ├─ robots.txt
│     └─ styles.css
├─ tool/
│  └─ build_site.sh         # 둘을 빌드해 public/으로 합친다
├─ firebase.json            # public: "public" 으로 바꾸고 catch-all 버그를 고친다
└─ analysis_options.yaml    # site/** 제외 추가
```

**왜 워크스페이스가 아닌가:** 공식 저장소들은 pub 워크스페이스를 쓰지만, 워크스페이스는 **루트가 코드를 가질 수 없는 컨테이너**여야 한다(`name: _`). 우리 루트는 Flutter 앱 자체다. 앱을 `app/`으로 통째로 옮기는 건 이 작업의 범위를 한참 넘는다. `site/`를 독립 패키지로 두면 `cd site && jaspr build` 한 줄로 끝난다.

---

## 테스트를 어디에 두는가

- **`site/test/`** — 순수 Dart 단위 테스트. `dart test`로 돈다. Task 2의 `PageExtension`이 여기 있다.
- **빌드 산출물 검증** — 파일이 있어야 의미가 있으므로 테스트가 아니라 `tool/build_site.sh`의 **검증 단계**로 넣는다. 빌드가 깨지면 스크립트가 0이 아닌 코드로 죽는다.
- **Flutter 앱 테스트 186개** — 건드리지 않는다. Task 5에서 `web/` 메타를 바꿔도 테스트는 `lib/`만 본다.

---

## Task 1: `site/` 패키지 뼈대

**Files:**
- Create: `site/pubspec.yaml`, `site/analysis_options.yaml`, `site/lib/main.server.dart`, `site/content/site.yaml`, `site/content/index.md`, `site/.gitignore`
- Modify: `analysis_options.yaml` (루트)

- [ ] **Step 1: `jaspr_cli`를 공식과 같은 베타로 되살린다**

Dart 3.14 점프로 전역 스냅샷이 깨져 있다. 먼저 확인:

```bash
jaspr --version
```

`Can't load Kernel binary: Invalid kernel binary format version` 가 나오면(나올 것이다):

```bash
dart pub global activate jaspr_cli 0.24.0-beta.2
jaspr --version
```

기대 출력: `0.24.0-beta.2`

- [ ] **Step 2: `site/pubspec.yaml`을 만든다**

```yaml
name: site
description: 바로 공부 소개 페이지. Jaspr로 미리 렌더링한 정적 HTML.
publish_to: none

environment:
  sdk: ^3.14.0-0

dependencies:
  jaspr: ^0.24.0-beta.2
  jaspr_content: ^0.6.0-beta.1
  markdown: ^7.3.1

dev_dependencies:
  build_runner: ^2.15.1
  # 빼면 안 된다. 없으면 build_runner가 패키지 자산을 날것으로 복사해서
  # 산출물이 283개 2.4MB에서 2756개 38MB로 늘어난다. 실측했다.
  build_web_compilers: ^4.8.12
  jaspr_builder: ^0.24.0-beta.2
  # analysis_options.yaml 이 `include: package:lints/...` 로 가리키므로
  # 의존성으로 선언돼 있어야 한다. 없으면 분석기가 include 를 못 찾는다.
  lints: ^6.0.0
  test: ^1.31.1

jaspr:
  mode: static
```

- [ ] **Step 3: `site/analysis_options.yaml`과 `site/.gitignore`**

`site/analysis_options.yaml`:

```yaml
include: package:lints/recommended.yaml

analyzer:
  exclude:
    - build/**
```

`site/.gitignore`:

```
.dart_tool/
build/
```

- [ ] **Step 4: 루트 `analysis_options.yaml`에서 `site/`를 제외한다**

`site/`는 별도 패키지인데 루트 아래에 있어서 `flutter analyze`가 집어삼킨다. 루트는 `jaspr`를 모르니 "Target of URI doesn't exist"가 쏟아진다.

현재 파일의 `analyzer:` 블록(`flutter pub get`이 자동으로 넣은 것)을 찾아 `site/**`를 더한다:

```yaml
analyzer:
  exclude:
    - build/**
    - web/**
    - site/**
```

- [ ] **Step 5: `site/content/site.yaml`**

모든 페이지가 공유하는 데이터다. `FilesystemDataLoader('content')`가 파일 이름을 키로 삼아 `site`로 올려 준다.

```yaml
lang: ko
titleBase: 바로 공부
```

- [ ] **Step 6: `site/content/index.md` — 최소판**

지금은 빌드가 되는지만 본다. 진짜 본문은 Task 3에서 쓴다.

```markdown
---
title: 50·60대를 위한 인지 활동
description: 시계 읽기, 덧셈과 뺄셈, 순서 기억하기를 매일 조금씩. 설치도 가입도 없습니다.
---

# 바로 공부

하루 몇 분, 머리를 쓰는 간단한 활동입니다.
```

- [ ] **Step 6b: `site/web/robots.txt` — 지금 넣어야 한다**

`site/web/`이 비어 있으면 빌드가 `No assets exist in web`으로 **실패한다**.
`robots.txt`는 어차피 필요하니 여기서 넣는다.

```
User-agent: *
Allow: /

# Flutter 앱(/app/)은 캔버스에 그려서 크롤러가 읽을 게 없다. 막지는 않는다 —
# 색인해 봐야 본문이 0자일 뿐이고, 막으면 사람이 공유한 링크의 미리보기도
# 안 나온다.

Sitemap: https://hardy-just-study.web.app/sitemap.xml
```

- [ ] **Step 7: `site/lib/main.server.dart`**

공식 `sites/www/lib/main.server.dart`와 같은 모양이다 — 우리에게 필요 없는 것(블로그, 에셋 매니저, 20개 컴포넌트)만 뺐다.

```dart
import 'package:jaspr/server.dart';
import 'package:jaspr_content/jaspr_content.dart';
import 'package:jaspr_content/theme.dart';

import 'main.server.options.dart';

/// 소개 페이지를 정적 HTML로 미리 렌더링한다.
///
/// 구조는 flutter.dev / dart.dev가 쓰는 것과 같다 — `ContentApp.custom`에
/// 로더를 주고, 페이지별 설정을 [PageConfig.all]로 한 벌 만들어 넘긴다.
///
/// `ContentTheme`은 `jaspr_content.dart`가 아니라 `theme.dart`에 있다.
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
        // 직접 만든 CSS를 쓴다. 공식도 `ContentTheme.none()`을 쓰고
        // 자기 스타일시트를 붙인다.
        layouts: [const EmptyLayout()],
        theme: const ContentTheme.none(),
      ),
    ),
  );
}
```

- [ ] **Step 8: 의존성을 받고 빌드한다**

```bash
cd site && dart pub get && jaspr build --sitemap-domain https://hardy-just-study.web.app
```

기대 출력의 끝:

```
┌───────────────────────────────────────────┐
│  Completed building site to build/jaspr/  │
└───────────────────────────────────────────┘
```

- [ ] **Step 9: 크롤러가 보는 것을 직접 확인한다 — 이 작업의 전부다**

```bash
cd site && cat build/jaspr/index.html
```

반드시 아래가 **모두** 보여야 한다:

- `<html lang="ko">`
- `<title>50·60대를 위한 인지 활동 | 바로 공부</title>` — `titleBase`가 뒤에 붙는다
- `<meta name="description" content="시계 읽기, …"/>`
- `<meta property="og:title" …/>` 와 `<meta property="og:description" …/>`
- `<body>` 안에 **진짜 글자**: `<h1 ...>바로 공부</h1><p>하루 몇 분, …</p>`

하나라도 없으면 멈추고 보고하라. og 태그를 손으로 쓰지 않았는데 나오는 게 정상이다 — `PageLayoutBase.buildHead`가 frontmatter를 읽어 만든다.

- [ ] **Step 10: 지금 앱과 비교해 숫자로 확인한다**

```bash
# 새 소개 페이지의 본문 글자 수
cd site && python3 -c "
import re,sys
h=open('build/jaspr/index.html').read()
body=re.search(r'<body>(.*)</body>',h,re.S).group(1)
print('소개 페이지 본문:', len(re.sub(r'<[^>]+>','',body).strip()), '자')
"
# 지금 배포된 앱의 본문 글자 수
curl -s https://hardy-just-study.web.app/ | python3 -c "
import re,sys
h=sys.stdin.read()
m=re.search(r'<body[^>]*>(.*)</body>',h,re.S)
print('지금 앱 본문:', len(re.sub(r'<[^>]+>','',m.group(1)).strip()) if m else 0, '자')
"
```

기대: 소개 페이지는 수십 자 이상, 앱은 0자에 가깝다. **이 대비가 작업의 이유다.**

- [ ] **Step 11: 커밋**

```bash
git add site/ analysis_options.yaml
git commit -m "feat: jaspr_content로 소개 페이지 뼈대를 만든다"
```

---

## Task 2: 한글 제목 id 고치기

**Files:**
- Create: `site/lib/src/hangul_heading_ids.dart`, `site/test/hangul_heading_ids_test.dart`
- Modify: `site/lib/main.server.dart`

- [ ] **Step 1: 문제를 먼저 눈으로 본다**

`site/content/index.md` 끝에 제목 셋을 임시로 더한다:

```markdown

## 어떤 활동이 있나요

시계 읽기와 덧셈·뺄셈이 있습니다.

## 누구를 위한 것인가요

50대와 60대를 생각하며 만들었습니다.
```

빌드하고 id를 본다:

```bash
cd site && jaspr build --sitemap-domain https://hardy-just-study.web.app \
  && grep -o '<h[12] id="[^"]*"' build/jaspr/index.html
```

기대 출력 — **고장난 상태를 확인하는 단계다**:

```
<h1 id="-"
<h2 id="--"
<h2 id="--"
```

두 `<h2>`의 id가 같다. 이게 고칠 대상이다.

- [ ] **Step 2: 실패하는 테스트를 쓴다**

`site/test/hangul_heading_ids_test.dart`:

```dart
import 'package:jaspr_content/jaspr_content.dart';
import 'package:site/src/hangul_heading_ids.dart';
import 'package:test/test.dart';

/// 제목 id는 앵커 링크의 주소다. 중복되면 링크가 엉뚱한 곳으로 가고
/// 중복 id 자체가 유효하지 않은 HTML이다.
void main() {
  Future<List<Node>> apply(List<Node> nodes) =>
      const HangulHeadingIds().apply(_FakePage(), nodes);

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
}

class _FakePage implements Page {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
```

- [ ] **Step 3: 테스트가 실패하는지 확인한다**

```bash
cd site && dart test test/hangul_heading_ids_test.dart
```

기대: 컴파일 실패. `site/lib/src/hangul_heading_ids.dart`가 아직 없다.

- [ ] **Step 4: 확장을 구현한다**

`site/lib/src/hangul_heading_ids.dart`:

```dart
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

    Node keep() =>
        rebuilt == null ? node : ElementNode(node.tag, node.attributes, rebuilt);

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
```

- [ ] **Step 5: 테스트가 통과하는지 확인한다**

```bash
cd site && dart test test/hangul_heading_ids_test.dart
```

기대: `+5: All tests passed!`

- [ ] **Step 6: 테스트에 이빨이 있는지 확인한다 (teeth check)**

테스트가 진짜로 무언가를 붙들고 있는지 본다. `hangul_heading_ids.dart`의 `apply`에서 집합을 한 벌 쓰는 부분을 **일부러 망가뜨린다**:

```dart
    return [for (final node in nodes) _walk(node, <String>{})];
```

```bash
cd site && dart test test/hangul_heading_ids_test.dart
```

기대: `같은 제목이 두 번 나오면 뒤에 번호가 붙는다`와 `중첩된 제목도 집합을 공유한다`가 **실패**한다. 실패하지 않으면 테스트가 가짜다 — 멈추고 보고하라.

확인했으면 **바이트 단위로 원상 복구**하고 다시 통과시킨다.

- [ ] **Step 7: `main.server.dart`에 연결한다**

import를 더한다:

```dart
import 'src/hangul_heading_ids.dart';
```

`PageConfig.all`의 `parsers:` 바로 아래에 더한다:

```dart
        extensions: [const HangulHeadingIds()],
```

- [ ] **Step 8: 실제 빌드에서 고쳐졌는지 확인한다**

```bash
cd site && jaspr build --sitemap-domain https://hardy-just-study.web.app \
  && grep -o '<h[12] id="[^"]*"' build/jaspr/index.html \
  && echo "--- 중복 개수 ---" \
  && grep -o 'id="[^"]*"' build/jaspr/index.html | sort | uniq -d | wc -l
```

기대:

```
<h1 id="바로-공부"
<h2 id="어떤-활동이-있나요"
<h2 id="누구를-위한-것인가요"
--- 중복 개수 ---
0
```

- [ ] **Step 9: 커밋**

```bash
git add site/
git commit -m "fix: 한글 제목의 id가 서로 충돌하지 않게 한다"
```

---

## Task 3: 소개 페이지 본문과 스타일

**Files:**
- Modify: `site/content/index.md`, `site/content/site.yaml`
- Create: `site/web/styles.css`

- [ ] **Step 1: `site/content/index.md`를 제대로 쓴다**

Task 2에서 임시로 더한 제목들을 지우고 전체를 바꾼다. frontmatter가 곧 SEO 메타다 — `PageLayoutBase`가 읽어서 `<head>`를 만든다.

```markdown
---
title: 50·60대를 위한 인지 활동
description: 시계 읽기, 덧셈과 뺄셈, 순서 기억하기, 단어 기억하기, 색깔 고르기. 설치도 가입도 없이 웹에서 바로 시작합니다.
keywords: [인지활동, 두뇌운동, 시계읽기, 암산, 기억력, 어르신, 치매예방]
image: /images/og.png
meta:
  og:type: website
  og:url: https://hardy-just-study.web.app/
  og:locale: ko_KR
  twitter:card: summary_large_image
---

# 바로 공부

하루 몇 분, 머리를 쓰는 다섯 가지 활동입니다.
설치할 것도 가입할 것도 없습니다. 버튼 하나로 바로 시작합니다.

[바로 시작하기](/app/)

## 어떤 활동이 있나요

**시계 읽기** — 바늘이 가리키는 시각을 읽습니다.

**덧셈과 뺄셈** — 두 자리 수를 더하고 뺍니다.

**순서 기억하기** — 잠깐 보여 준 단어를 본 순서대로 누릅니다.

**단어 기억하기** — 잠깐 보여 준 단어를 순서 없이 모두 찾습니다.

**색깔 고르기** — 글자의 **뜻**에 맞는 색을 고릅니다. 글자가 쓰인 색에
속지 않아야 합니다.

## 어떻게 만들었나요

50대와 60대가 쓰기 편하도록 만들었습니다.

- 글씨와 버튼을 크게 했습니다. 모든 버튼이 최소 64픽셀 높이입니다.
- 색만으로 알려 주지 않습니다. 글자와 모양으로도 같이 알려 줍니다.
- 색 대비를 WCAG 기준(본문 4.5:1)에 맞췄습니다.
- 기록을 남기지 않습니다. 점수도 저장하지 않습니다.

## 얼마나 걸리나요

한 번에 다섯 문제입니다. 쉬움·보통·어려움 중에서 고를 수 있습니다.
오래 걸려도 몇 분입니다.

[바로 시작하기](/app/)
```

**주의:** `image: /images/og.png`를 frontmatter에 적었다면 그 파일이 실제로 있어야 한다. 없으면 Step 3에서 지우거나 만든다.

- [ ] **Step 2: `site/content/site.yaml`에 favicon을 더한다**

```yaml
lang: ko
titleBase: 바로 공부
favicon: /favicon.png
```

Flutter 앱의 `web/favicon.png`를 `site/web/favicon.png`로 복사한다:

```bash
cp web/favicon.png site/web/favicon.png
```

- [ ] **Step 3: og 이미지를 준비하거나 참조를 지운다**

Flutter 앱에 쓸 만한 이미지가 있으면 쓴다:

```bash
ls web/icons/
```

`Icon-512.png`가 있으면:

```bash
mkdir -p site/web/images && cp web/icons/Icon-512.png site/web/images/og.png
```

없으면 `index.md`의 frontmatter에서 `image:` 줄과 `twitter:card` 줄을 **지운다**. 없는 이미지를 가리키는 og 태그는 없느니만 못하다.

- [ ] **Step 4: `site/web/styles.css`를 만든다**

50·60대가 읽을 페이지다. 앱과 같은 기준을 쓴다 — 큰 글씨, 넉넉한 줄간격, 충분한 대비.

```css
/* 바로 공부 소개 페이지.
 *
 * 읽는 사람이 50~60대라는 전제는 앱과 같다. 본문 20px, 줄간격 1.8,
 * 버튼 높이 64px — 앱의 `AppTheme.minTapHeight`와 같은 값이다.
 *
 * 색은 앱의 라이트 테마에서 가져왔다. 배경 대비 본문 #1A1C1E 는 15.8:1 로
 * WCAG AAA 기준(7:1)을 넘는다. */

:root {
  --bg: #FDFCFF;
  --fg: #1A1C1E;
  --muted: #42474E;
  --brand: #2E5C8A;
  --surface: #EFF1F5;
}

@media (prefers-color-scheme: dark) {
  :root {
    --bg: #1A1C1E;
    --fg: #E2E2E6;
    --muted: #C2C7CF;
    --brand: #9FCAFF;
    --surface: #2B2F33;
  }
}

* { box-sizing: border-box; }

body {
  margin: 0;
  background: var(--bg);
  color: var(--fg);
  font-family: "Pretendard", "Apple SD Gothic Neo", "Malgun Gothic",
    system-ui, sans-serif;
  font-size: 20px;
  line-height: 1.8;
  word-break: keep-all; /* 한국어는 단어 중간에서 끊지 않는다 */
}

main {
  max-width: 44rem;
  margin: 0 auto;
  padding: 3rem 1.5rem 6rem;
}

h1 {
  font-size: 2.6rem;
  line-height: 1.3;
  margin: 0 0 1.5rem;
  color: var(--brand);
}

h2 {
  font-size: 1.7rem;
  line-height: 1.4;
  margin: 3.5rem 0 1rem;
  padding-top: 1.5rem;
  border-top: 2px solid var(--surface);
}

p { margin: 1.2rem 0; }

strong { color: var(--brand); }

ul { padding-left: 1.4rem; }
li { margin: 0.8rem 0; }

/* 시작하기 버튼. 글자만 있는 링크가 아니라 누를 것으로 보여야 한다. */
main p > a[href="/app/"] {
  display: block;
  min-height: 64px;
  margin: 2rem 0;
  padding: 1rem 2rem;
  background: var(--brand);
  color: var(--bg);
  font-size: 1.3rem;
  font-weight: 700;
  text-align: center;
  text-decoration: none;
  border-radius: 12px;
  line-height: 2.2;
}

main p > a[href="/app/"]:hover,
main p > a[href="/app/"]:focus-visible {
  filter: brightness(1.15);
}

main p > a[href="/app/"]:focus-visible {
  outline: 3px solid var(--fg);
  outline-offset: 3px;
}
```

- [ ] **Step 5: 스타일시트를 `<head>`에 연결한다**

`EmptyLayout`은 스타일시트를 붙여 주지 않는다. `site.yaml`의 `meta`로는 `<link>`를 못 만든다. `site/content/index.md`의 frontmatter에 넣을 수 없으므로, `main.server.dart`에서 레이아웃을 감싼다.

`site/lib/src/site_layout.dart`를 만든다:

```dart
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
```

`main.server.dart`에서 `EmptyLayout`을 바꾼다:

```dart
import 'src/site_layout.dart';
```

```dart
        layouts: [const SiteLayout()],
```

- [ ] **Step 6: 빌드하고 확인한다**

```bash
cd site && jaspr build --sitemap-domain https://hardy-just-study.web.app
grep -E "stylesheet|og:|description|<title>|lang=" build/jaspr/index.html
```

기대: `lang="ko"`, `<title>`, `og:title`, `description`, `og:description`, `og:type`, `og:url`, `og:locale`, 그리고 `<link rel="stylesheet" href="/styles.css"/>`가 모두 보인다.

**`<title>`이 사라졌다면** `super.buildHead(page)`를 빠뜨린 것이다.

- [ ] **Step 7: 눈으로 본다**

```bash
cd site/build/jaspr && python3 -m http.server 8787
```

브라우저로 `http://localhost:8787` 을 연다. 확인할 것:

- 글씨가 충분히 큰가 (본문 20px)
- '바로 시작하기'가 **버튼처럼** 보이는가
- 다크 모드로 바꿔도 읽히는가 (macOS 시스템 설정)
- 창을 좁혀도(360px) 가로 스크롤이 생기지 않는가

확인했으면 `Ctrl-C`.

- [ ] **Step 8: 커밋**

```bash
git add site/
git commit -m "feat: 소개 페이지 본문과 스타일을 쓴다"
```

---

## Task 4: robots.txt와 sitemap

**Files:**
- Create: `site/web/robots.txt`
- Modify: 없음 (sitemap은 CLI가 만든다)

- [ ] **Step 1: `site/web/robots.txt`**

`site/web/`의 파일은 빌드 산출물의 루트로 그대로 복사된다(`favicon.png`, `styles.css`와 같은 길).

```
User-agent: *
Allow: /

# Flutter 앱은 캔버스에 그려서 크롤러가 읽을 게 없다. 막지는 않는다 —
# 색인해 봐야 본문이 0자일 뿐이고, 막으면 사람이 공유한 링크의 미리보기도
# 안 나온다.

Sitemap: https://hardy-just-study.web.app/sitemap.xml
```

- [ ] **Step 2: 빌드하고 둘 다 나오는지 확인한다**

```bash
cd site && jaspr build --sitemap-domain https://hardy-just-study.web.app
cat build/jaspr/robots.txt
cat build/jaspr/sitemap.xml
```

기대하는 `sitemap.xml`:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
  <url>
    <loc>https://hardy-just-study.web.app/</loc>
    <lastmod>2026-11-24T...</lastmod>
  </url>
</urlset>
```

`<loc>`에 도메인이 제대로 붙었는지 본다. `--sitemap-domain`을 빠뜨리면 **sitemap.xml 자체가 안 만들어진다** — 조용히.

- [ ] **Step 3: 커밋**

```bash
git add site/
git commit -m "feat: robots.txt를 두고 sitemap을 생성한다"
```

---

## Task 5: Flutter 앱의 메타와 `/app/` 이동

**Files:**
- Modify: `web/index.html`, `web/manifest.json`

- [ ] **Step 1: 지금 상태를 본다**

```bash
grep -n "description\|lang=\|<title>" web/index.html
grep -n "start_url\|theme_color\|description" web/manifest.json
```

지금 문제: `<html lang>`이 없고, description이 낡았고(`기록이 남는`), `theme_color`가 Flutter 기본값 `#0175C2`다(앱 실제 색은 `#2E5C8A`).

- [ ] **Step 2: `web/index.html`을 고친다**

`<html>` 태그에 `lang="ko"`를 넣는다:

```html
<html lang="ko">
```

`<meta name="description">`을 앱의 실제 설명으로 바꾸고, 소개 페이지를 정본으로 가리킨다. `<head>` 안에 넣는다:

```html
  <meta name="description" content="시계 읽기, 덧셈과 뺄셈, 기억하기. 50·60대를 위한 인지 활동입니다.">
  <link rel="canonical" href="https://hardy-just-study.web.app/">
```

`canonical`을 소개 페이지로 두는 이유: `/app/`과 `/`는 같은 서비스인데 `/app/`은 본문이 0자다. 둘 중 색인될 쪽을 정해 준다.

- [ ] **Step 3: `web/manifest.json`을 고친다**

```json
  "start_url": "/app/",
  "scope": "/app/",
  "theme_color": "#2E5C8A",
  "background_color": "#FDFCFF",
  "description": "시계 읽기, 덧셈과 뺄셈, 기억하기. 50·60대를 위한 인지 활동입니다."
```

`start_url`과 `scope`가 `/app/`이어야 한다. 홈 화면에 추가한 사람이 앱을 열었을 때 소개 페이지가 아니라 앱으로 가야 한다.

- [ ] **Step 4: `--base-href`로 빌드해 확인한다**

```bash
flutter build web --release --base-href=/app/
grep -n "base href" build/web/index.html
```

기대: `<base href="/app/">`

**`--base-href`를 빠뜨리면** 앱이 `/app/`에서 자기 자산을 `/main.dart.js`로 찾아서 흰 화면이 된다. 이 플래그는 Task 6의 스크립트에 들어간다.

- [ ] **Step 5: 앱 테스트가 멀쩡한지 확인한다**

```bash
flutter test
flutter analyze
```

기대: `186 tests passed`, `No issues found!`. `web/`만 고쳤으니 바뀔 게 없다 — 바뀌었으면 뭔가 잘못됐다.

- [ ] **Step 6: 커밋**

```bash
git add web/
git commit -m "fix: 앱 메타를 고치고 매니페스트를 /app/ 으로 옮긴다"
```

---

## Task 6: 배포 조립

**Files:**
- Create: `tool/build_site.sh`
- Modify: `firebase.json`, `.gitignore`

- [ ] **Step 1: 지금 `firebase.json`의 버그를 확인한다**

```bash
cat firebase.json
```

`"source": "**"` catch-all rewrite가 있다. 이게 있으면 `/sitemap.xml`과 `/robots.txt` 요청까지 `index.html`로 보내진다 — **SEO 작업이 통째로 무효가 된다.** 크롤러가 sitemap을 달라고 했는데 HTML을 받는다.

- [ ] **Step 2: `tool/build_site.sh`를 만든다**

```bash
#!/usr/bin/env bash
# 소개 페이지와 Flutter 앱을 각각 빌드해 public/ 으로 합친다.
#
#   public/           <- jaspr 산출물 (index.html, sitemap.xml, robots.txt, ...)
#   public/app/       <- Flutter 앱 (--base-href=/app/ 로 빌드)
#
# jaspr 산출물의 packages/ 는 버린다. index.html 이 참조하는 <script> 가
# 0개라 전부 도달 불가능한 죽은 코드인데, 283개 파일 중 278개가 그것이다.
# analyzer 소스나 intl 날짜 데이터가 웹에 노출될 이유가 없다.
set -euo pipefail

DOMAIN="https://hardy-just-study.web.app"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

echo "==> Flutter 앱 빌드 (/app/)"
flutter build web --release --base-href=/app/

echo "==> 소개 페이지 빌드"
(cd site && jaspr build --sitemap-domain "$DOMAIN")

echo "==> public/ 조립"
rm -rf public
mkdir -p public
rsync -a \
  --exclude 'packages/' \
  --exclude '.dart_tool/' \
  --exclude '.build.manifest' \
  site/build/jaspr/ public/
cp -R build/web public/app

echo "==> 검증"
fail=0
check() {
  if eval "$2" >/dev/null 2>&1; then
    echo "  ok   $1"
  else
    echo "  FAIL $1"
    fail=1
  fi
}

check "public/index.html 이 있다"            "test -f public/index.html"
check "public/sitemap.xml 이 있다"           "test -f public/sitemap.xml"
check "public/robots.txt 이 있다"            "test -f public/robots.txt"
check "public/app/index.html 이 있다"        "test -f public/app/index.html"
check "앱이 /app/ 을 base 로 쓴다"            "grep -q '<base href=\"/app/\">' public/app/index.html"
check "소개 페이지에 lang 이 있다"            "grep -q 'lang=\"ko\"' public/index.html"
check "소개 페이지에 description 이 있다"     "grep -q 'name=\"description\"' public/index.html"
check "소개 페이지에 og:title 이 있다"        "grep -q 'og:title' public/index.html"
check "sitemap 에 도메인이 붙었다"            "grep -q '$DOMAIN/' public/sitemap.xml"
check "죽은 packages/ 가 없다"               "! test -d public/packages"

# 본문에 글자가 있는가 — 이 작업의 전부다.
chars=$(python3 -c "
import re
h = open('public/index.html').read()
body = re.search(r'<body[^>]*>(.*)</body>', h, re.S).group(1)
print(len(re.sub(r'<[^>]+>', '', body).strip()))
")
echo "  소개 페이지 본문: ${chars}자"
if [ "$chars" -lt 200 ]; then
  echo "  FAIL 본문이 200자 미만이다 — 색인될 글이 없다"
  fail=1
fi

# 중복 id 는 유효하지 않은 HTML 이고 앵커를 깨뜨린다.
dups=$(grep -o 'id="[^"]*"' public/index.html | sort | uniq -d | wc -l | tr -d ' ')
if [ "$dups" != "0" ]; then
  echo "  FAIL 중복 id 가 ${dups}개 있다"
  fail=1
else
  echo "  ok   중복 id 가 없다"
fi

if [ "$fail" != "0" ]; then
  echo "==> 검증 실패"
  exit 1
fi

du -sh public
echo "==> public/ 준비 완료"
```

실행 권한을 준다:

```bash
chmod +x tool/build_site.sh
```

- [ ] **Step 3: `firebase.json`을 고친다**

```json
{
  "hosting": {
    "public": "public",
    "cleanUrls": true,
    "ignore": [
      "firebase.json",
      "**/.*",
      "**/node_modules/**"
    ],
    "rewrites": [
      { "source": "/app", "destination": "/app/index.html" },
      { "source": "/app/**", "destination": "/app/index.html" }
    ],
    "headers": [
      {
        "source": "/app/**/*.@(js|wasm|json|png|jpg|jpeg|svg|ttf|otf|woff|woff2)",
        "headers": [
          { "key": "Cache-Control", "value": "public, max-age=31536000, immutable" }
        ]
      },
      {
        "source": "**/*.@(html|xml|txt)",
        "headers": [
          { "key": "Cache-Control", "value": "no-cache" }
        ]
      }
    ]
  }
}
```

바뀐 점 셋:

1. `public`이 `build/web` → `public`
2. **catch-all rewrite를 없앴다.** `/app` 과 `/app/**` 만 앱의 `index.html`로 보낸다. `/sitemap.xml`과 `/robots.txt`는 이제 진짜 파일이 간다.
3. `cleanUrls: true` — 공식 `sites/www/firebase.json`과 같다. `/index.html` 요청이 `/`로 301된다.

**rewrite가 두 줄인 이유:** `/app/**` 은 `/app`(슬래시 없음)에 **매치되지 않는다**. 사람이 주소를 손으로 칠 때 슬래시를 빼먹는 게 흔하므로 둘 다 받는다.

**공식의 `trailingSlash: false`는 가져오지 않았다.** 그 설정은 `/app/`을 `/app`으로 301하는데, 앱이 하위 경로에 있는 우리 구조에서는 리다이렉트와 rewrite가 서로 엉킬 수 있다. 페이지가 하나뿐이라 얻을 게 없으니 켜지 않는다. Task 7에서 실제 URL로 확인한다.

- [ ] **Step 4: `.gitignore`에 `public/`을 더한다**

```bash
echo "public/" >> .gitignore
```

빌드 산출물이다. `build/`와 같은 취급이다.

- [ ] **Step 5: 돌려서 검증이 전부 통과하는지 본다**

```bash
./tool/build_site.sh
```

기대: 모든 줄이 `ok`, 마지막에 `public/ 준비 완료`.

하나라도 `FAIL`이면 멈추고 보고하라.

- [ ] **Step 6: 검증에 이빨이 있는지 확인한다 (teeth check)**

스크립트의 검증이 진짜로 무언가를 붙들고 있는지 본다. `--base-href=/app/`를 **일부러 뺀다**:

```bash
sed -i '' 's| --base-href=/app/||' tool/build_site.sh
./tool/build_site.sh
```

기대: `FAIL 앱이 /app/ 을 base 로 쓴다` 가 나오고 **종료 코드가 1**이다.

```bash
echo "종료 코드: $?"
```

확인했으면 되돌린다:

```bash
sed -i '' 's|flutter build web --release|flutter build web --release --base-href=/app/|' tool/build_site.sh
./tool/build_site.sh
```

- [ ] **Step 7: 로컬에서 전체를 열어 본다**

```bash
firebase emulators:start --only hosting
```

또는 에뮬레이터가 없으면:

```bash
cd public && python3 -m http.server 8787
```

확인할 것:

- `http://localhost:8787/` → **소개 페이지**가 뜬다
- '바로 시작하기'를 누르면 `/app/`으로 가고 **앱이 뜬다**
- `http://localhost:8787/sitemap.xml` → XML이 뜬다 (HTML이 아니다)
- `http://localhost:8787/robots.txt` → 텍스트가 뜬다
- 앱에서 과제 하나를 풀어 본다 — `--base-href` 때문에 자산 경로가 깨지지 않았는지

`python3 -m http.server`는 rewrite를 못 하므로 앱 안에서 새로고침하면 404가 날 수 있다. 그건 정상이다 — Firebase에서는 rewrite가 처리한다.

- [ ] **Step 8: 커밋**

```bash
git add tool/ firebase.json .gitignore
git commit -m "build: 소개 페이지와 앱을 public/ 으로 합쳐 배포한다"
```

---

## Task 7: 프리뷰 배포와 실측

**Files:** 없음 (배포와 검증만)

- [ ] **Step 1: 프리뷰 채널에 올린다**

프로덕션이 아니다. 루트 URL이 바뀌는 건 되돌리기 어려우니 먼저 프리뷰에서 본다.

```bash
./tool/build_site.sh
firebase hosting:channel:deploy seo-preview --expires 7d
```

출력의 `Channel URL`을 받아 적는다.

- [ ] **Step 2: 크롤러가 보는 것을 실제 URL에서 확인한다**

`<URL>`을 위에서 받은 주소로 바꿔 돌린다:

```bash
URL="<여기에 채널 URL>"
echo "--- 소개 페이지 본문 글자 수 ---"
curl -s "$URL/" | python3 -c "
import re,sys
h=sys.stdin.read()
b=re.search(r'<body[^>]*>(.*)</body>',h,re.S).group(1)
print(len(re.sub(r'<[^>]+>','',b).strip()), '자')
"
echo "--- 메타 ---"
curl -s "$URL/" | grep -E "lang=|<title>|description|og:"
echo "--- sitemap (Content-Type 이 XML 인가) ---"
curl -s -o /dev/null -w "%{http_code} %{content_type}\n" "$URL/sitemap.xml"
echo "--- robots ---"
curl -s "$URL/robots.txt"
echo "--- 앱 ---"
curl -s -o /dev/null -w "/app/ -> %{http_code}\n" "$URL/app/"
curl -s "$URL/app/" | grep -o '<base href="[^"]*"'
```

반드시 확인할 것:

- 본문이 **200자 이상**
- `sitemap.xml`의 Content-Type이 `text/html`이 **아니다** (`application/xml` 또는 `text/xml`)
  - `text/html`이면 catch-all rewrite가 아직 살아 있는 것이다
- `/app/`이 200이고 `<base href="/app/">`

- [ ] **Step 3: 브라우저로 직접 본다**

채널 URL을 열어 소개 페이지 → '바로 시작하기' → 과제 다섯 개를 한 번씩 눌러 본다. 특히:

- 앱에서 **난이도를 바꾸고 뒤로 가기**를 눌러 본다 (go_router + base href)
- **테마를 바꾸고 새로고침**해 본다 (shared_preferences)
- 앱 안에서 **새로고침**해 본다 (rewrite가 먹는지)

- [ ] **Step 4: 여기서 멈추고 보고한다**

프로덕션 배포는 **사람이 확인한 뒤에 한다**. 루트 URL이 바뀌는 건 되돌리기 어렵다.

보고에 담을 것: 채널 URL, 본문 글자 수(전/후), sitemap Content-Type, 눌러 본 결과.

---

## Task 8: README와 마무리

**Files:**
- Modify: `README.md`

- [ ] **Step 1: README에 사이트 빌드를 적는다**

기존 빌드/배포 절을 찾아 아래를 더한다:

````markdown
### 소개 페이지

`site/`는 `jaspr_content`로 만든 정적 소개 페이지다. Flutter 웹은 모든 것을
캔버스에 그려서 크롤러가 읽을 본문이 0자다 — 그래서 색인될 글을 따로 둔다.
Flutter 공식 FAQ가 권하는 방식이고, flutter.dev와 dart.dev도 같은 패키지를
쓴다.

```bash
# 둘 다 빌드해서 public/ 으로 합친다 (검증 포함)
./tool/build_site.sh

# 프리뷰 배포
firebase hosting:channel:deploy seo-preview --expires 7d

# 프로덕션
firebase deploy --only hosting
```

`jaspr` CLI가 필요하다. Dart SDK를 올리면 전역 스냅샷이 깨지니 그때마다 다시:

```bash
dart pub global activate jaspr_cli 0.24.0-beta.2
```

버전은 flutter.dev / dart.dev가 고정한 것과 같다(`jaspr ^0.24.0-beta.2`,
`jaspr_content ^0.6.0-beta.1`). 베타지만 공식 사이트 셋이 모두 이것을 쓴다.

소개 페이지 본문은 `site/content/index.md` 하나다. frontmatter가 곧 SEO
메타다 — `title`, `description`, `keywords`, `image`가 `<head>`가 된다.
````

- [ ] **Step 2: 주소 구조를 적는다**

````markdown
### 주소 구조

| 주소 | 내용 |
|---|---|
| `/` | 소개 페이지 (정적 HTML, 색인 대상) |
| `/app/` | Flutter 앱 |
| `/sitemap.xml` | 빌드 때 자동 생성 |
| `/robots.txt` | `site/web/robots.txt` |
````

- [ ] **Step 3: 커밋**

```bash
git add README.md
git commit -m "docs: 소개 페이지 빌드와 주소 구조를 적는다"
```

---

## 이 계획이 하지 않는 것

- **Search Console 등록** — 사람이 소유권을 확인해야 한다. 배포 뒤에 따로.
- **구조화 데이터(JSON-LD)** — 페이지가 하나뿐이라 효과가 작다. 페이지가 늘면 그때.
- **앱 자체의 SSR** — Flutter 웹을 서버 렌더링하는 길은 없다. 그래서 분리한다.
- **다국어** — `lang: ko` 하나다.
- **블로그/추가 페이지** — `content/`에 `.md`를 더하면 자동으로 라우트가 생긴다. 지금은 안 한다.
- **`dart format` 정렬** — 저장소 전체가 포맷터와 39개 파일 어긋나 있는데, 이 작업과 무관한 기존 드리프트다. 섞지 않는다.
