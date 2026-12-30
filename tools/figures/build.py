"""OpenReps 운동 그림을 앱에 넣을 크기로 줄인다.

쓰는 법: python3 -I tools/figures/build.py <원본 webp 폴더> [운동 id ...]
그다음 Chrome에서 http://127.0.0.1:8765/ 을 열면 app/assets/figures/<운동 id>.webp 가 만들어진다.
짝은 map.txt (운동 id|이름|OpenReps 파일 이름). 원본은 https://github.com/murillowelsi/openreps 의
gh-pages 브랜치 media/male/small, 라이선스 CC BY 4.0.
"""
import base64, json, struct, sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

HERE = Path(__file__).resolve().parent
OUT = HERE.parent.parent / 'app' / 'assets' / 'figures'
SRC = Path(sys.argv[1])
ONLY = set(sys.argv[2:])
ROWS = [(a, c + '.webp') for a, _, c in (l.split('|') for l in (HERE / 'map.txt').read_text().split('\n') if l)]
ROWS = [r for r in ROWS if not ONLY or r[0] in ONLY]


def chunk(tag, body):
    return tag + struct.pack('<I', len(body)) + body + b'\0' * (len(body) & 1)


def picture(webp):
    """한 장짜리 webp에서 그림 조각(ALPH, VP8)만 꺼낸다."""
    i, out = 12, b''
    while i < len(webp):
        n = struct.unpack('<I', webp[i + 4:i + 8])[0]
        if webp[i:i + 4] in (b'ALPH', b'VP8 ', b'VP8L'):
            out += chunk(webp[i:i + 4], webp[i + 8:i + 8 + n])
        i += 8 + n + (n & 1)
    return out


def animated(size, frames):
    u24 = lambda v: v.to_bytes(3, 'little')
    wh = u24(size - 1) * 2
    body = chunk(b'VP8X', bytes([0x12, 0, 0, 0]) + wh) + chunk(b'ANIM', bytes(4) + struct.pack('<H', 0))
    for f in frames:  # 0x03: 겹쳐 그리지 않고, 다음 장 전에 지운다
        body += chunk(b'ANMF', u24(0) * 2 + wh + u24(f['ms']) + b'\x03' + picture(base64.b64decode(f['webp'])))
    return b'RIFF' + struct.pack('<I', len(body) + 4) + b'WEBP' + body


class Handler(BaseHTTPRequestHandler):
    def reply(self, body, kind='application/json', code=200):
        self.send_response(code)
        self.send_header('Content-Type', kind)
        self.send_header('Cache-Control', 'no-store')
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        src = SRC / self.path.removeprefix('/src/')  # 한 운동에 원본을 여러 장 쓰기도 한다
        if self.path.split('?')[0] == '/':
            self.reply((HERE / 'build.html').read_bytes(), 'text/html')
        elif self.path in ('/pose.js', '/scenes.js'):
            self.reply((HERE / self.path[1:]).read_bytes(), 'text/javascript; charset=utf-8')
        elif self.path == '/list':
            self.reply(json.dumps(ROWS).encode())
        elif self.path.startswith('/src/') and src.parent == SRC and src.suffix == '.webp' and src.exists():
            self.reply(src.read_bytes(), 'image/webp')
        else:
            self.reply(b'', code=404)

    def do_POST(self):
        name = self.path.removeprefix('/save/')
        if name not in {r[0] for r in ROWS}:
            return self.reply(b'unknown', code=400)
        d = json.loads(self.rfile.read(int(self.headers['Content-Length'])))
        (OUT / f'{name}.webp').write_bytes(animated(d['size'], d['frames']))
        self.reply(b'ok')

    def log_message(self, *a):
        pass


OUT.mkdir(parents=True, exist_ok=True)
ThreadingHTTPServer(('127.0.0.1', 8765), Handler).serve_forever()
