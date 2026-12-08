"""Generate design-html/31-search.html — Search: orange header with back + live search field (clear ✕).
Frame 01 before typing: RECENT SEARCHES rows (clock, Clear all), POPULAR rows (search icon), BROWSE CATEGORIES device rows.
Frame 02 results: 'N results for "dell"' + Sort link, ShopTile 2-col grid (same as Refurbished / Product list).
Same layout as lib/features/shop/search_screen.dart.

Run: python3 -I gen_search.py <generators dir> <out>
Figma-safe: inlined images, flexbox only, no pseudo elements / sticky / line-clamp.
"""
import base64
import html
import json
import re
import sys
from urllib.parse import quote

sys.path.insert(0, sys.argv[1])
from figma_safe import img  # noqa: E402

SP, OUT = sys.argv[1], sys.argv[2]
APP = "/home/sharasti/theme/customer-app/"
CDN = "https://cdn.fixpapa.com/"
e = html.escape

INK, INK2, INK3, MUTED = "#0B1220", "#1E293B", "#475569", "#94A3B8"
OR, OR_SOFT, LINE, BG2 = "#FF6A00", "#FFF4EC", "#EEF0F4", "#F6F7F9"
LINE2 = "#D5DBE5"
GREEN = "#16A34A"

# icons straight from the app (lib/shared/widgets/app_icons_data.dart)
P = dict(re.findall(r"^  '(\w+)': '(.*)',$", open(APP + "lib/shared/widgets/app_icons_data.dart").read(), re.M))


def ic(name, size=20, color=INK2, sw=1.8, fill="none"):
    return (f'<svg width="{size}" height="{size}" viewBox="0 0 24 24" fill="{fill}" stroke="{color}" '
            f'stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round">{P[name]}</svg>')


def svg(kind, w, h):
    b = base64.b64encode(open(f"{APP}assets/images/devices/{kind}.svg", "rb").read()).decode()
    return f'<img src="data:image/svg+xml;base64,{b}" width="{w}" height="{h}" alt="">'


def inr(v):
    s = str(int(round(v)))
    if len(s) > 3:
        head, tail, parts = s[:-3], s[-3:], []
        while len(head) > 2:
            parts.insert(0, head[-2:])
            head = head[:-2]
        if head:
            parts.insert(0, head)
        s = ",".join(parts) + "," + tail
    return "₹" + s


data = json.load(open(f"{SP}/refurb_list.json"))["data"]
items, total = data["items"][:6], data["paginator"]["totalItems"]


def pimg(p):
    g = [x for x in p.get("product_gallery") or [] if not x.lower().endswith(".avif")]
    return img(CDN + "product_gallery/" + quote(g[0] if g else "default_image.png"), 240)


# same list as _refurbCats in refurbished_screen.dart: (label, API category name, device art)
CATS = [("All", "", None), ("Laptop", "Laptop", "laptop"), ("Desktop", "Desktop", "desktop"),
        ("Printer", "Printer", "printer"), ("Projector", "Projector", "projector")]


def card(p, i):  # same as _RefurbCard in refurbished_screen.dart
    sp, mrp = p["selling_price"], p["cost_price"]
    off = round((1 - sp / mrp) * 100) if mrp and mrp > sp else 0
    name = re.sub(r"\(\s*Refurbished\s*\)", "", p["product_name"], flags=re.I).strip().strip('"')
    name = name if len(name) < 44 else name[:42].rstrip() + "…"
    rating = float(p.get("average_rating") or 0)
    in_cart, wish = i == 1, i == 2  # show the states in the mock
    act = ('<div class="pc__act pc__act--in">In cart ✓</div>' if in_cart else '<div class="pc__act">Add to cart</div>')
    return (f'<div class="pc"><div class="pc__ph"><img src="{pimg(p)}" alt="">'
            f'<div class="pc__wish">{ic("heart", 18, OR if wish else MUTED, 1.8, OR if wish else "none")}</div></div>'
            f'<div class="pc__meta"><span>{e(p.get("brand_name") or "")}</span>' + (f'<span>★ {rating:.1f}</span>' if rating else "") + '</div>'
            f'<div class="pc__name">{e(name)}</div>'
            f'<div class="pc__price"><span class="pc__sp">{inr(sp)}</span>' + (f'<span class="pc__mrp">{inr(mrp)}</span><span class="pc__off">{off}% off</span>' if off else "") + '</div>'
            f'{act}</div>')


cards = "".join(card(p, i) for i, p in enumerate(items))
cards2 = "".join(card(p, i + 3) for i, p in enumerate(items[2:6]))


def hdr(q):
    val = f'<span class="q">{q}</span>{ic("x", 16, MUTED, 2.4)}' if q else '<span class="q hint">Search laptops, printers, brands…</span>'
    return (f'<div class="hdr"><div class="status"><span>9:41</span><span style="font-size:12px">●●● ▮</span></div>'
            f'<div class="top"><div class="circ">{ic("back", 20, INK, 2)}</div><div class="sbox">{ic("search", 18, MUTED if not q else INK3, 2)}{val}</div></div></div>')


def rows(items_, icon):
    return '<div class="blk">' + "".join(f'<div class="r">{icon(x)}<div class="r__in"><span class="r__t">{t}</span>{ic("right", 16, LINE2, 2.2)}</div></div>' for x, t in items_) + '</div>'


def lab(t, action=""):
    return f'<div class="lb"><span>{t}</span>' + (f'<span class="lb__a">{action}</span>' if action else "") + '</div>'


RECENT = [(None, "dell latitude 5420"), (None, "hp laserjet"), (None, "thinkstation")]
POPULAR = [(None, "Refurbished laptop"), (None, "Dell Latitude"), (None, "Lenovo ThinkPad"), (None, "HP printer")]
BROWSE = [("laptop", "Laptops"), ("desktop", "Desktops"), ("printer", "Printers"), ("projector", "Projectors")]
s1 = ('<div class="screen fold">' + hdr("")
      + lab("RECENT SEARCHES", "Clear all") + rows(RECENT, lambda _: ic("clock", 18, MUTED, 1.8))
      + lab("POPULAR") + rows(POPULAR, lambda _: ic("search", 18, MUTED, 1.8))
      + lab("BROWSE CATEGORIES") + rows(BROWSE, lambda k: f'<span class="art">{svg(k, 30, 22)}</span>') + '</div>')
s2 = ('<div class="screen fold">' + hdr("dell")
      + f'<div class="bar"><span class="bar__n">42 results for “dell”</span><span class="lnk">{ic("sort", 14, INK2, 2)}Newest</span></div>'
      + f'<div class="grid">{cards2}</div></div>')

page = f"""<!doctype html><html><head><meta charset="utf-8">
<meta name="viewport" content="width=390">
<title>FixPapa App — Search</title>
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&family=Manrope:wght@600;700;800&display=swap" rel="stylesheet">
<style>
* {{ margin:0; padding:0; box-sizing:border-box; }}
body {{ background:#E5E7EB; font-family:'Inter',sans-serif; color:{INK2}; -webkit-font-smoothing:antialiased; display:flex; justify-content:center; align-items:flex-start; gap:40px; padding:24px 0; }}
.col {{ display:flex; flex-direction:column; gap:10px; }}
.frame-title {{ font-size:13px; font-weight:700; letter-spacing:.6px; color:{INK3}; }}
.screen {{ width:390px; background:#FFFFFF; display:flex; flex-direction:column; overflow:hidden; }}
.h {{ font-family:'Manrope',sans-serif; font-weight:800; color:{INK}; }}
.hdr {{ padding-bottom:16px !important; background:linear-gradient(135deg,{OR} 0%,#FF8A1F 100%); display:flex; flex-direction:column; padding-bottom:16px; }}
.status {{ height:44px; padding:0 24px; display:flex; align-items:center; justify-content:space-between; font-weight:600; font-size:15px; color:#FFFFFF; }}
.top {{ padding:6px 16px 0; display:flex; align-items:center; gap:12px; }}
.circ {{ width:40px; height:40px; border-radius:20px; background:#FFFFFF; display:flex; align-items:center; justify-content:center; position:relative; flex-shrink:0; }}
.circ__n {{ position:absolute; right:-2px; top:-2px; min-width:18px; height:18px; padding:0 4px; border-radius:9px; background:{INK}; border:1.5px solid #FFFFFF; color:#FFFFFF; font-size:10px; font-weight:700; display:flex; align-items:center; justify-content:center; }}
.ttl {{ flex:1; min-width:0; display:flex; flex-direction:column; }}
.ttl__h {{ font-size:22px; line-height:27px; color:#FFFFFF; }}
.ttl__s {{ font-size:12.5px; font-weight:500; color:rgba(255,255,255,.88); }}
.search {{ margin:14px 16px 0; height:44px; border-radius:22px; background:#FFFFFF; display:flex; align-items:center; gap:10px; padding:0 16px; }}
.search span {{ flex:1; font-size:14px; color:{MUTED}; }}
.screen.fold {{ height:844px; }}
.screen > div {{ flex-shrink:0; }}
.sbox {{ flex:1; height:44px; border-radius:22px; background:#FFFFFF; display:flex; align-items:center; gap:10px; padding:0 14px 0 16px; }}
.q {{ flex:1; font-size:15px; color:{INK}; }}
.q.hint {{ font-size:14px; color:{MUTED}; }}
.lb {{ padding:20px 16px 8px; display:flex; justify-content:space-between; font-size:11.5px; font-weight:700; letter-spacing:.6px; color:{MUTED}; }}
.lb__a {{ letter-spacing:0; font-size:12.5px; color:{OR}; }}
.blk {{ border-top:1px solid {LINE}; border-bottom:1px solid {LINE}; display:flex; flex-direction:column; }}
.r {{ height:48px; padding-left:16px; display:flex; align-items:center; gap:14px; }}
.r__in {{ flex:1; height:100%; padding-right:16px; display:flex; align-items:center; }}
.r + .r .r__in {{ border-top:1px solid {LINE}; }}
.r__t {{ flex:1; font-size:14px; color:{INK}; }}
.art {{ width:30px; display:flex; justify-content:center; }}
.tabs {{ background:#FFFFFF; border-bottom:1px solid {LINE}; padding:0 8px; display:flex; }}
.tab {{ height:46px; padding:0 10px; border-bottom:2.5px solid transparent; color:{INK3}; font-size:13px; font-weight:600; display:flex; align-items:center; }}
.tab--on {{ color:{OR}; font-weight:700; border-bottom-color:{OR}; }}
.bar {{ padding:14px 16px 0; display:flex; align-items:center; gap:18px; font-size:12.5px; }}
.bar__n {{ flex:1; color:{MUTED}; }}
.lnk {{ display:flex; align-items:center; gap:5px; font-weight:600; color:{INK2}; }}
.lnk.on {{ color:{OR}; }}
.af {{ padding:8px 16px 0; display:flex; gap:10px; font-size:12px; color:{INK3}; }}
.af__x {{ font-weight:700; color:{OR}; }}
.grid {{ padding:14px 16px 24px; display:flex; flex-wrap:wrap; gap:22px 14px; }}
.pc {{ width:172px; display:flex; flex-direction:column; }}
.pc__ph {{ height:150px; border-radius:14px; background:{BG2}; position:relative; display:flex; align-items:center; justify-content:center; }}
.pc__ph img {{ width:112px; height:112px; object-fit:contain; mix-blend-mode:multiply; }}
.pc__wish {{ position:absolute; right:10px; top:10px; display:flex; }}
.pc__meta {{ margin-top:10px; display:flex; justify-content:space-between; font-size:11.5px; color:{MUTED}; }}
.pc__name {{ margin-top:2px; font-size:13px; line-height:17px; font-weight:500; color:{INK}; height:34px; overflow:hidden; }}
.pc__price {{ margin-top:6px; display:flex; align-items:baseline; gap:6px; }}
.pc__sp {{ font-family:'Manrope',sans-serif; font-weight:800; font-size:15.5px; color:{INK}; }}
.pc__mrp {{ font-size:11.5px; color:{MUTED}; text-decoration:line-through; }}
.pc__off {{ font-size:11.5px; font-weight:600; color:{GREEN}; }}
.pc__act {{ margin-top:8px; font-size:13px; font-weight:700; color:{OR}; }}
.pc__act--in {{ color:{INK3}; font-weight:600; }}
</style></head><body>
<div class="col"><div class="frame-title">01 · BEFORE TYPING</div>{s1}</div>
<div class="col"><div class="frame-title">02 · RESULTS</div>{s2}</div>
</body></html>"""

open(OUT, "w").write(page)
print("wrote", OUT, len(page) // 1024, "KB")
