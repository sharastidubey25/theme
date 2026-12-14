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

# spec line — same fields as _specLine in rental_detail_screen.dart (first 4 present)
SPEC = [clean(p.get(k)) for k in ("processor", "ram", "storage", "printer_type", "printer_technology", "projector_type", "port")] + [model]
spec_line = " · ".join([x for x in SPEC if x and x.lower() != title.lower()][:4])  # title not repeated
SHOWN = 6
spec_rows = "".join(f'<div class="r"><span class="r__k">{e(k)}</span><span class="r__v">{e(v)}</span></div>' for k, v in rows[:SHOWN])
PERKS = [("Monthly plan", "Pay month by month"), ("Delivered &amp; set up", "At home or office"), ("Home &amp; office use", "For personal or business work")]
perks = "".join(f'<div class="r"><span class="ck">{ic("check", 15, INK3, 2.2)}</span><div class="r__b"><div class="r__t">{t}</div><div class="r__s">{s}</div></div></div>' for t, s in PERKS)
price = inr(p["selling_price"])

page = f"""<!doctype html><html><head><meta charset="utf-8">
<meta name="viewport" content="width=390">
<title>FixPapa App — Rental detail</title>
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&family=Manrope:wght@600;700;800&display=swap" rel="stylesheet">
<style>
* {{ margin:0; padding:0; box-sizing:border-box; }}
body {{ background:#E5E7EB; font-family:'Inter',sans-serif; color:{INK2}; -webkit-font-smoothing:antialiased; display:flex; justify-content:center; align-items:flex-start; gap:40px; padding:24px 0; }}
.screen {{ width:390px; background:#FFFFFF; display:flex; flex-direction:column; overflow:hidden; position:relative; }}
.h {{ font-family:'Manrope',sans-serif; font-weight:800; color:{INK}; }}
.gal {{ height:320px; background:{BG2}; position:relative; display:flex; align-items:center; justify-content:center; flex-shrink:0; }}
.dbar {{ height:98px; background:{BG2}; position:relative; flex-shrink:0; }}
.gal img {{ width:250px; height:210px; object-fit:contain; mix-blend-mode:multiply; margin-top:20px; }}
.status {{ position:absolute; left:0; right:0; top:0; height:44px; padding:0 24px; display:flex; align-items:center; justify-content:space-between; font-weight:600; font-size:15px; color:{INK}; }}
.bar {{ position:absolute; left:16px; right:16px; top:50px; display:flex; justify-content:space-between; }}
.circ {{ width:40px; height:40px; border-radius:20px; background:#FFFFFF; display:flex; align-items:center; justify-content:center; box-shadow:0 2px 8px rgba(11,18,32,.06); position:relative; }}
.circ__n {{ position:absolute; right:-2px; top:-2px; min-width:18px; height:18px; padding:0 4px; border-radius:9px; background:{OR}; border:1.5px solid #FFFFFF; color:#FFFFFF; font-size:10px; font-weight:700; display:flex; align-items:center; justify-content:center; }}
.tg {{ position:absolute; left:16px; bottom:16px; height:24px; padding:0 10px; border-radius:12px; background:#FFFFFF; font-size:11.5px; font-weight:600; color:{INK3}; display:flex; align-items:center; }}
.sum {{ padding:18px 16px; border-bottom:1px solid {LINE}; display:flex; flex-direction:column; }}
.meta {{ font-size:12.5px; color:{MUTED}; }}
.ttl {{ margin-top:4px; font-size:21px; line-height:27px; }}
.spl {{ margin-top:4px; font-size:13px; line-height:19px; color:{INK3}; }}
.price {{ margin-top:14px; display:flex; align-items:baseline; gap:4px; }}
.price__v {{ font-size:24px; }}
.price__p {{ font-size:13px; color:{INK3}; }}
.pmeta {{ margin-top:4px; font-size:12px; color:{MUTED}; }}
.lb {{ padding:22px 16px 6px; font-size:11.5px; font-weight:700; letter-spacing:.6px; color:{MUTED}; }}
.blk {{ display:flex; flex-direction:column; border-bottom:1px solid {LINE}; }}
.r {{ margin-left:16px; padding:12px 16px 12px 0; display:flex; align-items:flex-start; gap:12px; font-size:13px; }}
.r + .r {{ border-top:1px solid {LINE}; }}
.r__k {{ width:130px; flex-shrink:0; color:{INK3}; }}
.r__v {{ flex:1; font-weight:600; color:{INK}; }}
.r__b {{ flex:1; display:flex; flex-direction:column; gap:1px; }}
.r__t {{ font-size:13.5px; font-weight:600; color:{INK}; }}
.r__s {{ font-size:12.5px; color:{MUTED}; }}
.r__a {{ align-self:center; font-weight:700; color:{OR}; white-space:nowrap; }}
.ck {{ margin-top:1px; }}
.more {{ padding:12px 16px; font-size:13px; font-weight:700; color:{OR}; border-top:1px solid {LINE}; }}
.about {{ padding:0 16px 14px; font-size:13px; line-height:20px; color:{INK2}; border-bottom:1px solid {LINE}; }}
.spacer {{ height:100px; }}
.foot {{ position:absolute; left:0; right:0; bottom:0; padding:12px 16px 26px; background:#FFFFFF; border-top:1px solid {LINE}; display:flex; align-items:center; gap:12px; }}
.foot__p {{ display:flex; flex-direction:column; }}
.foot__v {{ font-size:19px; line-height:24px; }}
.foot__s {{ font-size:11.5px; color:{MUTED}; }}
.foot__btn {{ flex:1; height:50px; border-radius:14px; background:{OR}; color:#FFFFFF; font-size:15px; font-weight:700; display:flex; align-items:center; justify-content:center; }}
</style></head><body>
<div class="screen">
  <div class="gal">
    <img src="{photo}" alt="">
    <div class="status"><span>9:41</span><span style="font-size:12px">●●● ▮</span></div>
    <div class="bar"><div class="circ">{ic("back", 20, INK, 2)}</div><div class="circ">{ic("cart", 20, INK, 1.9)}<div class="circ__n">1</div></div></div>
    <div class="tg">For rent</div>
  </div>
  <div class="sum">
    <div class="meta">{e(clean(p["brand"]))} · {e(p["category"])}</div>
    <div class="h ttl">{e(title)}</div>
    <div class="spl">{e(spec_line)}</div>
    <div class="price"><span class="h price__v">{price}</span><span class="price__p">/month</span></div>
    <div class="pmeta">Delivered &amp; set up · Pay month by month</div>
  </div>
  <div class="lb">RENTAL PLAN</div><div class="blk">{perks}</div>
  <div class="lb">SPECIFICATIONS</div><div class="blk">{spec_rows}<div class="more">Show all {len(rows)}</div></div>
  {f'<div class="lb">ABOUT</div><div class="about">{e(intro[0])}</div>' if intro else ''}
  <div class="blk" style="margin-top:10px"><div class="r"><div class="r__b"><div class="r__t">Need more units or another model?</div><div class="r__s">Tell us what you need — we'll arrange it</div></div><span class="r__a">Talk to us ›</span></div></div>
  <div class="spacer"></div>
  <div class="foot">
    <div class="foot__p"><div class="h foot__v">{price}</div><div class="foot__s">per month</div></div>
    <div class="foot__btn">Add to cart</div>
  </div>
</div>
<!-- scrolled: the grey strip with back / cart stays fixed (DetailBar in lib/shared/widgets/kit.dart) -->
<div class="screen" style="height:844px">
  <div class="dbar"><div class="status"><span>9:41</span><span style="font-size:12px">●●● ▮</span></div>
    <div class="bar"><div class="circ">{ic("back", 20, INK, 2)}</div><div class="circ">{ic("cart", 20, INK, 1.9)}<div class="circ__n">1</div></div></div></div>
  <div class="lb">RENTAL PLAN</div><div class="blk">{perks}</div>
  <div class="lb">SPECIFICATIONS</div><div class="blk">{spec_rows}<div class="more">Show all {len(rows)}</div></div>
  <div class="foot"><div class="foot__p"><div class="h foot__v">{price}</div><div class="foot__s">per month</div></div><div class="foot__btn">Add to cart</div></div>
</div>
</body></html>"""

open(OUT, "w").write(page)
print("wrote", OUT, len(page) // 1024, "KB", "| rows", len(rows), "| intro", len(intro), "| spec", spec_line)
