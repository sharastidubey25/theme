"""Generate design-html/13-rent-detail.html — rental product detail (shown: Lenovo i7 10th Gen desktop): photo
gallery with back / cart, title + intro, key spec tiles, rental perks, full specifications (parsed from the
description: table rows / "Key: Value" lines), help card, sticky price + Add to cart bar.
Same layout as lib/features/rental/rental_detail_screen.dart.

Run: python3 -I gen_rent_detail.py <generators dir> <out>
Figma-safe: inlined images, flexbox only, no pseudo elements / sticky / line-clamp.
"""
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

P = dict(re.findall(r"^  '(\w+)': '(.*)',$", open(APP + "lib/shared/widgets/app_icons_data.dart").read(), re.M))


def ic(name, size=20, color=INK2, sw=1.8, fill="none"):
    return (f'<svg width="{size}" height="{size}" viewBox="0 0 24 24" fill="{fill}" stroke="{color}" '
            f'stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round">{P[name]}</svg>')


def inr(v):
    whole, frac = f"{v:.2f}".split(".")
    s = whole
    if len(s) > 3:
        head, tail, parts = s[:-3], s[-3:], []
        while len(head) > 2:
            parts.insert(0, head[-2:])
            head = head[:-2]
        if head:
            parts.insert(0, head)
        s = ",".join(parts) + "," + tail
    return "₹" + s + ("" if frac == "00" else "." + frac)


def clean(v):
    return re.sub(r"[​‎‏﻿]", "", str(v or "")).strip()


# --- description → intro + spec rows (same rules as parseRentalDescription in rental_detail_screen.dart)
HEADS = {"specification", "specifications", "details", "feature", "features", "description", "value", "spec"}


def _txt(s):
    s = re.sub(r"<[^>]+>", " ", s)
    s = html.unescape(s).replace("​", " ").replace("‎", "").replace("\xa0", " ")
    return re.sub(r"\s+", " ", s).strip()


def parse_desc(d):
    d = d or ""
    rows, intro = [], []
    for tr in re.findall(r"<tr[^>]*>(.*?)</tr>", d, re.S | re.I):
        cells = [c for c in (_txt(c) for c in re.findall(r"<t[dh][^>]*>(.*?)</t[dh]>", tr, re.S | re.I)) if c]
        if len(cells) == 2 and not (cells[0].lower() in HEADS and cells[1].lower() in HEADS):
            rows.append((cells[0].rstrip(":"), cells[1]))
    rest = re.sub(r"<table.*?</table>", " ", d, flags=re.S | re.I)
    for b in (_txt(b) for b in re.split(r"<(?:/p|br\s*/?|/li|/div|/h\d)>", rest, flags=re.I)):
        if not b:
            continue
        m = re.match(r"^([A-Za-z][A-Za-z0-9 /&()\-]{1,28}):\s*(.+)$", b)
        if m and len(m.group(2)) < 120:
            rows.append((m.group(1).strip(), m.group(2).strip()))
        elif len(b) > 2:
            intro.append(b)
    return intro, rows


p = json.load(open(f"{SP}/rent_detail.json"))["data"]
intro, rows = parse_desc(p["description"])
row = {k.lower(): v for k, v in rows}
title = clean(p["processor"]) or clean(p["category"])
model = row.get("model") or row.get("series") or ""
gal = [x for x in p["product_gallery"] if not x.lower().endswith(".avif")]
photo = img(CDN + "product_gallery/" + quote(gal[0] if gal else "default_image.png"), 600)

# key tiles — computers: processor / RAM / storage / model; printers & projectors use their own fields
TILES = [("chip", "Processor", clean(p["processor"])), ("bolt", "RAM", clean(p["ram"])),
         ("box", "Storage", clean(p["storage"])), ("tag", "Model", model)]
tiles = "".join(f'<div class="kt"><div class="kt__ic">{ic(i, 18, OR, 2)}</div><div class="kt__l">{l}</div><div class="kt__v">{e(v)}</div></div>'
                for i, l, v in TILES if v)
SHOWN = 6
spec_rows = "".join(f'<div class="sr"><div class="sr__k">{e(k)}</div><div class="sr__v">{e(v)}</div></div>' for k, v in rows[:SHOWN])
PERKS = [("calendar", "Monthly plan", "Pay month by month"), ("truck", "Delivered &amp; set up", "At home or office"),
         ("office", "Home &amp; office use", "For personal or business work")]
perks = "".join(f'<div class="pk"><div class="pk__ic">{ic(i, 18, OR, 2)}</div><div><div class="pk__t">{t}</div><div class="pk__s">{s}</div></div></div>' for i, t, s in PERKS)

page = f"""<!doctype html><html><head><meta charset="utf-8">
<meta name="viewport" content="width=390">
<title>FixPapa App — Rental detail</title>
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&family=Manrope:wght@600;700;800&display=swap" rel="stylesheet">
<style>
* {{ margin:0; padding:0; box-sizing:border-box; }}
body {{ background:#E5E7EB; font-family:'Inter',sans-serif; color:{INK2}; -webkit-font-smoothing:antialiased; display:flex; justify-content:center; padding:24px 0; }}
.screen {{ width:390px; background:#FFFFFF; display:flex; flex-direction:column; overflow:hidden; position:relative; }}
.h {{ font-family:'Manrope',sans-serif; font-weight:800; color:{INK}; }}

.gal {{ height:320px; background:{BG2}; position:relative; display:flex; align-items:center; justify-content:center; }}
.gal img {{ width:250px; height:220px; object-fit:contain; mix-blend-mode:multiply; margin-top:24px; }}
.status {{ position:absolute; left:0; right:0; top:0; height:44px; padding:0 24px; display:flex; align-items:center; justify-content:space-between; font-weight:600; font-size:15px; color:{INK}; }}
.bar {{ position:absolute; left:16px; right:16px; top:50px; display:flex; justify-content:space-between; }}
.circ {{ width:40px; height:40px; border-radius:20px; background:#FFFFFF; display:flex; align-items:center; justify-content:center; box-shadow:0 3px 10px rgba(11,18,32,.08); position:relative; }}
.circ__n {{ position:absolute; right:-2px; top:-2px; min-width:18px; height:18px; padding:0 4px; border-radius:9px; background:{OR}; border:1.5px solid #FFFFFF; color:#FFFFFF; font-size:10px; font-weight:700; display:flex; align-items:center; justify-content:center; }}
.rent {{ position:absolute; left:16px; bottom:36px; padding:3px 9px; border-radius:8px; background:#1A2540; color:#FFFFFF; font-size:11px; font-weight:800; letter-spacing:.4px; }}

.sheet {{ margin-top:-20px; position:relative; border-radius:24px 24px 0 0; background:#FFFFFF; padding:20px 16px 0; display:flex; flex-direction:column; }}
.br {{ font-size:12px; font-weight:600; color:{MUTED}; }}
.ttl {{ margin-top:3px; font-size:21px; line-height:27px; }}
.intro {{ margin-top:4px; font-size:13px; line-height:19px; color:{INK3}; }}
.price {{ margin-top:12px; display:flex; align-items:baseline; gap:4px; }}
.price__v {{ font-size:24px; color:{INK}; }}
.price__p {{ font-size:13px; color:{INK3}; }}

.kts {{ margin-top:16px; display:flex; flex-wrap:wrap; gap:10px; }}
.kt {{ width:173px; padding:12px; border-radius:14px; background:{BG2}; display:flex; flex-direction:column; }}
.kt__ic {{ width:32px; height:32px; border-radius:10px; background:#FFFFFF; display:flex; align-items:center; justify-content:center; }}
.kt__l {{ margin-top:8px; font-size:11px; font-weight:500; color:{MUTED}; }}
.kt__v {{ margin-top:1px; font-size:13px; line-height:17px; font-weight:700; color:{INK}; }}

.pks {{ margin-top:16px; padding:6px 14px; border-radius:16px; background:{OR_SOFT}; display:flex; flex-direction:column; }}
.pk {{ padding:9px 0; display:flex; align-items:center; gap:12px; }}
.pk + .pk {{ border-top:1px solid #FCD9BD; }}
.pk__ic {{ width:34px; height:34px; border-radius:17px; background:#FFFFFF; display:flex; align-items:center; justify-content:center; flex-shrink:0; }}
.pk__t {{ font-size:13px; font-weight:700; color:{INK}; }}
.pk__s {{ font-size:11.5px; color:{INK3}; }}

.sec {{ margin-top:22px; display:flex; align-items:flex-end; justify-content:space-between; }}
.sec__t {{ font-size:17px; line-height:22px; }}
.sec__n {{ font-size:12px; color:{INK3}; }}
.specs {{ margin-top:10px; border:1px solid {LINE}; border-radius:16px; display:flex; flex-direction:column; overflow:hidden; }}
.sr {{ padding:11px 14px; display:flex; gap:12px; }}
.sr + .sr {{ border-top:1px solid {LINE}; }}
.sr__k {{ width:120px; flex-shrink:0; font-size:12.5px; color:{INK3}; }}
.sr__v {{ flex:1; font-size:12.5px; font-weight:600; color:{INK}; }}
.more {{ height:44px; border-top:1px solid {LINE}; display:flex; align-items:center; justify-content:center; gap:4px; font-size:13px; font-weight:700; color:{OR}; }}

.help {{ margin-top:20px; padding:14px; border-radius:18px; background:{INK}; display:flex; align-items:center; gap:12px; }}
.help__ic {{ width:44px; height:44px; border-radius:22px; background:#1A2540; display:flex; align-items:center; justify-content:center; flex-shrink:0; }}
.help__t {{ flex:1; display:flex; flex-direction:column; gap:3px; }}
.help__h {{ font-family:'Manrope',sans-serif; font-weight:800; font-size:14px; color:#FFFFFF; }}
.help__s {{ font-size:12px; color:#94A3B8; }}
.help__go {{ width:34px; height:34px; border-radius:17px; background:{OR}; display:flex; align-items:center; justify-content:center; flex-shrink:0; }}
.spacer {{ height:110px; }}

.foot {{ position:absolute; left:0; right:0; bottom:0; padding:12px 16px 26px; background:#FFFFFF; border-top:1px solid {LINE}; display:flex; align-items:center; gap:14px; box-shadow:0 -6px 18px rgba(11,18,32,.06); }}
.foot__p {{ display:flex; flex-direction:column; }}
.foot__v {{ font-size:19px; line-height:24px; }}
.foot__s {{ font-size:11.5px; color:{INK3}; }}
.foot__btn {{ flex:1; height:50px; border-radius:16px; background:{OR}; color:#FFFFFF; font-size:15px; font-weight:700; display:flex; align-items:center; justify-content:center; gap:8px; }}
</style></head><body>
<div class="screen">
  <div class="gal">
    <img src="{photo}" alt="">
    <div class="status"><span>9:41</span><span style="font-size:12px">●●● ▮</span></div>
    <div class="bar"><div class="circ">{ic("back", 20, INK, 2)}</div><div class="circ">{ic("cart", 20, INK, 1.9)}<div class="circ__n">1</div></div></div>
    <div class="rent">FOR RENT</div>
  </div>
  <div class="sheet">
    <div class="br">{e(clean(p["brand"]))} · {e(p["category"])}</div>
    <div class="h ttl">{e(title)}</div>
    <div class="intro">{e(intro[0]) if intro else ""}</div>
    <div class="price"><span class="h price__v">{inr(p["selling_price"])}</span><span class="price__p">/month</span></div>

    <div class="kts">{tiles}</div>
    <div class="pks">{perks}</div>

    <div class="sec"><div class="h sec__t">Full specifications</div><div class="sec__n">{len(rows)} details</div></div>
    <div class="specs">{spec_rows}<div class="more">Show all {len(rows)} {ic("down", 15, OR, 2.4)}</div></div>

    <div class="help">
      <div class="help__ic">{ic("headset", 22, OR, 1.8)}</div>
      <div class="help__t"><div class="help__h">Need more units or another model?</div><div class="help__s">Tell us what you need — we'll arrange it</div></div>
      <div class="help__go">{ic("arrow", 16, "#FFFFFF", 2.2)}</div>
    </div>
    <div class="spacer"></div>
  </div>
  <div class="foot">
    <div class="foot__p"><div class="h foot__v">{inr(p["selling_price"])}</div><div class="foot__s">per month</div></div>
    <div class="foot__btn">{ic("cart", 19, "#FFFFFF", 2)}Add to cart</div>
  </div>
</div>
</body></html>"""

open(OUT, "w").write(page)
print("wrote", OUT, len(page) // 1024, "KB", "| rows", len(rows), "| intro", len(intro))
