# 검색에 나오게 하기 — Jaspr 소개 사이트 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 크롤러가 읽을 글이 하나도 없던 사이트에, Jaspr로 미리 렌더링한 소개 페이지를 루트에 두고 Flutter 앱을 `/app/`으로 옮겨 색인될 수 있는 상태를 만든다.

**Architecture:** Flutter 웹은 모든 것을 `<canvas>`에 그려서 본문이 **0자**다(실측). Flutter 공식 FAQ가 권하는 대로 **앱과 콘텐츠를 분리한다** — `site/`에 독립 Jaspr 패키지를 두고 정적 HTML을 미리 생성해 루트에 올리고, 지금의 Flutter 앱은 `/app/`으로 내린다. 두 산출물을 `public/`에 합쳐 한 번에 배포한다.

**Tech Stack:** Jaspr 0.23.5 (static 모드 · multi-page 라우팅) · Flutter 3.41 · Firebase Hosting

---

## 왜 이렇게 하는가 — 근거

Flutter 공식 FAQ의 [Search Engine Optimization (SEO)](https://docs.flutter.dev/platform-integration/web/faq) 섹션:

> *"Flutter web prioritizes performance, fidelity, and consistency. This means application output doesn't align with what search engines need to properly index."*
>
> *"Consider separating your primary application experience (created in Flutter), from your landing page, marketing content, and help content (created using search engine optimized HTML)."*

그리고 같은 섹션이 정적 콘텐츠 선택지로 [Jaspr](https://jaspr.site/)를 제시한다 — **Flutter 팀 공식 제품이 아니라 커뮤니티 패키지**다(*"a community-released Dart package"*). 다만 Dart·Flutter 공식 문서 사이트 자체가 Jaspr로 옮겨갔다.

### 실측한 현재 상태

| 항목 | 상태 |
|---|---|
| 루트 본문 글자 수 | **0자** |
| `robots.txt` · `sitemap.xml` | 없음 — 요청하면 `text/html`로 앱이 온다 |
| `<html lang>` | 없음 |
| `og:` · `twitter:` · `canonical` | 0개 |
| 없는 주소(`/zzz`) | **HTTP 200** — 무한한 중복 페이지 |
| `<meta description>` | 있지만 거짓 — "기록이 남는"이라는데 기록 기능이 없다 |
| `manifest.json` `theme_color` | `#0175C2` — Flutter 기본값, 앱 테마(`#2E5C8A`)와 다름 |
| 검색 노출 | 0건 |

원인은 전부 하나다. `firebase.json`의 `"source": "**"` 리라이트가 모든 주소를 `index.html`로 돌려보내서 정적 파일을 올릴 길이 없고, 앱은 캔버스라 읽을 글이 없다.

---

## 두 가지 결정 — 다르게 하고 싶으면 지금 말할 것

### 1. 주소 구조: `/` 소개, `/app/` 앱

되돌리기 가장 어려운 결정이라 먼저 적는다. 근거는 셋이다.

- **이 앱은 검색해서 찾아오는 앱이 아니라 누가 보낸 링크로 들어오는 앱이다.** 그때 공유되는 주소는 루트다. 처음 연 사람이 설명 없이 시계부터 마주치는 것보다, 무엇을 하는 도구인지 읽고 들어가는 편이 낫다.
- 지금 루트는 본문 0자로 색인된다. 도메인 전체에 좋지 않은 신호다.
- **사용자가 거의 없는 지금이 바꾸기 가장 싸다.** 단점("매일 쓰는 사람이 한 번 더 누름")의 비용이 지금은 거의 0이고 앞으로만 커진다.

매일 쓰는 사람을 위해 `manifest.json`의 `start_url`을 `/app/`으로 둔다 — 홈 화면에 추가한 사람은 소개를 거치지 않는다.

### 2. pub workspace를 쓰지 않는다

`flutter/website`는 pub workspace 모노레포다(`sites/docs`, `sites/www`, 공용 `packages/site_shared`). 흉내 내고 싶지만 **workspace 루트는 코드를 가질 수 없는 컨테이너**(`name: _`)여야 하고, 그러려면 지금 루트에 있는 Flutter 앱을 하위 디렉터리로 옮겨야 한다. 경로·테스트·배포가 전부 움직이는 큰 수술이다.

공식이 workspace를 쓰는 이유는 **패키지 다섯 개가 코드를 공유**하기 때문이다. 우리는 둘이고 공유할 것이 없다. `site/`를 독립 패키지로 두면 루트는 한 글자도 안 바뀐다. 나중에 사이트가 여러 개가 되면 그때 workspace로 올리면 된다.

같은 이유로 `jaspr_content`(마크다운 기반, 공식 사이트가 쓰는 것)도 **쓰지 않는다.** 페이지 한 장에 베타 의존성을 더할 이유가 없다. 글을 여러 장 쓰게 되면 그때 넣는다.

---

## 미리 확인한 함정

계획을 추측으로 쓰지 않으려고 스크래치에 Jaspr 프로젝트를 만들어 빌드까지 돌려 봤다. 두 가지가 나왔다.

**1. 템플릿이 생성하는 `build_web_compilers: ^4.8.5`는 이 기기에서 빌드가 안 된다.**

```
[ERROR] The current Dart SDK version is 3.11.5.
[ERROR] Because probe depends on build_web_compilers >=... 
✗ [BUILDER] [ERROR] Bad state: Unable to start build daemon.
```

`^4.8.0`으로 낮추면 통과한다. Task 2에서 바로 고친다.

**2. 진입점 충돌은 없다.** 검색하면 "Jaspr의 진입점은 `lib/main.dart`"라는 말이 나오는데, 0.23.5 템플릿은 `lib/main.server.dart`와 `lib/main.client.dart`를 만든다. 어차피 `site/`로 분리하므로 무관하지만, 충돌을 걱정해 구조를 비틀 필요가 없다는 뜻이다.

생성되는 구조(확인함):

```
site/
  pubspec.yaml            jaspr: mode: static
  lib/main.server.dart    Document(...)로 <html> 전체를 그린다
  lib/main.client.dart
  lib/app.dart            Router(routes: [...])
  lib/pages/home.dart
  lib/components/
  web/                    favicon 등 정적 자산
```

`jaspr build` → `site/build/jaspr/`에 `index.html`, `about/index.html` … 이 **미리 렌더링된 상태로** 떨어진다. 스크래치 빌드에서 `/about`이 본문 509자였다(우리 앱은 0자).

---

## File Structure

| 파일 | 하는 일 |
|---|---|
| `web/index.html` | 앱 쪽 메타 정리 — `lang`, og, canonical, 설명 수정 |
| `web/manifest.json` | `theme_color` → 앱 테마, 설명 수정 (Task 1) · `start_url` → `/app/` (Task 5) |
| `site/` | **새로** — 독립 Jaspr 패키지 (static 모드) |
| `site/lib/main.server.dart` | `<html>` 전체. 여기에 메타·og·canonical이 들어간다 |
| `site/lib/pages/home.dart` | 소개 페이지 본문 |
| `site/web/robots.txt` · `site/web/sitemap.xml` | **새로** — Jaspr가 그대로 복사해 준다 |
| `firebase.json` | `public` → `public/`, 리라이트를 `/app/**`로만 |
| `tool/build_site.sh` | **새로** — 두 빌드를 `public/`에 합친다 |
| `test/web/seo_test.dart` | **새로** — 위 파일들의 내용을 지키는 테스트 |
| `README.md` | 주소 구조와 빌드 방법 반영 |

**손대지 않는 것:** `lib/` 전체(앱 코드 한 줄도 안 바뀐다), `pubspec.yaml`, 기존 테스트 186개.

---

## 테스트를 어디에 두는가

`site/`는 독립 패키지지만, **검사는 루트 패키지에 둔다.** `flutter test` 한 번으로 전부 돌아야 하고, 이 저장소에는 이미 `test/architecture/layer_rule_test.dart`가 `dart:io`로 파일을 읽어 규칙을 강제하는 선례가 있다. 같은 방식으로 `site/`와 `web/`의 **내용**을 검사한다.

가장 중요한 검사 하나: **소개 페이지에 `QuizType.values`의 다섯 이름이 모두 나오는지.** 여섯 번째 과제를 추가하는 날 테스트가 먼저 빨개져서 소개 페이지를 고치게 만든다. 정적 HTML이 앱과 어긋나는 것을 막는 유일한 장치다.

**누적 테스트 개수는 적지 않는다.** 지난 두 계획에서 그 숫자가 여러 번 틀렸다. 각 태스크는 자기 파일 개수만 적고, 전체는 Task 6에서 한 번 센다.

---

## Task 1: 앱 쪽 메타와 매니페스트

주소 구조와 무관하게 필요한 것들이다. Jaspr을 아직 건드리지 않는다.

**Files:**
- Modify: `web/index.html`
- Modify: `web/manifest.json`
- Test: `test/web/seo_test.dart` (새로)

- [ ] **Step 1: Write the failing test**

`test/web/seo_test.dart`를 새로 만든다.

```dart
@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// 배포되는 정적 파일의 내용을 지킨다.
///
/// `layer_rule_test.dart`와 같은 방식이다 — `dart:io`로 파일을 읽어 규칙을
/// 강제한다. 이 파일들은 Dart 코드가 아니라서 컴파일러가 봐주지 않고,
/// 틀려도 앱은 멀쩡히 돌아간다. 크롤러만 조용히 못 읽는다.
void main() {
  final indexHtml = File('web/index.html').readAsStringSync();
  final manifest =
      jsonDecode(File('web/manifest.json').readAsStringSync()) as Map;

  test('파일이 비어 있지 않다 (비공허성 가드)', () {
    expect(indexHtml.length, greaterThan(500));
    expect(manifest.keys, isNotEmpty);
  });

  test('문서 언어가 한국어로 적혀 있다', () {
    // 없으면 크롤러도 스크린리더도 언어를 추측해야 한다.
    expect(indexHtml, contains('<html lang="ko">'));
  });

  test('설명이 없는 기능을 말하지 않는다', () {
    // 원래 "기록이 남는"이라고 적혀 있었다. 기록 기능은 없다.
    expect(indexHtml, isNot(contains('기록이 남는')));
    expect(manifest['description'], isNot(contains('기록이 남는')));
  });

  test('index.html과 manifest의 설명이 같다', () {
    // 두 곳에 같은 문장을 적어 두면 한쪽만 고치는 날이 온다.
    final match =
        RegExp(r'<meta name="description" content="([^"]+)"').firstMatch(indexHtml);

    expect(match, isNotNull, reason: 'description 메타가 없다');
    expect(manifest['description'], match!.group(1));
  });

  test('링크를 공유하면 미리보기가 뜬다', () {
    // og 태그가 없으면 카톡·슬랙에 주소만 덩그러니 붙는다.
    for (final property in [
      'og:title',
      'og:description',
      'og:url',
      'og:image',
      'og:type',
    ]) {
      expect(indexHtml, contains('property="$property"'), reason: property);
    }

    expect(indexHtml, contains('name="twitter:card"'));
  });

  test('정규 주소가 적혀 있다', () {
    expect(indexHtml, contains('rel="canonical"'));
  });

  test('매니페스트가 앱 테마 색을 쓴다', () {
    // Flutter 기본값 #0175C2가 그대로 남아 있었다. 설치했을 때 보이는
    // 색이라 앱과 다르면 다른 앱처럼 보인다.
    expect(manifest['theme_color'], '#2E5C8A');
  });
}
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/web/seo_test.dart`
Expected: FAIL — `<html lang="ko">`를 못 찾고, og 태그도 없고, `theme_color`가 `#0175C2`다.

- [ ] **Step 3: Fix `web/index.html`**

바꾸기 전:
```html
<html>
```

바꾼 뒤:
```html
<html lang="ko">
```

바꾸기 전:
```html
  <meta name="description" content="매일 하던 것을 그대로 하되, 기록이 남는 인지 활동 도구">
```

바꾼 뒤:
```html
  <meta name="description" content="50·60대가 매일 혼자 열어서 풀 수 있는 인지 활동 도구. 시계 읽기, 덧셈과 뺄셈, 단어 기억하기, 색깔 고르기를 난이도 세 단계로.">

  <link rel="canonical" href="https://hardy-just-study.web.app/app/">

  <!-- 링크를 공유했을 때 보이는 것. 없으면 주소만 덩그러니 붙는다. -->
  <meta property="og:type" content="website">
  <meta property="og:site_name" content="바로 공부">
  <meta property="og:title" content="바로 공부 — 50·60대 인지 활동 도구">
  <meta property="og:description" content="시계 읽기, 덧셈과 뺄셈, 단어 기억하기, 색깔 고르기. 설치도 가입도 없이 주소만 열면 됩니다.">
  <meta property="og:url" content="https://hardy-just-study.web.app/app/">
  <meta property="og:image" content="https://hardy-just-study.web.app/app/icons/Icon-512.png">
  <meta name="twitter:card" content="summary">
```

`canonical`과 `og:url`이 벌써 `/app/`을 가리키는 것은 의도한 것이다. 앱은 Task 5에서 거기로 옮겨가고, Task 6 전까지는 아무것도 배포하지 않는다. `start_url`은 **지금 바꾸지 않는다** — 그건 실제로 동작이 달라지는 값이라 앱이 옮겨가는 Task 5에서 함께 바꾼다.

- [ ] **Step 4: Fix `web/manifest.json`**

`start_url`은 건드리지 않는다(Task 5 몫).

바꾸기 전:
```json
    "display": "standalone",
    "background_color": "#0175C2",
    "theme_color": "#0175C2",
    "description": "매일 하던 것을 그대로 하되, 기록이 남는 인지 활동 도구",
```

바꾼 뒤:
```json
    "display": "standalone",
    "background_color": "#F8F9FF",
    "theme_color": "#2E5C8A",
    "description": "50·60대가 매일 혼자 열어서 풀 수 있는 인지 활동 도구. 시계 읽기, 덧셈과 뺄셈, 단어 기억하기, 색깔 고르기를 난이도 세 단계로.",
```

`#2E5C8A`는 `AppTheme._seed`와 같은 값이고, `#F8F9FF`는 라이트 테마의 실제 `surface`다.

- [ ] **Step 5: Run test to verify it passes**

Run: `flutter test test/web/seo_test.dart`
Expected: PASS — 7개

Run: `flutter test`
Expected: `All tests passed!`

Run: `flutter analyze`
Expected: `No issues found!`

- [ ] **Step 6: Teeth check**

`web/index.html`에서 `<html lang="ko">`를 `<html>`로 **잠깐** 되돌린다.
Expected: FAIL — `'문서 언어가 한국어로 적혀 있다'`

되돌리고 `git diff`를 확인한다.

- [ ] **Step 7: Commit**

```bash
git add web/index.html web/manifest.json test/web/seo_test.dart
git commit -m "fix: 앱의 메타 태그와 매니페스트를 사실에 맞춘다"
```

---

## Task 2: Jaspr 패키지 뼈대

**Files:**
- Create: `site/` (CLI가 생성)
- Modify: `site/pubspec.yaml` (SDK 핀)
- Modify: `.gitignore`

- [ ] **Step 1: Install the CLI and create the package**

```bash
dart pub global activate jaspr_cli
jaspr create -m static -r multi-page site
```

`-m static`은 미리 렌더링된 정적 사이트, `-r multi-page`는 서버 측 라우팅이다. 둘 다 CLI의 권장값이고, 정적 호스팅에 올리려면 이 조합이어야 한다.

- [ ] **Step 2: Pin the compiler and verify the build**

템플릿이 `build_web_compilers: ^4.8.5`를 넣는데 이 기기의 Dart 3.11.5에서는 빌드 데몬이 안 뜬다(`Bad state: Unable to start build daemon`).

`site/pubspec.yaml`에서 바꾼다.

바꾸기 전:
```yaml
  build_web_compilers: ^4.8.5
```

바꾼 뒤:
```yaml
  # 4.8.5는 Dart 3.11.5보다 높은 SDK를 요구해 빌드 데몬이 뜨지 않는다.
  build_web_compilers: ^4.8.0
```

```bash
cd site && dart pub get && jaspr build && cd ..
```

Expected: `Completed building project to /build/jaspr.`

Run: `ls site/build/jaspr/*.html site/build/jaspr/about/*.html`
Expected: `site/build/jaspr/index.html`과 `site/build/jaspr/about/index.html`이 있다.

- [ ] **Step 3: Confirm the output is actually indexable**

이 태스크 전체의 목적이 이 한 줄이다.

```bash
python3 -c "
import re
h = open('site/build/jaspr/index.html', encoding='utf-8').read()
b = re.search(r'<body[^>]*>(.*?)</body>', h, re.S).group(1)
t = re.sub(r'<script.*?</script>', '', b, flags=re.S)
t = ' '.join(re.sub(r'<[^>]+>', ' ', t).split())
print(f'본문 {len(t)}자: {t[:80]!r}')
"
```

Expected: 0이 아닌 글자 수. 앱의 루트는 0자였다.

- [ ] **Step 4: Ignore the build output**

`.gitignore` 끝에 붙인다.

```gitignore

# Jaspr 소개 사이트 빌드 산출물
/site/build/
/site/.dart_tool/
# 두 빌드를 합치는 자리. tool/build_site.sh가 만든다.
/public/
```

- [ ] **Step 5: Commit**

```bash
git add site .gitignore
git commit -m "feat: 소개 사이트용 Jaspr 패키지를 만든다"
```

---

## Task 3: 소개 페이지

템플릿이 만든 예제(카운터, About)를 지우고 실제 내용으로 바꾼다.

**Files:**
- Modify: `site/lib/main.server.dart`
- Modify: `site/lib/app.dart`
- Modify: `site/lib/pages/home.dart`
- Delete: `site/lib/pages/about.dart`, `site/lib/components/counter.dart`
- Test: `test/web/seo_test.dart`

- [ ] **Step 1: Write the failing test**

`test/web/seo_test.dart`의 `main`을 닫는 `}` 앞에 넣는다. 맨 위에 `import 'package:just_study/domain/models/quiz_type.dart';`를 더한다.

```dart
  group('소개 페이지', () {
    final home = File('site/lib/pages/home.dart').readAsStringSync();
    final server = File('site/lib/main.server.dart').readAsStringSync();

    test('파일이 비어 있지 않다 (비공허성 가드)', () {
      expect(home.length, greaterThan(500));
      expect(server.length, greaterThan(300));
    });

    test('다섯 과제를 모두 적는다', () {
      // 이 검사가 정적 HTML과 앱이 어긋나는 것을 막는 유일한 장치다.
      // 여섯 번째 과제를 추가하면 여기서 먼저 빨개진다.
      for (final type in QuizType.values) {
        expect(home, contains(type.label), reason: type.label);
      }
    });

    test('앱으로 들어가는 링크가 있다', () {
      // 소개만 있고 들어갈 길이 없으면 아무 소용이 없다.
      expect(home, contains("'/app/'"));
    });

    test('문서 언어와 메타가 들어 있다', () {
      expect(server, contains("lang: 'ko'"));
      expect(server, contains('og:title'));
      expect(server, contains('canonical'));
    });

    test('예제 코드가 남아 있지 않다', () {
      // 템플릿의 카운터와 About을 지웠는지 본다.
      expect(File('site/lib/components/counter.dart').existsSync(), isFalse);
      expect(File('site/lib/pages/about.dart').existsSync(), isFalse);
      expect(home, isNot(contains('You successfully create')));
    });
  });
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/web/seo_test.dart`
Expected: FAIL — 과제 이름이 없고, 카운터 파일이 아직 있다.

- [ ] **Step 3: Delete the template examples**

```bash
rm site/lib/pages/about.dart site/lib/components/counter.dart
```

- [ ] **Step 4: Write the page**

`site/lib/pages/home.dart` 전체를 아래로 바꾼다. `@client`를 쓰지 않는다 — 이 페이지에는 상태가 없고, 붙이면 쓸데없이 JS를 내려받게 된다.

```dart
import 'package:jaspr/dom.dart';
import 'package:jaspr/jaspr.dart';

/// 소개 페이지.
///
/// 앱은 캔버스에 그려져 크롤러에게 본문이 0자다. 이 페이지가 그 자리를
/// 대신한다 — 검색으로 들어온 사람과 링크를 받은 사람이 읽을 글이다.
///
/// 과제 이름을 손으로 적는다. `QuizType`을 import하면 이 패키지가 Flutter에
/// 의존하게 되고, 그러면 서버 사전 렌더링이 깨진다. 대신 루트 패키지의
/// `seo_test.dart`가 다섯 이름이 모두 여기 있는지 검사한다.
class Home extends StatelessComponent {
  const Home({super.key});

  @override
  Component build(BuildContext context) {
    return section([
      h1([.text('바로 공부')]),
      p(classes: 'lead', [
        .text('50·60대가 매일 혼자 열어서 풀 수 있는 인지 활동 도구입니다. '
            '설치도 가입도 없이 주소만 열면 됩니다.'),
      ]),
      a(href: '/app/', classes: 'start', [.text('바로 시작하기')]),

      h2([.text('과제 다섯 종류')]),
      ul([
        li([.text('시계 읽기 — 아날로그 시계를 보고 시와 분을 입력합니다')]),
        li([.text('덧셈과 뺄셈 — 5지선다. 보기는 오름차순입니다')]),
        li([.text('순서 기억하기 — 단어를 10초 보여준 뒤 본 순서대로 고릅니다')]),
        li([.text('단어 기억하기 — 같은 노출 뒤 본 단어를 모두 고릅니다. 순서는 보지 않습니다')]),
        li([.text('색깔 고르기 — 보라색으로 쓴 「초록」을 보고 초록 동그라미를 고릅니다')]),
      ]),

      h2([.text('난이도 세 단계')]),
      p([
        .text('과제 자체는 바꾸지 않고 조건만 올립니다. 과제를 바꾸면 '
            '어제와 오늘을 견줄 수 없기 때문입니다. 시계는 12시간제에서 '
            '24시간제로, 기억하기는 단어 3개에서 7개로, 색깔은 글자 색이 '
            '낱말과 같은 상태에서 헷갈리는 이웃 색까지 섞이는 데까지 갑니다.'),
      ]),

      h2([.text('틀리면 넘어가지 않습니다')]),
      p([
        .text('맞혀야 다음 문제가 나옵니다. 그래서 "몇 개 맞혔나"는 늘 '
            '전체와 같고, 대신 다시 푼 횟수와 걸린 시간이 그날의 난이도를 '
            '말합니다.'),
      ]),

      h2([.text('힌트는 틀린 자리를 따라갑니다')]),
      p([
        .text('고정된 문구가 아닙니다. 시계에서 시를 잘못 읽은 사람과 분을 '
            '잘못 읽은 사람에게 할 말이 다르고, 색깔에서 글자 색에 끌린 '
            '사람에게는 그것부터 짚어 줍니다. 답을 알려주지 않고 푸는 '
            '방법만 말합니다.'),
      ]),

      h2([.text('읽기 편하게 만들었습니다')]),
      ul([
        li([.text('버튼 최소 높이 64px — 손가락이 정확하지 않아도 눌립니다')]),
        li([.text('본문 20~22px, 외울 단어는 40px')]),
        li([.text('모든 색의 명도 대비가 WCAG 기준을 넘습니다. 테스트가 그것을 지킵니다')]),
        li([.text('어둡게 보기는 기기 설정을 따르고, 한 번 고르면 저장됩니다')]),
      ]),

      p(classes: 'closing', [
        .text('매일 같은 자리를 누르는 사람에게 누를 것을 하나 더 만들지 '
            '않으려고 했습니다. 난이도를 고르고 과제를 누르면 바로 시작합니다.'),
      ]),
      a(href: '/app/', classes: 'start', [.text('바로 시작하기')]),
    ]);
  }

  @css
  static List<StyleRule> get styles => [
        css('section', [
          css('&').styles(
            maxWidth: 40.rem,
            padding: Padding.symmetric(horizontal: 1.5.rem, vertical: 3.rem),
            margin: Margin.symmetric(horizontal: .auto),
            lineHeight: 1.7.em,
          ),
          css('h1').styles(fontSize: 2.5.rem, margin: Margin.only(bottom: .5.rem)),
          css('h2').styles(fontSize: 1.5.rem, margin: Margin.only(top: 2.5.rem)),
          css('p, li').styles(fontSize: 1.125.rem),
          css('.lead').styles(fontSize: 1.25.rem),
          css('.start', [
            css('&').styles(
              display: .inlineBlock,
              padding: Padding.symmetric(horizontal: 2.rem, vertical: 1.rem),
              margin: Margin.symmetric(vertical: 1.5.rem),
              backgroundColor: const Color('#2E5C8A'),
              color: const Color('#FFFFFF'),
              fontSize: 1.25.rem,
              fontWeight: .bold,
              radius: BorderRadius.circular(2.rem),
              textDecoration: const TextDecoration(line: .none),
            ),
          ]),
          css('.closing').styles(
            margin: Margin.only(top: 2.5.rem),
            color: const Color('#44474E'),
          ),
        ]),
      ];
}
```

- [ ] **Step 5: Trim the router**

`site/lib/app.dart`의 `build`를 바꾼다. About 라우트와 Header를 없앤다 — 페이지가 하나뿐이라 머리말 내비게이션이 할 일이 없다.

바꾸기 전:
```dart
    return div(classes: 'main', [
      const Header(),
      Router(routes: [
        Route(path: '/', title: 'Home', builder: (context, state) => const Home()),
        Route(path: '/about', title: 'About', builder: (context, state) => const About()),
      ]),
    ]);
```

바꾼 뒤:
```dart
    return div(classes: 'main', [
      Router(routes: [
        Route(
          path: '/',
          title: '바로 공부 — 50·60대 인지 활동 도구',
          builder: (context, state) => const Home(),
        ),
      ]),
    ]);
```

같은 파일에서 `import 'components/header.dart';`와 `import 'pages/about.dart';`를 지운다. `components/header.dart`는 남겨 두지 말고 함께 지운다.

```bash
rm site/lib/components/header.dart
```

- [ ] **Step 6: Put the metadata in the document**

`site/lib/main.server.dart`의 `runApp(Document(...))`를 바꾼다.

바꾸기 전:
```dart
  runApp(Document(
    title: 'p',
```

바꾼 뒤:
```dart
  const description = '50·60대가 매일 혼자 열어서 풀 수 있는 인지 활동 도구. '
      '시계 읽기, 덧셈과 뺄셈, 단어 기억하기, 색깔 고르기를 난이도 세 단계로.';
  const url = 'https://hardy-just-study.web.app/';

  runApp(Document(
    title: '바로 공부 — 50·60대 인지 활동 도구',
    lang: 'ko',
    meta: const {'description': description},
    head: [
      link(rel: 'canonical', href: url),
      // 링크를 공유했을 때 보이는 것.
      meta(attributes: const {'property': 'og:type', 'content': 'website'}),
      meta(attributes: const {'property': 'og:site_name', 'content': '바로 공부'}),
      meta(attributes: const {
        'property': 'og:title',
        'content': '바로 공부 — 50·60대 인지 활동 도구',
      }),
      meta(attributes: const {'property': 'og:description', 'content': description}),
      meta(attributes: const {'property': 'og:url', 'content': url}),
      meta(attributes: const {
        'property': 'og:image',
        'content': 'https://hardy-just-study.web.app/app/icons/Icon-512.png',
      }),
      meta(name: 'twitter:card', content: 'summary'),
    ],
```

`styles:`와 `body: App()`은 그대로 둔다.

- [ ] **Step 7: Build and check the output**

```bash
cd site && jaspr build && cd ..
python3 -c "
import re
h = open('site/build/jaspr/index.html', encoding='utf-8').read()
b = re.search(r'<body[^>]*>(.*?)</body>', h, re.S).group(1)
t = re.sub(r'<script.*?</script>', '', b, flags=re.S)
t = ' '.join(re.sub(r'<[^>]+>', ' ', t).split())
print(f'본문 {len(t)}자')
print('lang=ko:', 'lang=\"ko\"' in h)
print('og:title:', 'og:title' in h)
for label in ['시계 읽기', '덧셈과 뺄셈', '순서 기억하기', '단어 기억하기', '색깔 고르기']:
    print(f'  {label}:', label in t)
"
```

Expected: 본문 1000자 이상, `lang=ko` True, `og:title` True, 다섯 과제 모두 True.

- [ ] **Step 8: Run the tests**

Run: `flutter test test/web/seo_test.dart`
Expected: PASS — 13개

Run: `flutter test`
Expected: `All tests passed!`

- [ ] **Step 9: Teeth check**

`site/lib/pages/home.dart`에서 `색깔 고르기`가 들어간 `li`를 **잠깐** 지운다.
Expected: FAIL — `'다섯 과제를 모두 적는다'`가 `색깔 고르기`에서 실패한다.

되돌리고 `git diff`를 확인한다.

- [ ] **Step 10: Commit**

```bash
git add site test/web/seo_test.dart
git commit -m "feat: 소개 페이지를 쓴다"
```

---

## Task 4: robots.txt와 sitemap.xml

Jaspr은 `site/web/` 아래 파일을 빌드 산출물로 그대로 복사한다.

**Files:**
- Create: `site/web/robots.txt`
- Create: `site/web/sitemap.xml`
- Test: `test/web/seo_test.dart`

- [ ] **Step 1: Write the failing test**

`test/web/seo_test.dart`의 `main`을 닫는 `}` 앞에 넣는다.

```dart
  group('크롤러 안내', () {
    test('robots.txt가 sitemap을 가리킨다', () {
      final robots = File('site/web/robots.txt').readAsStringSync();

      expect(robots, contains('User-agent: *'));
      expect(robots,
          contains('Sitemap: https://hardy-just-study.web.app/sitemap.xml'));
      // 앱은 캔버스라 색인할 것이 없다. 막지는 않되 권하지도 않는다.
      expect(robots, contains('/app/'));
    });

    test('sitemap이 실제로 있는 주소만 적는다', () {
      final sitemap = File('site/web/sitemap.xml').readAsStringSync();
      final urls = RegExp(r'<loc>([^<]+)</loc>')
          .allMatches(sitemap)
          .map((m) => m.group(1)!)
          .toList();

      expect(urls, isNotEmpty, reason: '비공허성 가드');
      expect(urls, contains('https://hardy-just-study.web.app/'));

      // 소개 페이지 하나뿐이다. 없는 주소를 적으면 크롤러가 404를 먹는다.
      expect(urls, hasLength(1),
          reason: '페이지를 늘렸으면 sitemap도 같이 늘려야 한다');
    });
  });
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/web/seo_test.dart`
Expected: FAIL — `PathNotFoundException: site/web/robots.txt`

- [ ] **Step 3: Write the files**

`site/web/robots.txt`:

```
User-agent: *
Allow: /

# 앱은 캔버스에 그려져 색인할 글이 없다. 막지는 않는다 — 막으면 공유된
# 링크의 미리보기까지 안 나온다.
Disallow: /app/

Sitemap: https://hardy-just-study.web.app/sitemap.xml
```

`site/web/sitemap.xml`:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
  <url>
    <loc>https://hardy-just-study.web.app/</loc>
    <changefreq>monthly</changefreq>
    <priority>1.0</priority>
  </url>
</urlset>
```

- [ ] **Step 4: Verify they survive the build**

```bash
cd site && jaspr build && cd ..
head -2 site/build/jaspr/robots.txt
head -2 site/build/jaspr/sitemap.xml
```

Expected: 두 파일이 산출물에 그대로 있다. HTML이 아니라 원래 내용이어야 한다.

Run: `flutter test test/web/seo_test.dart`
Expected: PASS — 15개

- [ ] **Step 5: Commit**

```bash
git add site/web/robots.txt site/web/sitemap.xml test/web/seo_test.dart
git commit -m "feat: robots.txt와 sitemap.xml"
```

---

## Task 5: 배포 조립

두 빌드를 `public/`에 합치고, 리라이트를 고친다. **지금까지 중 유일하게 배포 동작이 바뀌는 태스크다.**

**Files:**
- Create: `tool/build_site.sh`
- Modify: `firebase.json`
- Test: `test/web/seo_test.dart`

- [ ] **Step 1: Write the failing test**

`test/web/seo_test.dart`의 `main`을 닫는 `}` 앞에 넣는다.

```dart
  group('호스팅 설정', () {
    final config =
        jsonDecode(File('firebase.json').readAsStringSync()) as Map;
    final hosting = config['hosting'] as Map;

    test('합친 디렉터리를 올린다', () {
      // build/web을 바로 올리면 소개 페이지가 들어갈 자리가 없다.
      expect(hosting['public'], 'public');
    });

    test('모든 주소를 index.html로 보내지 않는다', () {
      // 이 한 줄이 robots.txt도 sitemap.xml도 삼키고 있었다. 없는 주소에
      // 200을 주는 것도 같은 이유였다.
      final rewrites = (hosting['rewrites'] as List).cast<Map>();

      expect(rewrites.any((r) => r['source'] == '**'), isFalse,
          reason: 'catch-all 리라이트가 남아 있다');
    });

    test('앱 주소만 앱으로 보낸다', () {
      // Flutter는 usePathUrlStrategy를 쓰므로 /app/quiz/clock 같은 주소도
      // 앱의 index.html이 받아야 한다.
      final rewrites = (hosting['rewrites'] as List).cast<Map>();

      expect(rewrites, isNotEmpty, reason: '비공허성 가드');
      expect(
        rewrites.any((r) =>
            r['source'] == '/app/**' && r['destination'] == '/app/index.html'),
        isTrue,
      );
    });

    test('빌드 스크립트가 실행 가능하다', () {
      final script = File('tool/build_site.sh');

      expect(script.existsSync(), isTrue);
      expect(script.readAsStringSync(), contains('--base-href=/app/'),
          reason: '앱을 /app/에 올리려면 base-href가 맞아야 한다');
    });

    test('홈 화면에 추가하면 앱으로 바로 들어간다', () {
      // 소개 페이지가 루트에 서므로, 설치한 사람은 그것을 건너뛰어야 한다.
      // Task 1이 아니라 여기서 바꾼다 — 앱이 /app/으로 실제로 옮겨가는
      // 커밋과 같이 가야 중간 상태에서 깨진 주소를 가리키지 않는다.
      final manifest =
          jsonDecode(File('web/manifest.json').readAsStringSync()) as Map;

      expect(manifest['start_url'], '/app/');
    });
  });
```

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test/web/seo_test.dart`
Expected: FAIL — `public`이 `build/web`이고 catch-all 리라이트가 있다.

- [ ] **Step 3: Write the build script**

`tool/build_site.sh`를 새로 만든다.

```bash
#!/usr/bin/env bash
# 소개 사이트와 앱을 하나의 배포 디렉터리로 합친다.
#
# 앱은 /app/ 아래로 들어가므로 --base-href가 맞아야 한다. 틀리면 앱이
# main.dart.js를 루트에서 찾다가 빈 화면이 된다.
set -euo pipefail
cd "$(dirname "$0")/.."

echo "==> 소개 사이트"
(cd site && jaspr build)

echo "==> 앱"
flutter build web --release --base-href=/app/

echo "==> public/ 으로 합치기"
rm -rf public
mkdir -p public
# 소개 사이트가 루트. build_runner가 남긴 개발용 찌꺼기는 빼고 복사한다.
rsync -a --exclude='.dart_tool' --exclude='packages' --exclude='.build.manifest' \
  site/build/jaspr/ public/
# 앱은 /app/ 아래.
mkdir -p public/app
rsync -a build/web/ public/app/

echo "==> 완료"
echo "    소개: public/index.html"
echo "    앱  : public/app/index.html"
```

```bash
chmod +x tool/build_site.sh
```

- [ ] **Step 3b: Point the installed app at its new home**

`web/manifest.json`에서 바꾼다. 앱이 `/app/`으로 옮겨가는 지금이 이 값을 바꿀 자리다.

바꾸기 전:
```json
    "start_url": ".",
```

바꾼 뒤:
```json
    "start_url": "/app/",
```

- [ ] **Step 4: Fix the hosting config**

`firebase.json`에서 두 군데를 바꾼다.

바꾸기 전:
```json
    "public": "build/web",
```

바꾼 뒤:
```json
    "public": "public",
```

바꾸기 전:
```json
    "rewrites": [
      {
        "source": "**",
        "destination": "/index.html"
      }
    ],
```

바꾼 뒤:
```json
    "rewrites": [
      {
        "//": "앱만 SPA다. usePathUrlStrategy 때문에 /app/quiz/clock 같은 주소도 앱의 index.html이 받아야 한다. 여기에 '**'를 두면 robots.txt·sitemap.xml까지 삼키고, 없는 주소에도 200을 주게 된다 — 전에 그랬다.",
        "source": "/app/**",
        "destination": "/app/index.html"
      }
    ],
```

- [ ] **Step 5: Build and verify locally**

```bash
./tool/build_site.sh
```

Expected: `public/index.html`과 `public/app/index.html`이 생긴다.

```bash
python3 - <<'PY'
import re, os
for path, name in [('public/index.html', '소개'), ('public/app/index.html', '앱')]:
    h = open(path, encoding='utf-8').read()
    b = re.search(r'<body[^>]*>(.*?)</body>', h, re.S).group(1)
    t = ' '.join(re.sub(r'<[^>]+>', ' ', re.sub(r'<script.*?</script>', '', b, flags=re.S)).split())
    print(f'{name}: 본문 {len(t)}자')
print('robots.txt:', os.path.exists('public/robots.txt'))
print('sitemap.xml:', os.path.exists('public/sitemap.xml'))
print('앱 base href:', re.search(r'<base href="([^"]*)"', open('public/app/index.html', encoding='utf-8').read()).group(1))
PY
```

Expected: 소개가 1000자 이상, 앱이 0자(정상 — 캔버스다), robots/sitemap 둘 다 True, base href가 `/app/`.

- [ ] **Step 6: Serve it locally and check the routes**

```bash
firebase emulators:start --only hosting --project hardy-just-study &
EMU=$!
sleep 10
for u in / /app/ "/app/quiz/color?level=hard" /robots.txt /sitemap.xml /zzz; do
  printf '%-28s ' "$u"
  curl -s -o /dev/null -w "HTTP %{http_code}  %{content_type}\n" "http://127.0.0.1:5000$u"
done
kill $EMU 2>/dev/null || true
```

에뮬레이터 포트가 5000이 아니면 뜰 때 찍히는 주소를 쓴다.

Expected:
- `/` → 200 `text/html`
- `/app/` → 200 `text/html`
- `/app/quiz/color?level=hard` → 200 (리라이트)
- `/robots.txt` → 200 **`text/plain`** (전에는 `text/html`이었다)
- `/sitemap.xml` → 200 `application/xml` 또는 `text/xml`
- `/zzz` → **404** (전에는 200이었다)

`/zzz`가 200이면 catch-all 리라이트가 남아 있는 것이다. 멈추고 보고한다.

- [ ] **Step 7: Run the tests**

Run: `flutter test test/web/seo_test.dart`
Expected: PASS — 19개 (호스팅 설정 5개 포함)

Run: `flutter test`
Expected: `All tests passed!`

- [ ] **Step 8: Commit**

```bash
git add tool/build_site.sh firebase.json test/web/seo_test.dart
git commit -m "build: 소개 사이트와 앱을 합쳐 배포한다"
```

---

## Task 6: README와 전체 검증

**Files:**
- Modify: `README.md`
- 확인만: 전체 테스트, 빌드

- [ ] **Step 1: Update the README**

바꾸기 전:
```markdown
> 50·60대가 매일 혼자 열어서 풀 수 있는 인지 활동 도구.
> **https://hardy-just-study.web.app** — 설치도 가입도 없이 주소만 열면 됩니다.
```

바꾼 뒤:
```markdown
> 50·60대가 매일 혼자 열어서 풀 수 있는 인지 활동 도구.
> **https://hardy-just-study.web.app** — 설치도 가입도 없이 주소만 열면 됩니다.
> 앱은 **https://hardy-just-study.web.app/app/** 입니다.
```

- [ ] **Step 2: Add a section on the split**

`### 그 밖에` 섹션 **바로 앞**에 넣는다.

```markdown
### 검색에 나오게 하려고 사이트를 둘로 나눴습니다

Flutter 웹은 모든 것을 `<canvas>`에 그립니다. 그래서 크롤러가 읽는 본문이 **0자**였습니다 — 캔버스 안의 「초록」은 구글에게 글자가 아니라 그림입니다. 메타 태그를 아무리 달아도 바뀌지 않는 문제입니다.

[Flutter 공식 FAQ](https://docs.flutter.dev/platform-integration/web/faq)가 같은 말을 하고, 해법도 제시합니다 — *"Consider separating your primary application experience (created in Flutter), from your landing page, marketing content, and help content (created using search engine optimized HTML)."*

그대로 따랐습니다.

| 주소 | 무엇 | 만든 것 |
|---|---|---|
| `/` | 소개 페이지 | `site/` — [Jaspr](https://jaspr.site/) 정적 생성 |
| `/app/` | 앱 | 지금까지의 Flutter 앱 그대로 |

Jaspr은 Dart로 짜지만 캔버스가 아니라 **HTML을 뱉습니다.** 같은 언어, 반대 모델입니다. Flutter·Dart 공식 문서 사이트도 이것으로 옮겨갔습니다(다만 Flutter 팀 제품이 아니라 커뮤니티 패키지입니다).

`site/`를 pub workspace 멤버가 아니라 **독립 패키지**로 둔 이유는, workspace 루트가 코드를 가질 수 없어서입니다. 그러려면 앱을 하위 디렉터리로 옮겨야 하는데 패키지 둘이 공유할 코드도 없습니다. 공식 사이트가 workspace를 쓰는 건 패키지 다섯 개가 코드를 나눠 쓰기 때문입니다.

소개 페이지는 과제 이름을 손으로 적습니다. `QuizType`을 import하면 이 패키지가 Flutter에 의존하게 되어 서버 사전 렌더링이 깨집니다. 대신 **`test/web/seo_test.dart`가 다섯 이름이 모두 거기 있는지 검사합니다** — 여섯 번째 과제를 만드는 날 테스트가 먼저 빨개집니다.

덤으로 고친 것들: `<html lang="ko">`가 없었고, og 태그가 하나도 없어 링크를 공유해도 미리보기가 안 떴고, `manifest.json`의 `theme_color`가 Flutter 기본 파란색이었고, 설명이 **없는 기능**("기록이 남는")을 말하고 있었습니다. 그리고 `firebase.json`의 `"source": "**"` 리라이트가 `robots.txt`까지 삼켜서 없는 주소에도 200을 주고 있었습니다.
```

- [ ] **Step 3: Update the build instructions**

바꾸기 전:
```markdown
flutter pub get
flutter run -d chrome     # 실행
```

바꾼 뒤:
```markdown
flutter pub get
flutter run -d chrome     # 앱만 실행

# 소개 사이트까지 포함해 배포용으로 빌드
dart pub global activate jaspr_cli
./tool/build_site.sh      # public/ 에 둘을 합친다
```

- [ ] **Step 4: Run everything**

Run: `flutter test`
Expected: `All tests passed!` — **실제로 나온 숫자를 적어 두라.** Step 5에서 README에 넣는다.

Run: `flutter analyze`
Expected: `No issues found!`

Run: `cd site && dart analyze && cd ..`
Expected: `No issues found!`

Run: `./tool/build_site.sh`
Expected: 완료 메시지와 두 경로.

- [ ] **Step 5: Update the test count**

`README.md`의 두 군데를 Step 4에서 **실제로 본 숫자**로 바꾼다.

바꾸기 전:
```markdown
`lib` 36파일, 테스트 **186개**.
```

바꾼 뒤 (숫자는 실제 값으로):
```markdown
`lib` 36파일, 테스트 **<실제 개수>개**.
```

바꾸기 전:
```markdown
flutter test              # 186개
```

바꾼 뒤 (숫자는 실제 값으로):
```markdown
flutter test              # <실제 개수>개
```

- [ ] **Step 6: Commit**

```bash
git add README.md
git commit -m "docs: 사이트를 둘로 나눈 이유를 적는다"
```

- [ ] **Step 7: Check it by hand before deploying**

```bash
firebase emulators:start --only hosting --project hardy-just-study
```

손으로 볼 것:

1. `http://127.0.0.1:5000/` — 소개 페이지가 **글자로** 보인다. 브라우저에서 **페이지 소스 보기**(⌥⌘U)를 눌러 본문이 HTML에 들어 있는지 확인한다. 이게 이 작업 전체의 요점이다
2. "바로 시작하기"를 눌러 `/app/`으로 가고, 앱이 **빈 화면이 아니라** 제대로 뜬다 — base-href가 틀리면 여기서 하얗게 뜬다
3. 앱에서 과제 하나를 끝까지 풀어 본다. `/app/quiz/color?level=hard`를 주소창에 직접 치고 **새로고침**해도 동작한다
4. `/zzz`가 404를 준다
5. 좁은 창(≈360px)에서 소개 페이지가 읽히는지 — 읽는 사람이 50·60대다

- [ ] **Step 8: Deploy**

손으로 본 것이 전부 괜찮으면 배포한다.

```bash
firebase deploy --only hosting
```

배포 뒤 확인:

```bash
for u in / /app/ /robots.txt /sitemap.xml /zzz; do
  printf '%-16s ' "$u"
  curl -s -o /dev/null -w "HTTP %{http_code}  %{content_type}\n" "https://hardy-just-study.web.app$u"
done
curl -s https://hardy-just-study.web.app/ | python3 -c "
import sys, re
h = sys.stdin.read()
b = re.search(r'<body[^>]*>(.*?)</body>', h, re.S).group(1)
t = ' '.join(re.sub(r'<[^>]+>', ' ', re.sub(r'<script.*?</script>', '', b, flags=re.S)).split())
print(f'배포된 루트 본문: {len(t)}자')
"
```

Expected: `/zzz`가 404, `robots.txt`가 `text/plain`, 루트 본문이 0자가 아니다.

- [ ] **Step 9: Ask Google to look**

배포만으로는 색인되지 않는다. [Google Search Console](https://search.google.com/search-console)에서:

1. 속성 추가 → URL 접두어 → `https://hardy-just-study.web.app/`
2. 소유권 확인 — HTML 파일 방식을 고르면 `site/web/`에 그 파일을 넣고 다시 배포하면 된다(`site/web/` 아래 파일은 루트로 복사된다)
3. Sitemaps → `sitemap.xml` 제출
4. URL 검사 → `https://hardy-just-study.web.app/` → 색인 요청

이건 사람이 로그인해서 해야 한다. 색인까지 보통 며칠 걸린다.

---

## 이 계획이 하지 않는 것

- **검색 순위를 올리지 않는다.** 하는 일은 **색인될 수 있는 상태를 만드는 것**이다. 지금은 읽을 글이 0자라 구글이 색인할 것 자체가 없다. 순위는 그다음 문제이고, 내용을 계속 쌓아야 움직인다.
- **글을 여러 장 쓰지 않는다.** 소개 한 장이다. AdSense를 노린다면 15~30장이 필요하다고 확인했는데, 그건 별개의 긴 작업이고 그때는 `jaspr_content`(마크다운 기반, 공식 사이트가 쓰는 것)를 넣는 편이 낫다.
- **이름을 바꾸지 않는다.** `바로 공부`는 검색어로 불리하다 — 공부 앱·공부법 콘텐츠에 묻힌다. 소개 페이지 본문에 "50·60대 인지 활동" 같은 표현을 넣어 두긴 했지만, 서비스 이름 자체를 바꾸는 건 따로 결정할 일이다.
- **앱 코드를 건드리지 않는다.** `lib/` 아래는 한 줄도 안 바뀐다. 기존 테스트 186개가 그대로 통과해야 한다.
