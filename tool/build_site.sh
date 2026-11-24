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

# 소개 페이지의 비컨은 SiteLayout 이 넣는다. Flutter 앱의 index.html 은
# 정적 파일이라 여기서 같은 토큰을 읽어 넣는다 — 토큰이 한 곳에만 있어야
# 둘이 어긋나지 않는다.
TOKEN="$(sed -n 's/^analyticsToken:[[:space:]]*"\{0,1\}\([A-Za-z0-9]*\)"\{0,1\}[[:space:]]*$/\1/p' site/content/site.yaml)"

echo "==> public/ 조립"
rm -rf public
mkdir -p public
rsync -a \
  --exclude 'packages/' \
  --exclude '.dart_tool/' \
  --exclude '.build.manifest' \
  site/build/jaspr/ public/
cp -R build/web public/app

if [ -n "$TOKEN" ]; then
  echo "==> 앱에 분석 비컨 주입 (토큰 ${TOKEN:0:6}...)"
  TOKEN="$TOKEN" python3 tool/inject_beacon.py
else
  echo "==> 분석 비컨 꺼짐 (site.yaml 의 analyticsToken 이 비어 있다)"
fi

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

check "public/index.html 이 있다"        "test -f public/index.html"
check "public/sitemap.xml 이 있다"       "test -f public/sitemap.xml"
check "public/robots.txt 이 있다"        "test -f public/robots.txt"
check "public/styles.css 이 있다"        "test -f public/styles.css"
check "public/app/index.html 이 있다"    "test -f public/app/index.html"
check "앱이 /app/ 을 base 로 쓴다"        "grep -q '<base href=\"/app/\">' public/app/index.html"
check "앱 매니페스트가 /app/ 범위다"      "grep -q '\"scope\": \"/app/\"' public/app/manifest.json"
check "소개 페이지에 lang 이 있다"        "grep -q 'lang=\"ko\"' public/index.html"
check "소개 페이지에 description 이 있다" "grep -q 'name=\"description\"' public/index.html"
check "og 태그가 property= 로 나간다"     "grep -q 'property=\"og:title\"' public/index.html"
check "og 태그가 name= 로 새지 않는다"    "! grep -q 'name=\"og:' public/index.html"
check "스타일시트가 연결돼 있다"          "grep -q 'rel=\"stylesheet\"' public/index.html"
check "sitemap 에 도메인이 붙었다"        "grep -q '$DOMAIN/' public/sitemap.xml"
check "robots 가 sitemap 을 가리킨다"     "grep -q 'Sitemap: $DOMAIN/sitemap.xml' public/robots.txt"
check "죽은 packages/ 가 없다"           "! test -d public/packages"

# 이름에 해시가 없는 파일에 immutable 을 걸면 영원히 안 바뀐다. 한 번
# 겪었다 — main.dart.js 와 flutter_bootstrap.js 에 1년 immutable 이 걸려서
# 새로 배포해도 방문한 적 있는 브라우저는 옛 번들을 계속 썼다. Flutter 가
# 파일 이름에 해시를 넣기 전까지는 immutable 을 쓰지 않는다.
check "캐시에 immutable 이 없다"   "! grep -q immutable firebase.json"

# 비컨은 양쪽에 있거나 양쪽에 없어야 한다. 한쪽만 켜지면 앱 사용량이
# 통째로 안 잡히는데, 대시보드에 숫자가 보이기 때문에 알아채기 어렵다.
if [ -n "$TOKEN" ]; then
  check "소개 페이지에 비컨이 있다" "grep -q cloudflareinsights public/index.html"
  check "앱에 비컨이 있다"          "grep -q cloudflareinsights public/app/index.html"
  check "소개 비컨의 토큰이 맞다"   "grep -q '$TOKEN' public/index.html"
  check "앱 비컨의 토큰이 맞다"     "grep -q '$TOKEN' public/app/index.html"
  # 분석을 켜면서 '기록을 남기지 않습니다' 를 그대로 두면 거짓말이 된다.
  # 읽는 사람이 50~60대라 더더욱 그렇다. 빌드가 막는다.
  check "개인정보 문구를 고쳤다"    "! grep -q '기록을 남기지 않습니다' public/index.html"
else
  check "비컨이 꺼져 있다 (소개)"   "! grep -q cloudflareinsights public/index.html"
  check "비컨이 꺼져 있다 (앱)"     "! grep -q cloudflareinsights public/app/index.html"
fi

# 본문에 글자가 있는가 — 이 작업의 전부다.
chars=$(python3 -c "
import re
h = open('public/index.html').read()
body = re.search(r'<body[^>]*>(.*)</body>', h, re.S).group(1)
print(len(re.sub(r'<[^>]+>', '', body).strip()))
")
if [ "$chars" -lt 200 ]; then
  echo "  FAIL 소개 페이지 본문이 ${chars}자다 — 200자 미만이면 색인될 글이 없다"
  fail=1
else
  echo "  ok   소개 페이지 본문 ${chars}자"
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

echo "==> public/ 준비 완료 ($(du -sh public | cut -f1))"
