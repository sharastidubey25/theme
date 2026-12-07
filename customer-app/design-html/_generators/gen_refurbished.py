"""Generate design-html/10-refurbished.html — Refurbished listing: orange header + trust chips,
"Shop by category" tiles (All / Laptop / Desktop / Printer / Projector), count + Filter/Sort, 2-col card grid.
Same layout as lib/features/shop/refurbished_screen.dart.

Run: python3 -I gen_refurbished.py <generators dir> <out>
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
    return img(CDN + "product_gallery/" + quote(g[0] if g else "default_image.png"), 300)


# same list as _refurbCats in refurbished_screen.dart: (label, API category name, device art)
CATS = [("All", "", None), ("Laptop", "Laptop", "laptop"), ("Desktop", "Desktop", "desktop"),
        ("Printer", "Printer", "printer"), ("Projector", "Projector", "projector")]


def cat_tile(i, label, art):
    on = i == 0
    if art:
        pic = svg(art, 58, 44)
    else:  # "All": 2x2 of the four devices
        pic = '<div class="all">' + "".join(f'<div class="all__c">{svg(k, 26, 20)}</div>' for k in ("laptop", "desktop", "printer", "projector")) + "</div>"
    chk = f'<div class="ct__chk">{ic("check", 11, "#FFFFFF", 3)}</div>' if on else ""
    return f'<div class="ct{" on" if on else ""}"><div class="ct__ph">{pic}{chk}</div><div class="ct__t">{label}</div></div>'


def card(p, i):
    sp, mrp = p["selling_price"], p["cost_price"]
    off = round((1 - sp / mrp) * 100) if mrp and mrp > sp else 0
    name = re.sub(r"\(\s*Refurbished\s*\)", "", p["product_name"], flags=re.I).strip().strip('"')
    name = name if len(name) < 44 else name[:42].rstrip() + "…"
    rating = float(p.get("average_rating") or 0)
    in_cart, wish = i == 1, i == 2  # show the states in the mock
    btn = (f'<div class="pc__btn pc__btn--in">{ic("check", 14, GREEN, 2.6)}In cart</div>' if in_cart
           else f'<div class="pc__btn">{ic("cart", 15, OR, 2)}Add to cart</div>')
    return (f'<div class="pc"><div class="pc__ph"><img src="{pimg(p)}" alt="">'
            + (f'<div class="pc__off">{off}% off</div>' if off else "")
            + f'<div class="pc__wish">{ic("heart", 16, OR if wish else INK3, 1.8, OR if wish else "none")}</div></div>'
            f'<div class="pc__meta"><span>{e(p.get("brand_name") or "")}</span>'
            + (f'<span class="pc__rt">{ic("star", 11, OR, 0, OR)}{rating:.1f}</span>' if rating else "") + '</div>'
            f'<div class="pc__name">{e(name)}</div>'
            f'<div class="pc__price"><span class="pc__sp">{inr(sp)}</span>' + (f'<span class="pc__mrp">{inr(mrp)}</span>' if off else "") + '</div>'
            f'{btn}</div>')


cats = "".join(cat_tile(i, l, a) for i, (l, _, a) in enumerate(CATS))
cards = "".join(card(p, i) for i, p in enumerate(items))
TRUST = [("check", "Quality tested"), ("shield", "With warranty"), ("tag", "Up to 86% off")]
trust = "".join(f'<div class="tr">{ic(k, 14, "#FFFFFF", 2.2)}{t}</div>' for k, t in TRUST)

page = f"""<!doctype html><html><head><meta charset="utf-8">
<meta name="viewport" content="width=390">
<title>FixPapa App — Refurbished</title>
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&family=Manrope:wght@600;700;800&display=swap" rel="stylesheet">
<style>
* {{ margin:0; padding:0; box-sizing:border-box; }}
body {{ background:#E5E7EB; font-family:'Inter',sans-serif; color:{INK2}; -webkit-font-smoothing:antialiased; display:flex; justify-content:center; padding:24px 0; }}
.screen {{ width:390px; background:#FFFFFF; display:flex; flex-direction:column; overflow:hidden; }}
.h {{ font-family:'Manrope',sans-serif; font-weight:800; color:{INK}; }}

.hdr {{ background:linear-gradient(135deg,{OR} 0%,#FF8A1F 100%); display:flex; flex-direction:column; padding-bottom:16px; }}
.status {{ height:44px; padding:0 24px; display:flex; align-items:center; justify-content:space-between; font-weight:600; font-size:15px; color:#FFFFFF; }}
.top {{ padding:6px 16px 0; display:flex; align-items:center; gap:12px; }}
.circ {{ width:40px; height:40px; border-radius:20px; background:#FFFFFF; display:flex; align-items:center; justify-content:center; box-shadow:0 3px 10px rgba(122,46,0,.12); position:relative; flex-shrink:0; }}
.circ__n {{ position:absolute; right:-2px; top:-2px; min-width:18px; height:18px; padding:0 4px; border-radius:9px; background:{INK}; border:1.5px solid #FFFFFF; color:#FFFFFF; font-size:10px; font-weight:700; display:flex; align-items:center; justify-content:center; }}
.ttl {{ flex:1; min-width:0; display:flex; flex-direction:column; }}
.ttl__h {{ font-size:22px; line-height:27px; color:#FFFFFF; }}
.ttl__s {{ font-size:12.5px; font-weight:500; color:rgba(255,255,255,.88); }}
.search {{ margin:14px 16px 0; height:46px; border-radius:23px; background:#FFFFFF; display:flex; align-items:center; gap:10px; padding:0 16px; box-shadow:0 4px 14px rgba(122,46,0,.12); }}
.search span {{ flex:1; font-size:14px; color:{INK3}; }}
.trs {{ margin:12px 16px 0; display:flex; gap:6px; }}
.tr {{ height:28px; padding:0 9px; border-radius:14px; background:rgba(255,255,255,.18); border:1px solid rgba(255,255,255,.35); color:#FFFFFF; font-size:11px; font-weight:600; display:flex; align-items:center; gap:5px; white-space:nowrap; }}

.sec {{ padding:20px 16px 0; }}
.sec__t {{ font-size:18px; line-height:24px; }}
.sec__s {{ margin-top:2px; font-size:12.5px; color:{INK3}; }}
.cts {{ display:flex; gap:10px; padding:14px 16px 0; overflow:hidden; }}
.ct {{ width:92px; flex-shrink:0; display:flex; flex-direction:column; align-items:center; gap:8px; }}
.ct__ph {{ width:92px; height:84px; border-radius:18px; background:{BG2}; border:1.5px solid {BG2}; display:flex; align-items:center; justify-content:center; position:relative; }}
.ct.on .ct__ph {{ background:{OR_SOFT}; border-color:{OR}; }}
.ct__chk {{ position:absolute; right:6px; top:6px; width:18px; height:18px; border-radius:9px; background:{OR}; display:flex; align-items:center; justify-content:center; }}
.ct__t {{ font-size:13px; font-weight:500; color:{INK}; }}
.ct.on .ct__t {{ color:{OR}; font-weight:700; }}
.all {{ width:60px; display:flex; flex-wrap:wrap; gap:4px; }}
.all__c {{ width:28px; height:24px; border-radius:6px; background:#FFFFFF; display:flex; align-items:center; justify-content:center; }}

.bar {{ margin:20px 16px 0; padding-top:16px; border-top:1px solid {LINE}; display:flex; align-items:center; gap:8px; }}
.bar__n {{ flex:1; display:flex; flex-direction:column; }}
.bar__c {{ font-size:15px; }}
.bar__s {{ font-size:11.5px; color:{INK3}; }}
.pill {{ height:36px; padding:0 12px; border-radius:18px; border:1px solid {LINE}; background:#FFFFFF; display:flex; align-items:center; gap:6px; font-size:12.5px; font-weight:600; color:{INK}; }}

.grid {{ padding:14px 16px 24px; display:flex; flex-wrap:wrap; gap:12px; }}
.pc {{ width:173px; padding:8px 8px 10px; border-radius:18px; background:#FFFFFF; border:1px solid {LINE}; box-shadow:0 4px 12px rgba(11,18,32,.04); display:flex; flex-direction:column; }}
.pc__ph {{ height:136px; border-radius:14px; background:{BG2}; position:relative; display:flex; align-items:center; justify-content:center; }}
.pc__ph img {{ width:108px; height:108px; object-fit:contain; mix-blend-mode:multiply; }}
.pc__off {{ position:absolute; left:8px; top:8px; padding:3px 7px; border-radius:6px; background:#FFFFFF; color:{GREEN}; font-size:10.5px; font-weight:700; }}
.pc__wish {{ position:absolute; right:8px; top:8px; width:30px; height:30px; border-radius:15px; background:#FFFFFF; display:flex; align-items:center; justify-content:center; }}
.pc__meta {{ margin-top:9px; padding:0 2px; display:flex; justify-content:space-between; align-items:center; font-size:11px; font-weight:500; color:{MUTED}; }}
.pc__rt {{ display:flex; align-items:center; gap:3px; font-weight:600; color:{INK3}; }}
.pc__name {{ margin-top:3px; padding:0 2px; font-size:13px; line-height:17px; font-weight:500; color:{INK2}; height:34px; overflow:hidden; }}
.pc__price {{ margin-top:6px; padding:0 2px; display:flex; align-items:baseline; gap:6px; }}
.pc__sp {{ font-family:'Manrope',sans-serif; font-weight:800; font-size:16px; color:{INK}; }}
.pc__mrp {{ font-size:11.5px; color:{MUTED}; text-decoration:line-through; }}
.pc__btn {{ margin-top:10px; height:34px; border-radius:12px; background:{OR_SOFT}; color:{OR}; font-size:12.5px; font-weight:700; display:flex; align-items:center; justify-content:center; gap:6px; }}
.pc__btn--in {{ background:#F0FDF4; color:{GREEN}; }}
</style></head><body>
<div class="screen">
  <div class="hdr">
    <div class="status"><span>9:41</span><span style="font-size:12px">●●● ▮</span></div>
    <div class="top">
      <div class="circ">{ic("back", 20, INK, 2)}</div>
      <div class="ttl"><div class="h ttl__h">Refurbished</div><div class="ttl__s">Certified devices, like new</div></div>
      <div class="circ">{ic("heart", 20, INK, 1.9)}</div>
      <div class="circ">{ic("cart", 20, INK, 1.9)}<div class="circ__n">2</div></div>
    </div>
    <div class="search">{ic("search", 19, INK3, 2)}<span>Search refurbished laptops, desktops…</span></div>
    <div class="trs">{trust}</div>
  </div>

  <div class="sec"><div class="h sec__t">Shop by category</div><div class="sec__s">Pick a device to see what's in stock</div></div>
  <div class="cts">{cats}</div>

  <div class="bar">
    <div class="bar__n"><div class="h bar__c">{total} products</div><div class="bar__s">All categories</div></div>
    <div class="pill">{ic("filter", 15, INK, 2)}Filter</div>
    <div class="pill">{ic("sort", 15, INK, 2)}Newest{ic("down", 14, INK3, 2.2)}</div>
  </div>
  <div class="grid">{cards}</div>
</div>
</body></html>"""

open(OUT, "w").write(page)
print("wrote", OUT, len(page) // 1024, "KB")
