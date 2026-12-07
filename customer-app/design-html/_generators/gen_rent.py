"""Generate design-html/12-rent.html — Rent landing (all categories): orange header with live stats, 2x2 category
cards (photo, available count, "from ₹X/month"), how renting works, help card, repair / AMC links.
Same layout as lib/features/rental/rental_screen.dart.

Run: python3 -I gen_rent.py <generators dir> <out>
Figma-safe: inlined images, flexbox only, no pseudo elements / sticky / line-clamp.
"""
import json
import re
import sys

sys.path.insert(0, sys.argv[1])
from figma_safe import img  # noqa: E402

SP, OUT = sys.argv[1], sys.argv[2]
APP = "/home/sharasti/theme/customer-app/"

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


# same list as _rentCats in rental_screen.dart: (id, label, photo); stats from product/rental/all-product-filters
CATS = [("laptop", "Laptops", "rent-laptop.jpg"), ("desktop", "Desktops", "rent-desktop.jpg"),
        ("printer", "Printers", "rent-printer.jpg"), ("projector", "Projectors", "rent-projector.jpg")]
stats = {}
for k, _, _ in CATS:
    f = json.load(open(f"{SP}/rent_filters_{k}.json"))["data"]
    stats[k] = (sum(b["product_count"] for b in f["brand"] if isinstance(b, dict)), f["price"]["lowest"])
total = sum(c for c, _ in stats.values())
lowest = min(p for _, p in stats.values())


def cat_card(k, label, photo):
    n, low = stats[k]
    return (f'<div class="cc"><div class="cc__ph"><img src="{img(APP + "assets/images/" + photo, 380)}" alt="">'
            f'<div class="cc__n">{n} available</div></div>'
            f'<div class="cc__b"><div><div class="h cc__t">{label}</div><div class="cc__p">From <b>{inr(round(low))}</b>/month</div></div>'
            f'<div class="cc__go">{ic("right", 15, OR, 2.4)}</div></div></div>')


cards = "".join(cat_card(*c) for c in CATS)
STEPS = [("search", "Pick a device", "Choose specs &amp; brand"), ("cart", "Add to cart", "Pay month by month"),
         ("truck", "Delivered &amp; set up", "At home or office")]
steps = "".join(f'<div class="st"><div class="st__ic">{ic(i, 20, OR, 2)}<div class="st__n">{n + 1}</div></div>'
                f'<div class="st__t">{t}</div><div class="st__s">{s}</div></div>' for n, (i, t, s) in enumerate(STEPS))
stat_chips = "".join(f'<div class="sc"><div class="h sc__v">{v}</div><div class="sc__l">{l}</div></div>'
                     for v, l in ((str(total), "devices"), ("4", "categories"), (inr(lowest), "lowest / month")))

page = f"""<!doctype html><html><head><meta charset="utf-8">
<meta name="viewport" content="width=390">
<title>FixPapa App — Rent a device</title>
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&family=Manrope:wght@600;700;800&display=swap" rel="stylesheet">
<style>
* {{ margin:0; padding:0; box-sizing:border-box; }}
body {{ background:#E5E7EB; font-family:'Inter',sans-serif; color:{INK2}; -webkit-font-smoothing:antialiased; display:flex; justify-content:center; padding:24px 0; }}
.screen {{ width:390px; background:#FFFFFF; display:flex; flex-direction:column; overflow:hidden; }}
.h {{ font-family:'Manrope',sans-serif; font-weight:800; color:{INK}; }}

.hdr {{ background:linear-gradient(135deg,{OR} 0%,#FF8A1F 100%); display:flex; flex-direction:column; padding-bottom:18px; }}
.status {{ height:44px; padding:0 24px; display:flex; align-items:center; justify-content:space-between; font-weight:600; font-size:15px; color:#FFFFFF; }}
.top {{ padding:6px 16px 0; display:flex; align-items:center; gap:12px; }}
.circ {{ width:40px; height:40px; border-radius:20px; background:#FFFFFF; display:flex; align-items:center; justify-content:center; box-shadow:0 3px 10px rgba(122,46,0,.12); position:relative; flex-shrink:0; }}
.circ__n {{ position:absolute; right:-2px; top:-2px; min-width:18px; height:18px; padding:0 4px; border-radius:9px; background:{INK}; border:1.5px solid #FFFFFF; color:#FFFFFF; font-size:10px; font-weight:700; display:flex; align-items:center; justify-content:center; }}
.ttl {{ flex:1; min-width:0; display:flex; flex-direction:column; }}
.ttl__h {{ font-size:22px; line-height:27px; color:#FFFFFF; }}
.ttl__s {{ font-size:12.5px; font-weight:500; color:rgba(255,255,255,.88); }}
.scs {{ margin:16px 16px 0; display:flex; gap:8px; }}
.sc {{ flex:1; padding:10px 8px; border-radius:14px; background:rgba(255,255,255,.18); border:1px solid rgba(255,255,255,.35); display:flex; flex-direction:column; align-items:center; gap:1px; }}
.sc__v {{ font-size:17px; line-height:22px; color:#FFFFFF; }}
.sc__l {{ font-size:11px; font-weight:500; color:rgba(255,255,255,.9); }}

.sec {{ padding:20px 16px 0; }}
.sec__t {{ font-size:18px; line-height:24px; }}
.sec__s {{ margin-top:2px; font-size:12.5px; color:{INK3}; }}
.ccs {{ padding:14px 16px 0; display:flex; flex-wrap:wrap; gap:12px; }}
.cc {{ width:173px; border-radius:18px; overflow:hidden; background:#FFFFFF; border:1px solid {LINE}; box-shadow:0 5px 14px rgba(11,18,32,.05); display:flex; flex-direction:column; }}
.cc__ph {{ height:112px; position:relative; }}
.cc__ph img {{ width:173px; height:112px; object-fit:cover; }}
.cc__n {{ position:absolute; left:8px; top:8px; padding:3px 8px; border-radius:8px; background:#FFFFFF; color:{INK}; font-size:10.5px; font-weight:700; }}
.cc__b {{ padding:10px 10px 12px 12px; display:flex; align-items:center; justify-content:space-between; gap:6px; }}
.cc__t {{ font-size:15px; line-height:20px; }}
.cc__p {{ margin-top:1px; font-size:11.5px; color:{INK3}; white-space:nowrap; }}
.cc__p b {{ color:{OR}; font-weight:700; }}
.cc__go {{ width:30px; height:30px; border-radius:15px; background:{OR_SOFT}; display:flex; align-items:center; justify-content:center; flex-shrink:0; }}

.how {{ margin:14px 16px 0; padding:16px 10px; border-radius:18px; background:{OR_SOFT}; display:flex; }}
.st {{ flex:1; display:flex; flex-direction:column; align-items:center; text-align:center; }}
.st__ic {{ width:46px; height:46px; border-radius:23px; background:#FFFFFF; display:flex; align-items:center; justify-content:center; position:relative; }}
.st__n {{ position:absolute; right:-3px; top:-3px; width:18px; height:18px; border-radius:9px; background:{OR}; color:#FFFFFF; font-size:10px; font-weight:800; display:flex; align-items:center; justify-content:center; }}
.st__t {{ margin-top:8px; font-size:12.5px; font-weight:700; color:{INK}; }}
.st__s {{ margin-top:2px; font-size:11px; color:{INK3}; }}

.help {{ margin:20px 16px 0; padding:14px; border-radius:18px; background:{INK}; display:flex; align-items:center; gap:12px; }}
.help__ic {{ width:44px; height:44px; border-radius:22px; background:#1A2540; display:flex; align-items:center; justify-content:center; flex-shrink:0; }}
.help__t {{ flex:1; display:flex; flex-direction:column; gap:3px; }}
.help__h {{ font-family:'Manrope',sans-serif; font-weight:800; font-size:14px; color:#FFFFFF; }}
.help__s {{ font-size:12px; color:#94A3B8; }}
.help__go {{ width:34px; height:34px; border-radius:17px; background:{OR}; display:flex; align-items:center; justify-content:center; flex-shrink:0; }}
.lks {{ margin:12px 16px 24px; display:flex; gap:10px; }}
.lk {{ flex:1; padding:12px; border-radius:16px; border:1px solid {LINE}; display:flex; align-items:center; gap:10px; }}
.lk__ic {{ width:36px; height:36px; border-radius:12px; background:{OR_SOFT}; display:flex; align-items:center; justify-content:center; flex-shrink:0; }}
.lk__t {{ flex:1; display:flex; flex-direction:column; }}
.lk__h {{ font-size:13px; font-weight:700; color:{INK}; }}
.lk__s {{ font-size:11px; color:{INK3}; }}
</style></head><body>
<div class="screen">
  <div class="hdr">
    <div class="status"><span>9:41</span><span style="font-size:12px">●●● ▮</span></div>
    <div class="top">
      <div class="circ">{ic("back", 20, INK, 2)}</div>
      <div class="ttl"><div class="h ttl__h">Rent a device</div><div class="ttl__s">Monthly plans for home &amp; office</div></div>
      <div class="circ">{ic("cart", 20, INK, 1.9)}<div class="circ__n">1</div></div>
    </div>
    <div class="scs">{stat_chips}</div>
  </div>

  <div class="sec"><div class="h sec__t">Choose a category</div><div class="sec__s">Tap to see every model and price</div></div>
  <div class="ccs">{cards}</div>

  <div class="sec"><div class="h sec__t">How renting works</div></div>
  <div class="how">{steps}</div>

  <div class="help">
    <div class="help__ic">{ic("headset", 22, OR, 1.8)}</div>
    <div class="help__t"><div class="help__h">Need more units or another model?</div><div class="help__s">Tell us what you need — we'll arrange it</div></div>
    <div class="help__go">{ic("arrow", 16, "#FFFFFF", 2.2)}</div>
  </div>
  <div class="lks">
    <div class="lk"><div class="lk__ic">{ic("wrench", 18, OR, 1.9)}</div><div class="lk__t"><div class="lk__h">Book a repair</div><div class="lk__s">Engineer visit</div></div></div>
    <div class="lk"><div class="lk__ic">{ic("shield", 18, OR, 1.9)}</div><div class="lk__t"><div class="lk__h">AMC plans</div><div class="lk__s">Cover all devices</div></div></div>
  </div>
</div>
</body></html>"""

open(OUT, "w").write(page)
print("wrote", OUT, len(page) // 1024, "KB")
