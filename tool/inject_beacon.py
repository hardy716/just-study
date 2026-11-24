"""Flutter 앱의 index.html 에 Cloudflare 비컨을 넣는다.

소개 페이지는 Jaspr 의 SiteLayout 이 넣지만, 앱의 index.html 은 Flutter 가
만드는 정적 파일이라 손댈 자리가 없다. 토큰은 site.yaml 한 곳에만 두고
여기서 읽어 쓴다 — 두 군데 적으면 반드시 어긋난다.
"""

import os
import re
import sys

token = os.environ['TOKEN']
if not re.fullmatch(r'[A-Za-z0-9]+', token):
    sys.exit('비컨 토큰은 영숫자여야 한다: %r' % token)

path = 'public/app/index.html'
html = open(path, encoding='utf-8').read()

if 'cloudflareinsights' in html:
    sys.exit('비컨이 이미 들어 있다 — 두 번 넣으면 페이지뷰가 두 배가 된다')
if '</head>' not in html:
    sys.exit('</head> 를 못 찾았다')

beacon = (
    '  <script type="module" defer\n'
    '    src="https://static.cloudflareinsights.com/beacon.min.js"\n'
    '    data-cf-beacon=\'{"token": "%s"}\'></script>\n' % token
)
open(path, 'w', encoding='utf-8').write(html.replace('</head>', beacon + '</head>', 1))
print('  앱 index.html 에 비컨을 넣었다')
