"""Generate design-html/14-rent-cart.html — cart with rentals: orange header, "On rent" group (real photo + RENT tag,
title, spec chips, price /month, units stepper, remove), delivery note, bill split (rent per month / products),
sticky total + checkout; second frame = empty cart. Same layout as lib/features/checkout/cart_screen.dart.

Run: python3 -I gen_rent_cart.py <generators dir> <out>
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
GREEN, RED = "#16A34A", "#DC2626"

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


def pimg(p):
    g = [x for x in p.get("product_gallery") or [] if not x.lower().endswith(".avif")]
    return img(CDN + "product_gallery/" + quote(g[0] if g else "default_image.png"), 220)


# mock cart: two live rental products (desktop x1, printer x2)
desk = json.load(open(f"{SP}/rent_desktop.json"))["data"]["items"][0]
prn = json.load(open(f"{SP}/rent_printer.json"))["data"]["items"][0]
CART = [(desk, clean(desk["processor"]), [f'{desk["ram"]} RAM', f'{desk["storage"]} storage'], 1),
        (prn, "Epson EcoTank L14150", [clean(prn["printer_type"]), clean(prn["port"])], 2)]  # title = rentalTitle()


def row(p, title, specs, q):
    chips = "".join(f'<div class="sp">{e(s)}</div>' for s in specs if s)
    return (f'<div class="ci"><div class="ci__top"><div class="ci__ph"><img src="{pimg(p)}" alt=""><div class="ci__tag">RENT</div></div>'
            f'<div class="ci__b"><div class="ci__br">{e(clean(p["brand"]))} · {e(p["category"])}</div><div class="ci__t">{e(title)}</div>'
            f'<div class="sps">{chips}</div>'
            f'<div class="ci__pr"><span class="h ci__sp">{inr(p["selling_price"] * q)}</span><span class="ci__per">/month</span>'
            + (f'<span class="ci__each">{inr(p["selling_price"])} × {q}</span>' if q > 1 else "") + '</div></div></div>'
            f'<div class="ci__ft"><div class="qty"><div class="qty__b">{ic("minus", 15, INK, 2.2)}</div><div class="qty__v">{q}</div>'
            f'<div class="qty__b">{ic("plus", 15, INK, 2.2)}</div></div><div class="ci__u">unit{"s" if q > 1 else ""}</div>'
            f'<div class="ci__rm">{ic("trash", 15, RED, 2)}Remove</div></div></div>')


rows = "".join(row(*c) for c in CART)
units = sum(q for *_, q in CART)
rent_total = sum(p["selling_price"] * q for p, _, _, q in CART)

CSS = f"""
* {{ margin:0; padding:0; box-sizing:border-box; }}
body {{ background:#E5E7EB; font-family:'Inter',sans-serif; color:{INK2}; -webkit-font-smoothing:antialiased; display:flex; justify-content:center; align-items:flex-start; gap:40px; padding:24px 0; }}
.screen {{ width:390px; min-height:844px; background:#FFFFFF; display:flex; flex-direction:column; overflow:hidden; position:relative; }}
.h {{ font-family:'Manrope',sans-serif; font-weight:800; color:{INK}; }}
.hdr {{ background:linear-gradient(135deg,{OR} 0%,#FF8A1F 100%); display:flex; flex-direction:column; padding-bottom:16px; }}
.status {{ height:44px; padding:0 24px; display:flex; align-items:center; justify-content:space-between; font-weight:600; font-size:15px; color:#FFFFFF; }}
.top {{ padding:6px 16px 0; display:flex; align-items:center; gap:12px; }}
.circ {{ width:40px; height:40px; border-radius:20px; background:#FFFFFF; display:flex; align-items:center; justify-content:center; box-shadow:0 3px 10px rgba(122,46,0,.12); flex-shrink:0; }}
.ttl {{ flex:1; display:flex; flex-direction:column; }}
.ttl__h {{ font-size:22px; line-height:27px; color:#FFFFFF; }}
.ttl__s {{ font-size:12.5px; font-weight:500; color:rgba(255,255,255,.88); }}

.grp {{ margin:18px 16px 10px; display:flex; align-items:center; gap:8px; }}
.grp__ic {{ width:30px; height:30px; border-radius:10px; background:{OR_SOFT}; display:flex; align-items:center; justify-content:center; }}
.grp__t {{ flex:1; font-size:16px; }}
.grp__n {{ font-size:12px; color:{INK3}; }}
.list {{ padding:0 16px; display:flex; flex-direction:column; gap:12px; }}
.ci {{ border-radius:18px; border:1px solid {LINE}; background:#FFFFFF; box-shadow:0 4px 12px rgba(11,18,32,.04); display:flex; flex-direction:column; }}
.ci__top {{ padding:10px; display:flex; gap:12px; }}
.ci__ph {{ width:92px; height:96px; flex-shrink:0; border-radius:14px; background:{BG2}; position:relative; display:flex; align-items:center; justify-content:center; }}
.ci__ph img {{ width:76px; height:76px; object-fit:contain; mix-blend-mode:multiply; }}
.ci__tag {{ position:absolute; left:6px; top:6px; padding:1px 6px; border-radius:5px; background:#1A2540; color:#FFFFFF; font-size:9.5px; font-weight:800; letter-spacing:.4px; }}
.ci__b {{ flex:1; min-width:0; display:flex; flex-direction:column; }}
.ci__br {{ font-size:11px; font-weight:600; color:{MUTED}; }}
.ci__t {{ margin-top:2px; font-size:14px; line-height:19px; font-weight:700; color:{INK}; }}
.sps {{ margin-top:6px; display:flex; flex-wrap:wrap; gap:5px; }}
.sp {{ height:22px; padding:0 7px; border-radius:6px; background:{BG2}; font-size:11px; font-weight:500; color:{INK3}; display:flex; align-items:center; }}
.ci__pr {{ margin-top:8px; display:flex; align-items:baseline; gap:4px; flex-wrap:wrap; }}
.ci__sp {{ font-size:16px; }}
.ci__per {{ font-size:11.5px; color:{INK3}; }}
.ci__each {{ margin-left:4px; font-size:11px; color:{MUTED}; }}
.ci__ft {{ padding:8px 10px; border-top:1px solid {LINE}; display:flex; align-items:center; gap:8px; }}
.qty {{ height:32px; border-radius:16px; border:1.5px solid {LINE}; display:flex; align-items:center; }}
.qty__b {{ width:32px; height:30px; display:flex; align-items:center; justify-content:center; }}
.qty__v {{ min-width:20px; text-align:center; font-size:14px; font-weight:700; color:{INK}; }}
.ci__u {{ flex:1; font-size:12px; color:{INK3}; }}
.ci__rm {{ display:flex; align-items:center; gap:5px; font-size:12.5px; font-weight:600; color:{RED}; }}

.note {{ margin:14px 16px 0; padding:12px 14px; border-radius:14px; background:{OR_SOFT}; display:flex; align-items:center; gap:10px; }}
.note__t {{ font-size:12.5px; line-height:17px; color:{INK2}; }}
.note__t b {{ color:{INK}; }}
.bill {{ margin:16px 16px 0; padding:14px; border-radius:18px; background:{BG2}; display:flex; flex-direction:column; gap:9px; }}
.kv {{ display:flex; justify-content:space-between; font-size:13px; color:{INK3}; }}
.kv b {{ color:{INK}; font-weight:600; }}
.kv--g b {{ color:{GREEN}; }}
.hr {{ height:1px; background:{LINE}; margin:2px 0; }}
.kv--t {{ font-family:'Manrope',sans-serif; font-weight:800; font-size:16px; color:{INK}; }}
.kv--t b {{ font-weight:800; }}
.more {{ margin:14px 16px 0; height:44px; border-radius:14px; border:1px dashed #FCD9BD; display:flex; align-items:center; justify-content:center; gap:6px; font-size:13px; font-weight:700; color:{OR}; }}
.spacer {{ height:120px; }}
.foot {{ position:absolute; left:0; right:0; bottom:0; padding:12px 16px 26px; background:#FFFFFF; border-top:1px solid {LINE}; display:flex; align-items:center; gap:14px; box-shadow:0 -6px 18px rgba(11,18,32,.06); }}
.foot__p {{ display:flex; flex-direction:column; }}
.foot__l {{ font-size:11.5px; color:{INK3}; }}
.foot__v {{ font-size:19px; line-height:24px; }}
.foot__btn {{ flex:1; height:50px; border-radius:16px; background:{OR}; color:#FFFFFF; font-size:15px; font-weight:700; display:flex; align-items:center; justify-content:center; gap:8px; }}

.empty {{ flex:1; padding:56px 28px 0; display:flex; flex-direction:column; align-items:center; text-align:center; }}
.empty__ic {{ width:96px; height:96px; border-radius:48px; background:{OR_SOFT}; display:flex; align-items:center; justify-content:center; }}
.empty__t {{ margin-top:18px; font-size:20px; }}
.empty__s {{ margin-top:6px; font-size:13px; line-height:19px; color:{INK3}; }}
.empty__btns {{ margin-top:22px; width:100%; display:flex; flex-direction:column; gap:10px; }}
.btn {{ height:48px; border-radius:14px; display:flex; align-items:center; justify-content:center; gap:8px; font-size:14px; font-weight:700; }}
.btn--p {{ background:{OR}; color:#FFFFFF; }}
.btn--o {{ border:1.5px solid {OR}; color:{OR}; }}
"""


def header(sub):
    return f"""  <div class="hdr">
    <div class="status"><span>9:41</span><span style="font-size:12px">●●● ▮</span></div>
    <div class="top"><div class="circ">{ic("back", 20, INK, 2)}</div>
      <div class="ttl"><div class="h ttl__h">Your cart</div><div class="ttl__s">{sub}</div></div></div>
  </div>"""


page = f"""<!doctype html><html><head><meta charset="utf-8">
<meta name="viewport" content="width=390">
<title>FixPapa App — Cart (rent)</title>
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&family=Manrope:wght@600;700;800&display=swap" rel="stylesheet">
<style>{CSS}</style></head><body>
<div class="screen">
{header(f"{len(CART)} items · {units} units")}
  <div class="grp"><div class="grp__ic">{ic("calendar", 16, OR, 2)}</div><div class="h grp__t">On rent</div><div class="grp__n">Monthly plans</div></div>
  <div class="list">{rows}</div>
  <div class="more">{ic("plus", 16, OR, 2.4)}Rent another device</div>
  <div class="note">{ic("truck", 20, OR, 2)}<div class="note__t"><b>Delivered &amp; set up</b> at the address you choose at checkout</div></div>
  <div class="bill">
    <div class="kv"><span>Rent per month ({units} units)</span><b>{inr(rent_total)}</b></div>
    <div class="kv kv--g"><span>Discount</span><b>- ₹0</b></div>
    <div class="hr"></div>
    <div class="kv kv--t"><span>Total</span><b>{inr(rent_total)}</b></div>
  </div>
  <div class="spacer"></div>
  <div class="foot">
    <div class="foot__p"><div class="foot__l">Total</div><div class="h foot__v">{inr(rent_total)}</div></div>
    <div class="foot__btn">Proceed to checkout {ic("arrow", 18, "#FFFFFF", 2.2)}</div>
  </div>
</div>
<div class="screen">
{header("No items yet")}
  <div class="empty">
    <div class="empty__ic">{ic("cart", 44, OR, 1.8)}</div>
    <div class="h empty__t">Your cart is empty</div>
    <div class="empty__s">Rent a laptop, desktop, printer or projector on a monthly plan — or shop products.</div>
    <div class="empty__btns"><div class="btn btn--p">{ic("calendar", 18, "#FFFFFF", 2)}Rent a device</div><div class="btn btn--o">{ic("bag", 18, OR, 2)}Shop products</div></div>
  </div>
</div>
</body></html>"""

open(OUT, "w").write(page)
print("wrote", OUT, len(page) // 1024, "KB")
