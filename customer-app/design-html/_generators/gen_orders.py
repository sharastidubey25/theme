"""Generate design-html/21-orders.html — My orders (MINIMAL): orange header (back, title, counts),
white underline status tabs with counts, orders as clean white cards
(dot + status · date, photo + first item / +N more / #number, divider, total + View order).
SAMPLE orders (the screen needs a login); product photos from refurb_list.json.
Same layout as lib/features/account/orders_screen.dart.

Run: python3 -I gen_orders.py <generators dir> <out>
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
OR, OR2, LINE, LINE2, BG2 = "#FF6A00", "#FF8A1F", "#EEF0F4", "#D5DBE5", "#F6F7F9"
GREEN, RED, AMBER = "#16A34A", "#DC2626", "#D97706"

P = dict(re.findall(r"^  '(\w+)': '(.*)',$", open(APP + "lib/shared/widgets/app_icons_data.dart").read(), re.M))


def ic(name, size=20, color=INK2, sw=1.8, fill="none"):
    return (f'<svg width="{size}" height="{size}" viewBox="0 0 24 24" fill="{fill}" stroke="{color}" '
            f'stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round">{P[name]}</svg>')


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


items = json.load(open(f"{SP}/refurb_list.json"))["data"]["items"]


def photo(i):
    g = [x for x in items[i].get("product_gallery") or [] if not x.lower().endswith(".avif")]
    return img(CDN + "product_gallery/" + quote(g[0] if g else "default_image.png"), 120)


def short(i):
    n = re.sub(r"\(\s*Refurbished\s*\)", "", items[i]["product_name"], flags=re.I).strip().strip('"')
    return re.split(r"\s*\|\s*|\s+/\s*|\s*/\s+", n)[0]


# same as orderTone() in orders_screen.dart
def tone(s):
    if s in ("cancelled",):
        return RED
    if s in ("delivered", "refunded", "completed", "exchanged"):
        return GREEN
    if "requested" in s or "initiated" in s or s == "returned":
        return AMBER
    return OR


LABEL = {"pending": "Order pending", "accepted": "Order accepted", "cancelledrequested": "Cancellation requested", "initiated": "Order initiated"}
# (photo index or icon, extra items, number, date, status, total)
ORDERS = [(15, 1, "FPO-2612-0418", "06 Dec", "accepted", 62480),
          (17, 0, "FPO-2612-0402", "04 Dec", "pending", 38990),
          ("shield", 0, "FPO-2611-0377", "28 Nov", "initiated", 4999),
          (16, 0, "FPO-2611-0351", "21 Nov", "cancelledrequested", 54200)]
NAMES = {"shield": "AMC plan · 2 devices"}


def card(o):  # same as _OrderCard in orders_screen.dart
    src, more, num, d, st, tot = o
    tile = (f'<img src="{photo(src)}" alt="">' if isinstance(src, int) else ic(src, 26, INK3, 1.8))
    name = short(src) if isinstance(src, int) else NAMES[src]
    return (f'<div class="c"><div class="c__top"><span class="dot" style="background:{tone(st)}"></span><span class="c__st">{LABEL[st]}</span><span class="c__d">{d}</span></div>'
            f'<div class="c__mid"><div class="ph">{tile}</div><div class="c__b"><div class="c__t">{e(name)}</div>'
            + (f'<div class="c__s">+{more} more item{"s" if more > 1 else ""}</div>' if more else "")
            + f'<div class="c__s">#{num}</div></div></div>'
            f'<div class="c__bot"><span class="c__p">{inr(tot)}</span><span class="c__l">View order ›</span></div></div>')


TABS = [("Pending", 4, True), ("In progress", 2, False), ("Completed", 11, False), ("Cancelled", 1, False), ("Returned", 0, False)]
tabs = "".join(f'<div class="tab{" tab--on" if on else ""}">{l}<span class="tab__n">{n}</span></div>' for l, n, on in TABS)
cards = "".join(card(o) for o in ORDERS)

page = f"""<!doctype html><html><head><meta charset="utf-8">
<meta name="viewport" content="width=390">
<title>FixPapa App — My orders</title>
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&family=Manrope:wght@600;700;800&display=swap" rel="stylesheet">
<style>
* {{ margin:0; padding:0; box-sizing:border-box; }}
body {{ background:#E5E7EB; font-family:'Inter',sans-serif; color:{INK2}; -webkit-font-smoothing:antialiased; display:flex; justify-content:center; padding:24px 0; }}
.screen {{ width:390px; height:844px; background:{BG2}; display:flex; flex-direction:column; overflow:hidden; }}
.h {{ font-family:'Manrope',sans-serif; font-weight:800; color:{INK}; }}
.hdr {{ flex-shrink:0; background:linear-gradient(135deg,{OR} 0%,{OR2} 100%); padding-bottom:18px; display:flex; flex-direction:column; }}
.status {{ height:44px; padding:0 24px; display:flex; align-items:center; justify-content:space-between; font-weight:600; font-size:15px; color:#FFFFFF; }}
.top {{ padding:6px 16px 0; display:flex; align-items:center; gap:12px; }}
.circ {{ width:40px; height:40px; border-radius:20px; background:#FFFFFF; display:flex; align-items:center; justify-content:center; flex-shrink:0; }}
.ttl {{ flex:1; display:flex; flex-direction:column; }}
.ttl__h {{ font-size:22px; line-height:27px; color:#FFFFFF; }}
.ttl__s {{ font-size:12.5px; color:rgba(255,255,255,.88); }}
.tabs {{ flex-shrink:0; background:#FFFFFF; border-bottom:1px solid {LINE}; padding:0 8px; display:flex; overflow:hidden; }}
.tab {{ height:46px; padding:0 10px; border-bottom:2.5px solid transparent; color:{INK3}; font-size:13px; font-weight:600; display:flex; align-items:center; gap:5px; white-space:nowrap; }}
.tab__n {{ font-size:11.5px; color:{MUTED}; font-weight:600; }}
.tab--on {{ color:{OR}; font-weight:700; border-bottom-color:{OR}; }}
.tab--on .tab__n {{ color:{OR}; }}
.list {{ padding:12px 16px 0; display:flex; flex-direction:column; gap:12px; }}
.c {{ background:#FFFFFF; border:1px solid {LINE}; border-radius:16px; display:flex; flex-direction:column; }}
.c__top {{ padding:12px 14px 0; display:flex; align-items:center; gap:7px; }}
.dot {{ width:7px; height:7px; border-radius:4px; flex-shrink:0; }}
.c__st {{ flex:1; font-size:12.5px; font-weight:600; color:{INK2}; }}
.c__d {{ font-size:12px; color:{MUTED}; }}
.c__mid {{ padding:12px 14px 14px; display:flex; align-items:center; gap:14px; }}
.ph {{ width:64px; height:64px; border-radius:12px; background:{BG2}; display:flex; align-items:center; justify-content:center; flex-shrink:0; }}
.ph img {{ width:52px; height:52px; object-fit:contain; mix-blend-mode:multiply; }}
.c__b {{ flex:1; min-width:0; display:flex; flex-direction:column; gap:3px; }}
.c__t {{ font-size:14.5px; font-weight:600; color:{INK}; white-space:nowrap; overflow:hidden; text-overflow:ellipsis; }}
.c__s {{ font-size:12px; color:{MUTED}; }}
.c__bot {{ margin:0 14px; padding:11px 0 12px; border-top:1px solid {LINE}; display:flex; align-items:center; }}
.c__p {{ flex:1; font-family:'Manrope',sans-serif; font-weight:800; font-size:15.5px; color:{INK}; }}
.c__l {{ font-size:13px; font-weight:700; color:{OR}; }}
.help {{ margin:16px 16px 0; padding:14px; border-radius:16px; background:#FFFFFF; border:1px solid {LINE}; display:flex; align-items:center; gap:10px; }}
.help__b {{ flex:1; display:flex; flex-direction:column; }}
.help__t {{ font-size:14px; font-weight:600; color:{INK}; }}
.help__s {{ font-size:12.5px; color:{MUTED}; }}
.help__l {{ font-size:13px; font-weight:700; color:{OR}; }}
</style></head><body>
<div class="screen">
  <div class="hdr">
    <div class="status"><span>9:41</span><span style="font-size:12px">●●● ▮</span></div>
    <div class="top">
      <div class="circ">{ic("back", 20, INK, 2)}</div>
      <div class="ttl"><div class="h ttl__h">My orders</div><div class="ttl__s">Purchases, rentals &amp; AMC plans</div></div>
    </div>
  </div>
  <div class="tabs">{tabs}</div>
  <div class="list">{cards}</div>
  <div class="help"><div class="help__b"><div class="help__t">Problem with an order?</div><div class="help__s">Returns, refunds or delivery</div></div><div class="help__l">Chat with support ›</div></div>
</div>
</body></html>"""

open(OUT, "w").write(page)
print("wrote", OUT, len(page) // 1024, "KB")
