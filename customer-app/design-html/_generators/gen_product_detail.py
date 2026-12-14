"""Generate design-html/17-product-detail.html — product detail (refurbished / new), shown with a live
refurbished Dell Latitude 5420 (p_detail.json = product/detail API).
Frames: 01 full page · 02 already in cart (top of page + Go to cart bar) · 03 Get a quote sheet.
Same layout as lib/features/shop/product_detail_screen.dart.

Run: python3 -I gen_product_detail.py <generators dir> <out>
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
OR, OR_SOFT, LINE, LINE2, BG2, NAVY = "#FF6A00", "#FFF4EC", "#EEF0F4", "#D5DBE5", "#F6F7F9", "#1A2540"
GREEN, GREEN_SOFT = "#16A34A", "#DCFCE7"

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


# --- description → intro + spec rows (same rules as parseRentalDescription in rental_detail_screen.dart; used for product_highlights)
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


# --- same rules as splitProductName() in product_detail_screen.dart
def split_name(name):
    n = clean(name).strip('"').strip()
    parts = [x.strip() for x in re.split(r"\s*\|\s*|\s+/\s*|\s*/\s+|(?<=[A-Za-z])-\s+", n) if x.strip()]
    if not parts:
        return n, []
    return parts[0], parts[1:7]


p = json.load(open(f"{SP}/p_detail.json"))["data"]
title, chips = split_name(p["product_name"])
cost, sell = p["cost_price"], p["product_offers"][0]["selling_price"] - p["product_offers"][0]["discount"]
save, pct = cost - sell, round((cost - sell) / cost * 100)
avail = p["stock"] - p["reserve_stock"]
rating = float(p["average_rating"] or 0)
_, rows = parse_desc(p["product_highlights"])
about = [b for b in (re.sub(r"\s+", " ", html.unescape(re.sub(r"<[^>]+>", " ", x))).strip()
                     for x in re.split(r"</p>|<br\s*/?>", p["product_description"])) if b]
gal = [x for x in p["product_gallery"] if not x.lower().endswith(".avif")]
photo = img(CDN + "product_gallery/" + quote(gal[0] if gal else "default_image.png"), 600)

SPEC_LINE = " · ".join(chips)
SHOWN = 6
spec_rows = "".join(f'<div class="r"><span class="r__k">{e(k)}</span><span class="r__v">{e(v)}</span></div>' for k, v in rows[:SHOWN])
PERKS = [("Quality tested", "CPU, RAM, storage, ports, display &amp; thermals checked"),
         ("FixPapa warranty", "Up to 3 years cover on hardware faults"),
         ("Good condition", "Deep-cleaned, graded &amp; packed")]
perks = "".join(f'<div class="r"><span class="ck">{ic("check", 15, INK3, 2.2)}</span><div class="r__b"><div class="r__t">{t}</div><div class="r__s">{s}</div></div></div>' for t, s in PERKS)


def gallery(cart_n):
    return f"""<div class="gal">
    <img src="{photo}" alt="">
    <div class="status"><span>9:41</span><span style="font-size:12px">●●● ▮</span></div>
    <div class="bar"><div class="circ">{ic("back", 20, INK, 2)}</div><div class="bar__r"><div class="circ">{ic("heart", 20, INK, 1.9)}</div><div class="circ">{ic("cart", 20, INK, 1.9)}{f'<div class="circ__n">{cart_n}</div>' if cart_n else ''}</div></div></div>
    <div class="tg">Refurbished · Good condition</div>
  </div>"""


def head():
    return f"""<div class="sum">
    <div class="meta"><span>{e(clean(p["brand_name"]))} · {e(p["product_category_name"])}</span>{f'<span class="rt">★ {rating:.1f}</span>' if rating else ''}</div>
    <div class="h ttl">{e(title)}</div>
    <div class="spl">{e(SPEC_LINE)}</div>
    <div class="price"><span class="h price__v">{inr(sell)}</span><span class="price__m">{inr(cost)}</span><span class="price__o">{pct}% off</span></div>
    <div class="pmeta">Inclusive of all taxes · <span class="ok">In stock{f' · only {avail} left' if avail <= 5 else ''}</span></div>
  </div>"""


def foot(in_cart):
    left = f'<div class="foot__p"><div class="h foot__v">{inr(sell)}</div><div class="foot__s">incl. taxes</div></div>'
    if in_cart:
        return f'<div class="foot">{left}<div class="foot__del">{ic("trash", 19, INK3, 2)}</div><div class="foot__btn">Go to cart</div></div>'
    return f'<div class="foot">{left}<div class="foot__btn">Add to cart</div></div>'


CSS = f"""
* {{ margin:0; padding:0; box-sizing:border-box; }}
body {{ background:#E5E7EB; font-family:'Inter',sans-serif; color:{INK2}; -webkit-font-smoothing:antialiased; display:flex; justify-content:center; align-items:flex-start; gap:40px; padding:24px 0; }}
.col {{ display:flex; flex-direction:column; gap:10px; }}
.frame-title {{ font-size:13px; font-weight:700; letter-spacing:.6px; color:{INK3}; }}
.screen {{ width:390px; background:#FFFFFF; display:flex; flex-direction:column; overflow:hidden; position:relative; }}
.h {{ font-family:'Manrope',sans-serif; font-weight:800; color:{INK}; }}
.gal {{ height:320px; background:{BG2}; position:relative; display:flex; align-items:center; justify-content:center; flex-shrink:0; }}
.dbar {{ height:98px; background:{BG2}; position:relative; flex-shrink:0; }}
.gal img {{ width:260px; height:210px; object-fit:contain; mix-blend-mode:multiply; margin-top:20px; }}
.status {{ position:absolute; left:0; right:0; top:0; height:44px; padding:0 24px; display:flex; align-items:center; justify-content:space-between; font-weight:600; font-size:15px; color:{INK}; }}
.bar {{ position:absolute; left:16px; right:16px; top:50px; display:flex; justify-content:space-between; }}
.bar__r {{ display:flex; gap:10px; }}
.circ {{ width:40px; height:40px; border-radius:20px; background:#FFFFFF; display:flex; align-items:center; justify-content:center; box-shadow:0 2px 8px rgba(11,18,32,.06); position:relative; }}
.circ__n {{ position:absolute; right:-2px; top:-2px; min-width:18px; height:18px; padding:0 4px; border-radius:9px; background:{OR}; border:1.5px solid #FFFFFF; color:#FFFFFF; font-size:10px; font-weight:700; display:flex; align-items:center; justify-content:center; }}
.tg {{ position:absolute; left:16px; bottom:16px; height:24px; padding:0 10px; border-radius:12px; background:#FFFFFF; font-size:11.5px; font-weight:600; color:{INK3}; display:flex; align-items:center; }}
.sum {{ padding:18px 16px 18px; border-bottom:1px solid {LINE}; display:flex; flex-direction:column; }}
.meta {{ display:flex; justify-content:space-between; font-size:12.5px; color:{MUTED}; }}
.rt {{ font-weight:600; color:{INK3}; }}
.ttl {{ margin-top:4px; font-size:21px; line-height:27px; }}
.spl {{ margin-top:4px; font-size:13px; line-height:19px; color:{INK3}; }}
.price {{ margin-top:14px; display:flex; align-items:baseline; gap:8px; }}
.price__v {{ font-size:24px; }}
.price__m {{ font-size:14px; color:{MUTED}; text-decoration:line-through; }}
.price__o {{ font-size:14px; font-weight:600; color:{GREEN}; }}
.pmeta {{ margin-top:4px; font-size:12px; color:{MUTED}; }}
.ok {{ color:{INK3}; font-weight:600; }}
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
.about {{ padding:0 16px; font-size:13px; line-height:20px; color:{INK2}; }}
.rm {{ padding:8px 16px 14px; font-size:13px; font-weight:700; color:{OR}; border-bottom:1px solid {LINE}; }}
.spacer {{ height:100px; flex-shrink:0; }}
.foot {{ position:absolute; left:0; right:0; bottom:0; padding:12px 16px 26px; background:#FFFFFF; border-top:1px solid {LINE}; display:flex; align-items:center; gap:12px; }}
.foot__p {{ display:flex; flex-direction:column; }}
.foot__v {{ font-size:19px; line-height:24px; }}
.foot__s {{ font-size:11.5px; color:{MUTED}; }}
.foot__btn {{ flex:1; height:50px; border-radius:14px; background:{OR}; color:#FFFFFF; font-size:15px; font-weight:700; display:flex; align-items:center; justify-content:center; }}
.foot__del {{ width:50px; height:50px; border-radius:14px; border:1px solid {LINE}; display:flex; align-items:center; justify-content:center; }}
.dim {{ position:absolute; inset:0; background:rgba(11,18,32,.45); }}
.qs {{ position:absolute; left:0; right:0; bottom:0; border-radius:24px 24px 0 0; background:#FFFFFF; padding:10px 20px 30px; display:flex; flex-direction:column; }}
.hdl {{ align-self:center; width:40px; height:4px; border-radius:2px; background:{LINE2}; margin-bottom:14px; }}
.qs__t {{ font-size:19px; }}
.qs__s {{ margin-top:3px; font-size:12.5px; color:{INK3}; }}
.lbl {{ margin-top:16px; font-size:12.5px; font-weight:600; color:{INK2}; }}
.fld {{ margin-top:6px; height:50px; border-radius:12px; border:1.5px solid {LINE}; padding:0 14px; display:flex; align-items:center; font-size:14px; color:{INK}; }}
.fld--on {{ border-color:{OR}; }}
.fld--ta {{ height:84px; align-items:flex-start; padding-top:14px; color:{MUTED}; }}
.seg {{ margin-top:16px; height:40px; padding:3px; border-radius:12px; background:{BG2}; display:flex; }}
.seg div {{ flex:1; border-radius:9px; display:flex; align-items:center; justify-content:center; font-size:13px; font-weight:600; color:{INK3}; }}
.seg .on {{ background:#FFFFFF; color:{INK}; box-shadow:0 1px 3px rgba(11,18,32,.1); }}
.qs__btn {{ margin-top:18px; height:52px; border-radius:14px; background:{OR}; color:#FFFFFF; font-size:15px; font-weight:700; display:flex; align-items:center; justify-content:center; }}
"""

body_full = f"""{head()}
  <div class="lb">WHY BUY REFURBISHED</div><div class="blk">{perks}</div>
  <div class="lb">SPECIFICATIONS</div><div class="blk">{spec_rows}<div class="more">Show all {len(rows)}</div></div>
  <div class="lb">ABOUT</div><div class="about">{e(about[0])}</div><div class="rm">Read more</div>
  <div class="blk" style="margin-top:10px"><div class="r"><div class="r__b"><div class="r__t">Buying in bulk?</div><div class="r__s">Get the best price from our partners</div></div><span class="r__a">Get a quote ›</span></div></div>
  <div class="spacer"></div>"""

f1 = f'<div class="screen">{gallery(0)}{body_full}{foot(False)}</div>'
f2 = f'<div class="screen" style="height:844px">{gallery(1)}{head()}<div class="lb">WHY BUY REFURBISHED</div><div class="blk">{perks}</div>{foot(True)}</div>'
# Scrolled: the grey strip with back / heart / cart stays fixed (DetailBar in lib/shared/widgets/kit.dart).
f4 = f"""<div class="screen" style="height:844px">
  <div class="dbar"><div class="status"><span>9:41</span><span style="font-size:12px">●●● ▮</span></div>
    <div class="bar"><div class="circ">{ic("back", 20, INK, 2)}</div><div class="bar__r"><div class="circ">{ic("heart", 20, INK, 1.9)}</div><div class="circ">{ic("cart", 20, INK, 1.9)}</div></div></div></div>
  <div class="lb">SPECIFICATIONS</div><div class="blk">{spec_rows}<div class="more">Show all {len(rows)}</div></div>
  <div class="lb">ABOUT</div><div class="about">{e(about[0])}</div><div class="rm">Read more</div>{foot(False)}</div>"""
f3 = f"""<div class="screen" style="height:844px">{gallery(0)}{head()}
  <div class="dim"></div>
  <div class="qs"><div class="hdl"></div>
    <div class="h qs__t">Buying in bulk?</div>
    <div class="qs__s">Partners reply with their best price for your order.</div>
    <div class="seg"><div class="on">Get a quote</div><div>Make an offer</div></div>
    <div class="lbl">Units</div><div class="fld fld--on">3</div>
    <div class="lbl">Comments</div><div class="fld fld--ta">E.g. delivery city, configuration, timeline</div>
    <div class="qs__btn">Request quote</div>
  </div></div>"""

page = f"""<!doctype html><html><head><meta charset="utf-8">
<meta name="viewport" content="width=390">
<title>FixPapa App — Product detail</title>
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&family=Manrope:wght@600;700;800&display=swap" rel="stylesheet">
<style>{CSS}</style></head><body>
<div class="col"><div class="frame-title">01 · PRODUCT DETAIL — REFURBISHED</div>{f1}</div>
<div class="col"><div class="frame-title">02 · ALREADY IN CART</div>{f2}</div>
<div class="col"><div class="frame-title">03 · BUYING IN BULK SHEET</div>{f3}</div>
<div class="col"><div class="frame-title">04 · SCROLLED — TOP BUTTONS STAY FIXED</div>{f4}</div>
</body></html>"""

open(OUT, "w").write(page)
print("wrote", OUT, len(page) // 1024, "KB | rows", len(rows), "| chips", chips)
