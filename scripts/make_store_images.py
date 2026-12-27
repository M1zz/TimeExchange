#!/usr/bin/env python3
"""스토어 그림을 만든다: docs/screenshots/raw 의 원본 → 헤드라인을 얹은 제출본, 헤더, 검색 결과.

사용법: python3 scripts/make_store_images.py
글은 언어마다 따로 쓴다. 글이 상자를 넘으면 그림을 만들지 않고 멈춘다.
"""
import pathlib, subprocess, sys, tempfile
from concurrent.futures import ThreadPoolExecutor

ROOT = pathlib.Path(__file__).resolve().parent.parent
SHOTS = ROOT / "docs/screenshots"
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
STORE = {"ko": "ko", "en": "en-US"}

SCREENS = {
    "ko": [("result", "이번 주, 나를 위한<br>시간은 몇 시간?", "질문 네 개면 알 수 있어요"),
           ("ask", "기억나는 것만<br>칠하면 끝", "매일 기록하지 않아도 됩니다"),
           ("trend", "첫 주와 요즘을<br>나란히", "주마다 어떻게 달라졌는지 보여요"),
           ("week", "한 주가<br>다섯 가지 색으로", "팔고, 심고, 누리고, 돌본 시간")],
    "en": [("result", "How much of this<br>week was yours?", "Four questions, one honest number"),
           ("ask", "Paint only what<br>you remember", "No daily tracking needed"),
           ("trend", "Your first week,<br>next to your latest", "See how each week compares"),
           ("week", "Your week<br>in five colors", "Sold, planted, enjoyed, tended, and fog")],
}
SEARCH = {"ko": ("주간 회고", "이번 주,<br>내 시간은<br>몇 시간?", "질문 네 개로 돌아보는 한 주"),
          "en": ("Weekly review", "How much<br>of this week<br>was yours?", "Four questions, one honest number")}
HEADER = {"ko": ("올해는 나를 위해", "한 주에 한 번,<br>내 시간을 찾는 질문"),
          "en": ("This year, for me", "Once a week,<br>find the time that’s yours")}

# 헤더와 검색 결과의 글이 들어갈 안전 영역 (Apple 템플릿에서 잰 값: 왼쪽, 위, 오른쪽, 아래)
SAFE = {"header": (1097, 493, 2743, 1154), "search": (836, 765, 3004, 1795)}
COLORS = ["#DD5349", "#4A7CE0", "#D8932A", "#41A876", "#C7CEDA"]

CSS = """*{margin:0;box-sizing:border-box}body{background:#F2F4F7;overflow:hidden;position:relative;
font-family:-apple-system,"SF Pro Display","Apple SD Gothic Neo",sans-serif;word-break:keep-all}
.t{position:absolute;display:flex;flex-direction:column;justify-content:center}
h1{font-weight:800;letter-spacing:-.03em;line-height:1.15;color:#121820;white-space:nowrap}
.e{font-weight:700;color:#C9443A}.s{font-weight:500;color:#5C6873;line-height:1.35}
.d{position:absolute;background:#121820;box-shadow:0 .5em 2em rgba(18,24,32,.18)}.d img{display:block;width:100%}
.c{position:absolute}"""
FIT = """<script>document.fonts.ready.then(()=>{const b=document.querySelector('.t'),h=document.querySelector('h1');
let z=+h.dataset.max;const over=()=>b.scrollWidth>b.clientWidth+1||b.scrollHeight>b.clientHeight+1;
h.style.fontSize=z+'px';while(over()&&z>+h.dataset.min){z-=2;h.style.fontSize=z+'px'}
document.body.dataset.done=over()?'overflow':'ok'})</script>"""


def device(img, x, y, w, ipad=False, turn=0):
    pad = w * (.022 if ipad else .026)
    r = w * (.05 if ipad else .155)
    return (f'<div class="d" style="left:{x}px;top:{y}px;width:{w}px;padding:{pad}px;border-radius:{r}px;font-size:{w/20}px;'
            f'transform:rotate({turn}deg)"><img style="border-radius:{r-pad}px" src="{img.as_uri()}"></div>')


def text(box, eyebrow, head, sub, size, align="center"):
    x, y, w, h = box
    top = f'<div class="e" style="font-size:{size*.42}px;margin-bottom:{size*.2}px">{eyebrow}</div>' if eyebrow else ""
    low = f'<div class="s" style="font-size:{size*.38}px;margin-top:{size*.25}px">{sub}</div>' if sub else ""
    return (f'<div class="t" style="left:{x}px;top:{y}px;width:{w}px;height:{h}px;text-align:{align}">{top}'
            f'<h1 data-max="{size}" data-min="{size*.6}">{head}</h1>{low}</div>')


def render(job):
    out, W, H, body, lang = job
    page = (f'<!doctype html><html lang="{lang}"><meta charset="utf-8"><style>{CSS}html,body{{width:{W}px;height:{H}px}}'
            f'</style><body>{body}{FIT}</body></html>')
    with tempfile.TemporaryDirectory() as tmp:
        html = pathlib.Path(tmp) / "page.html"
        html.write_text(page, encoding="utf-8")
        base = [CHROME, "--headless=new", f"--user-data-dir={tmp}/chrome", "--disable-gpu", "--hide-scrollbars",
                "--allow-file-access-from-files", "--force-device-scale-factor=1", "--virtual-time-budget=3000",
                f"--window-size={W},{H}"]
        dom = subprocess.run(base + ["--dump-dom", html.as_uri()], capture_output=True, text=True, timeout=60).stdout
        if 'data-done="ok"' not in dom:
            return f"❌ 글이 넘친다: {out.relative_to(ROOT)}"
        out.parent.mkdir(parents=True, exist_ok=True)
        out.unlink(missing_ok=True)
        subprocess.run(base + [f"--screenshot={out}", html.as_uri()], capture_output=True, timeout=60)
    return f"{'✅' if out.exists() else '❌ 못 그렸다:'} {out.relative_to(ROOT)}"


def jobs():
    for lang, store in STORE.items():
        for kind, W, H in [("iphone", 1242, 2688), ("ipad", 2064, 2752)]:
            for n, (scene, head, sub) in enumerate(SCREENS[lang], 1):
                ipad = kind == "ipad"
                w = int(W * (.74 if ipad else .84))
                body = text((W*.06, H*.04, W*.88, H*.2), "", head, sub, W * (.085 if ipad else .108))
                body += device(SHOTS / "raw" / kind / lang / f"{scene}.png", (W - w) // 2, int(H * .265), w, ipad)
                yield SHOTS / "marketing" / store / f"{n:02}-{scene}{'-ipad' if ipad else ''}.png", W, H, body, lang
        raw = SHOTS / "raw/iphone" / lang
        l, t, r, b = SAFE["search"]
        e, h, s = SEARCH[lang]
        body = device(raw / "result.png", 2080, 420, 960) + text((l, t, 1180, b - t), e, h, s, 230, "left")
        yield SHOTS / "creative" / store / "search.png", 3840, 2560, body, lang
        l, t, r, b = SAFE["header"]
        e, h = HEADER[lang]
        squares = "".join(f'<div class="c" style="left:{x}px;top:{y}px;width:150px;height:150px;border-radius:30px;'
                          f'background:{COLORS[i % 5]}"></div>'
                          for i, (x, y) in enumerate((x, y) for x in (60, 240, 3450, 3630) for y in range(20, 1646, 180)))
        body = squares + device(raw / "ask.png", 440, 300, 600) + device(raw / "result.png", 2800, 300, 600)
        yield SHOTS / "creative" / store / "header.png", 3840, 1646, body + text((l, t, r - l, b - t), e, h, "", 180), lang


if __name__ == "__main__":
    with ThreadPoolExecutor(3) as pool:
        results = list(pool.map(render, jobs()))
    print("\n".join(results))
    sys.exit(any("❌" in r for r in results))
