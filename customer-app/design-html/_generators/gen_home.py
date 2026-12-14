"""Generate design-html/01-home.html — orange header + ad banner, device row, 3-column category grids, deal of the day.
Same layout as lib/features/home/home_screen.dart.

Run: python3 -I gen_home.py <generators dir> <out>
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
CDN = "https://cdn.fixpapa.com/"
e = html.escape

# Website palette (lib/core/theme/app_colors.dart)
INK, INK2, INK3, MUTED = "#0B1220", "#1E293B", "#475569", "#94A3B8"
OR, OR_SOFT, LINE, BG2 = "#FF6A00", "#FFF4EC", "#EEF0F4", "#F6F7F9"
GREEN, GREEN_SOFT = "#16A34A", "#DCFCE7"


def load(name):
    d = json.load(open(f"{SP}/{name}.json"))["data"]
    return d["items"] if isinstance(d, dict) else d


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


P = {
    "pin": '<path d="M12 21s-6.5-5.6-6.5-11a6.5 6.5 0 0 1 13 0c0 5.4-6.5 11-6.5 11z"/><circle cx="12" cy="10" r="2.3"/>',
    "down": '<path d="M7 10l5 5 5-5"/>',
    "bell": '<path d="M6 16V11a6 6 0 0 1 12 0v5l1.5 2h-15z"/><path d="M10 20.5a2 2 0 0 0 4 0"/>',
    "cart": '<path d="M3 4h2l2.2 10.5h10.3L19.5 8H8"/><circle cx="9" cy="19" r="1.4"/><circle cx="17" cy="19" r="1.4"/>',
    "search": '<circle cx="11" cy="11" r="7"/><path d="M20 20l-3.5-3.5"/>',
    "mic": '<rect x="9" y="3" width="6" height="11" rx="3"/><path d="M5.5 11a6.5 6.5 0 0 0 13 0M12 17.5V21"/>',
    "right": '<path d="M9 6l6 6-6 6"/>',
    "arrow": '<path d="M5 12h14M13 6l6 6-6 6"/>',
    "shield": '<path d="M12 3l8 3v6c0 5-3.5 8-8 9-4.5-1-8-4-8-9V6z"/><path d="M8.5 12l2.5 2.5 4.5-5"/>',
    "user": '<circle cx="12" cy="8" r="3.6"/><path d="M5 20a7 7 0 0 1 14 0"/>',
    "clock": '<circle cx="12" cy="12" r="8.5"/><path d="M12 7.5V12l3 2"/>',
    "star": '<path d="M12 3.8l2.5 5.1 5.6.8-4 3.9 1 5.6-5.1-2.7-5 2.7 1-5.6-4.1-3.9 5.6-.8z"/>',
    "home": '<path d="M4 11l8-6.5 8 6.5V20h-5v-5.5H9V20H4z"/>',
    "wrench": '<path d="M14.7 6.3a4 4 0 0 0-5.4 5.4L3.5 17.5l3 3 5.8-5.8a4 4 0 0 0 5.4-5.4l-2.5 2.5-2.4-.6-.6-2.4z"/>',
    "bag": '<path d="M6 8h12l-1 12H7L6 8z"/><path d="M9 8a3 3 0 0 1 6 0"/>',
    "recycle": '<path d="M7 19H4.8a1.8 1.8 0 0 1-1.6-2.7L7.2 9.5"/><path d="M11 19h8.2a1.8 1.8 0 0 0 1.6-2.7l-1.2-2.1"/><path d="M14 16l-3 3 3 3"/><path d="M8.3 13.6L7.2 9.5 3.1 10.6"/><path d="M9.3 5.8l1.1-1.9a1.8 1.8 0 0 1 3.1 0l3.9 6.8"/><path d="M13.4 9.6l4.1 1.1 1.1-4.1"/>',
    "headset": '<path d="M4 14v-2a8 8 0 0 1 16 0v2"/><rect x="3.5" y="13" width="4" height="6" rx="1.5"/><rect x="16.5" y="13" width="4" height="6" rx="1.5"/><path d="M18.5 19c0 1.2-1.5 2-4 2h-1.5"/>',
    "doc": '<path d="M7 3h7l4 4v14H7z"/><path d="M14 3v4h4M10 12h5M10 16h5"/>',
    "laptop": '<rect x="5" y="5" width="14" height="10" rx="1.5"/><path d="M3 18.5h18"/>',
    "desktop": '<rect x="3.5" y="4" width="17" height="11.5" rx="1.5"/><path d="M9 20h6M12 15.5V20"/>',
    "printer": '<path d="M7 9V4h10v5"/><rect x="3.5" y="9" width="17" height="7.5" rx="1.5"/><path d="M7 14h10v6H7z"/>',
    "cctv": '<path d="M3.5 8.5l13-3.5 1.6 5.8-13 3.5z"/><path d="M18 8l3-.8M8 13.5l1 3.5H4.5M4.5 14v6"/>',
    "server": '<rect x="4.5" y="3.5" width="15" height="7" rx="1.5"/><rect x="4.5" y="13.5" width="15" height="7" rx="1.5"/><path d="M8 7h.01M8 17h.01M12 7h4M12 17h4"/>',
    "wallet": '<path d="M4 7.5A2.5 2.5 0 0 1 6.5 5H18v3"/><rect x="4" y="8" width="16.5" height="11" rx="2.5"/><path d="M16.5 13.5h.01"/>',
    "phone": '<rect x="7" y="2.5" width="10" height="19" rx="2.5"/><path d="M11 18.5h2"/>',
    "bolt": '<path d="M13 2.5L5 13.5h6l-1 8 8-11h-6z"/>',
    "heart": '<path d="M12 20s-7-4.4-7-10a4 4 0 0 1 7-2.6A4 4 0 0 1 19 10c0 5.6-7 10-7 10z"/>',
}


def ic(name, size=20, color=INK2, sw=1.8, fill="none"):
    return (f'<svg width="{size}" height="{size}" viewBox="0 0 24 24" fill="{fill}" stroke="{color}" '
            f'stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round">{P[name]}</svg>')


# ---------- data ----------
svc = load("svc")[:8]
refurb = load("p_refurbished")[:4]
new = load("p_new")[:4]


def pimg(p, w=300):
    g = [x for x in p.get("product_gallery") or [] if not x.lower().endswith(".avif")]
    return img(CDN + "product_gallery/" + quote(g[0] if g else "default_image.png"), w)


SHORT = {"CCTV Repair": "CCTV", "Desktop Repair": "Desktop", "Laptop Repair": "Laptop",
         "Printer Repair": "Printer", "Server Repair": "Server"}
MEDIA = "/home/sharasti/theme/set-5/assets/media/"
tiles = "".join(
    f'<div class="tile"><div class="tile__ph"><img src="{img(src, 240)}" alt=""></div><div class="tile__t">{t}</div></div>'
    for src, t in (("photo-laptops.jpg", "Laptop"), ("photo-desktop.jpg", "Desktop"), ("photo-printer.jpg", "Printer"),
                   ("photo-cctv.jpg", "CCTV camera"), ("photo-tech.jpg", "Server"), ("photo-projector.jpg", "Projector")))


HELP = [("repair", "Book a Repair"), ("refurbished", "Refurbished"), ("health", "Device Health"), ("amc", "AMC &amp; Inventory"),
        ("ewaste", "E-Waste Recycling"), ("support", "Technical Support"), ("warranty", "Check Your Warranty"), ("it", "IT Services"),
        ("centers", "Find Service Centers"), ("rental", "Rental"), ("openbox", "Open Box Deals"), ("newproduct", "New Product")]
HELP_DIR = "/home/sharasti/theme/customer-app/assets/images/help/"
help_tiles = "".join(f'<div class="hp"><div class="hp__ph"><img src="{img(HELP_DIR + k + ".jpg", 160)}" alt=""></div><div class="hp__t">{t}</div></div>' for k, t in HELP)


SERVICES = [("repair", "Book a Repair", "2 hrs"), ("health", "Device Health Check", None), ("support", "Technical Support", "Instant"),
            ("amc", "AMC &amp; Inventory", None), ("newproduct", "New Products", None), ("ewaste", "E-Waste Recycling", "Free pickup")]
SHOP = [("refurbished", "Certified Refurbished", None), ("newproduct", "New Products", None), ("openbox", "Open Box Deals", "New"),
        ("rental", "Rent a Device", None), ("warranty", "Check Warranty", None), ("centers", "Service Centres", None)]


def cat_grid(items):
    out = ""
    for k, t, badge in items:
        b = f'<div class="cat__b{" cat__b--new" if badge == "New" else ""}">{badge}</div>' if badge else ""
        out += (f'<div class="cat"><div class="cat__box"><div class="cat__ph"><img src="{img(HELP_DIR + k + ".jpg", 220)}" alt=""></div>{b}</div>'
                f'<div class="cat__t">{t}</div></div>')
    return out


# "Deal of the day" — same as _DealOfDay in lib/features/home/home_screen.dart: product/all-products?type=deal_of_the_day;
# when none are set, the biggest-discount refurbished products in stock. Hero card (first) + rail (rest), countdown to midnight.
def _avail(p):
    return int(p.get("stock") or 0) - int(p.get("reserve_stock") or 0)


def _pct(p):
    sp, mrp = p["selling_price"], p["cost_price"]
    return round((1 - sp / mrp) * 100) if mrp and mrp > sp else 0


def _dnm(p, n=46):
    s = re.sub(r"\(\s*Refurbished\s*\)", "", p["product_name"], flags=re.I).strip().strip('"')
    return s if len(s) < n else s[:n - 2].rstrip() + "…"


_dl = [p for p in json.load(open(f"{SP}/refurb_list.json"))["data"]["items"] if _avail(p) > 0]
deals = sorted(_dl, key=_pct, reverse=True)[:6]
_h = deals[0]
_left = _avail(_h)
deal_hero = (f'<div class="dl"><div class="dl__glow"></div><div class="dl__b">'
             f'<div class="dl__tags"><div class="dl__off">-{_pct(_h)}%</div><div class="dl__br">{e(_h.get("brand_name") or "")}</div></div>'
             f'<div class="dl__name">{e(_dnm(_h, 52))}</div>'
             f'<div class="dl__price"><span class="dl__sp">{inr(_h["selling_price"])}</span><span class="dl__mrp">{inr(_h["cost_price"])}</span></div>'
             f'<div class="dl__left">Hurry, only {_left} left</div>'
             f'<div class="dl__bar"><div class="dl__fill" style="width:{max(12, round(100 * (1 - _left / max(int(_h["stock"]), 1))))}%"></div></div>'
             f'<div class="dl__btn">Grab deal {ic("arrow", 14, "#FFFFFF", 2.4)}</div></div>'
             f'<div class="dl__ph"><img src="{pimg(_h)}" alt=""></div></div>')


def deal_card(p):
    a = _avail(p)
    return (f'<div class="dc"><div class="dc__ph"><img src="{pimg(p)}" alt=""><div class="dc__off">-{_pct(p)}%</div></div>'
            f'<div class="dc__name">{e(_dnm(p))}</div>'
            f'<div class="dc__price"><span class="pc__sp">{inr(p["selling_price"])}</span><span class="pc__mrp">{inr(p["cost_price"])}</span></div>'
            + (f'<div class="dc__left">Only {a} left</div>' if a <= 5 else "") + '</div>')


deal_cards = "".join(deal_card(p) for p in deals[1:])
countdown = "".join(f'<div class="cd__n">{n}</div>' + ('<div class="cd__c">:</div>' if i < 2 else "") for i, n in enumerate(("08", "12", "45")))


# "What needs fixing?" round device tiles — same as _Devices in home_screen.dart (live categories, first ones shown)
DEV_DIR = "/home/sharasti/theme/customer-app/assets/images/devices/"
DEVICES = [("laptop", "Laptop"), ("desktop", "Desktop"), ("printer", "Printer"), ("cctv", "CCTV"), ("apple", "Apple"), ("monitor", "Monitor")]
dev_tiles = "".join(
    f'<div class="dev"><div class="dev__c"><img src="data:image/svg+xml;base64,{base64.b64encode(open(DEV_DIR + k + ".svg", "rb").read()).decode()}" width="46" height="35" alt=""></div>'
    f'<div class="dev__t">{n}</div></div>' for k, n in DEVICES)


def card(p):
    sp, mrp = p["selling_price"], p["cost_price"]
    off = round((1 - sp / mrp) * 100) if mrp and mrp > sp else 0
    badge = f'<div class="pc__off">{off}% off</div>' if off else ""
    strike = f'<span class="pc__mrp">{inr(mrp)}</span>' if off else ""
    import re
    name = re.sub(r"\(\s*Refurbished\s*\)", "", p["product_name"], flags=re.I).strip()
    name = name if len(name) < 40 else name[:38].rstrip() + "…"
    return (f'<div class="pc"><div class="pc__img"><img src="{pimg(p)}" alt="">{badge}</div>'
            f'<div class="pc__brand">{e(p.get("brand_name") or "")}</div>'
            f'<div class="pc__name">{e(name)}</div>'
            f'<div class="pc__price"><span class="pc__sp">{inr(sp)}</span>{strike}</div></div>')


refurb_cards = "".join(card(p) for p in refurb)
new_cards = "".join(card(p) for p in new)
# "How a repair works" + "Brands we repair" — same content as _HowItWorks / _BrandsWeRepair in home_screen.dart
import base64  # noqa: E402
HOW = [("Book in a minute", "Device, brand &amp; problem"),
       ("Engineer visits", "In your 2-hour slot"),
       ("Pay after the visit", "Once your device is checked")]
how_rows = "".join(
    f'<div class="hw"><div class="hw__n">{n + 1}</div><div><div class="hw__t">{t}</div><div class="hw__s">{d}</div></div></div>'
    for n, (t, d) in enumerate(HOW))
ENGINEER = img("/home/sharasti/theme/customer-app/assets/images/steps/engineer.jpg", 240)
BRANDS = ["dell", "hp", "lenovo", "apple", "asus", "acer", "epson", "brother"]
BR_DIR = "/home/sharasti/theme/customer-app/assets/images/brands/"
BRAND_NAMES = {"dell": "Dell", "hp": "HP", "lenovo": "Lenovo", "apple": "Apple", "asus": "ASUS", "acer": "Acer", "epson": "Epson", "brother": "Brother"}
brand_tiles = "".join(
    f'<div class="dev"><div class="dev__c"><img class="dev__logo" src="data:image/svg+xml;base64,{base64.b64encode(open(BR_DIR + b + ".svg", "rb").read()).decode()}" alt=""></div>'
    f'<div class="dev__t">{BRAND_NAMES[b]}</div></div>' for b in BRANDS)
# "Rent a device" — one row of 4 photo tiles, same as _RentGrid / _rentCards in lib/features/home/home_screen.dart (categories of lib/features/rental/rental_screen.dart)
RENT = [("rent-laptop.jpg", "Laptop"), ("rent-desktop.jpg", "Desktop"), ("rent-printer.jpg", "Printer"), ("rent-projector.jpg", "Projector")]
rent_cards = "".join(
    f'<div class="rt"><div class="rt__ph"><img src="{img("/home/sharasti/theme/customer-app/assets/images/" + f, 200)}" alt=""></div>'
    f'<div class="rt__t">{t}</div></div>' for f, t in RENT)


# Header ad banner slides — same list as _promos in lib/features/home/home_screen.dart
PROMOS = [("Laptop repair at home", "Get 20% off on<br>your first repair", "Book now", "repair"),
          ("Certified refurbished", "Laptops up to<br>86% off", "Shop now", "refurbished"),
          ("AMC for offices", "All your devices,<br>one yearly plan", "Explore", "amc")]


def promo_html(i):
    e_, h_, cta, pic = PROMOS[i]
    src = img("banners/" + pic + ".jpg", 300)
    return (f'    <div class="promo">\n      <div class="promo__card"><img src="{src}" alt=""></div>\n'
            f'      <div class="promo__txt">\n        <div class="promo__e">{e_}</div>\n        <div class="h promo__h">{h_}</div>\n'
            f'        <div class="promo__go">{cta} {ic("arrow", 17, "#FFFFFF", 2.2)}</div>\n      </div>\n    </div>\n')


def dots(i):
    return "".join('<i class="on"></i>' if k == i else "<i></i>" for k in range(len(PROMOS)))


def header(i):
    return f"""  <div class="hdr">
    <div class="status"><span>9:41</span><span style="font-size:12px">●●● ▮</span></div>
    <div class="top">
      <div class="loc">
        <div class="loc__a">Engineer in 2 hrs</div>
        <div class="loc__b"><span style="overflow:hidden;text-overflow:ellipsis">17B, Kumawat Colony - Jaipur</span>{ic("down", 15, "rgba(255,255,255,.85)", 2.2)}</div>
      </div>
      <div class="wal"><div class="circ">{ic("wallet", 21, OR, 2)}</div><div class="wal__amt">₹0</div></div>
      <div class="cartb"><div class="circ">{ic("cart", 21, INK, 2)}</div><div class="cartb__n">2</div></div>
      <div class="circ">{ic("user", 22, INK, 2)}</div>
    </div>
    <div class="search">{ic("search", 20, INK3, 2)}<span>Search for a repair or service</span>{ic("mic", 19, INK3)}</div>
{promo_html(i)}    <div class="dots">{dots(i)}</div>
  </div>
"""


# No internet: sections that could not load show one quiet line — same as _LoadFailed in home_screen.dart
_INFO = '<circle cx="12" cy="12" r="9"/><path d="M12 11v5M12 8h.01"/>'
fail = (f'<div class="lf"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="{INK3}" stroke-width="1.8" stroke-linecap="round" '
        f'stroke-linejoin="round">{_INFO}</svg><span class="lf__t">Could not load. Check your internet.</span><span class="lf__a">Try again</span></div>')


def offline_frame():
    sec = lambda t, s="": (f'<div class="sec" style="margin-top:20px; padding:0 16px"><div class="sec__hd"><div><div class="h sec__t">{t}</div>'
                           + (f'<div class="sec__s">{s}</div>' if s else "") + '</div><div class="sec__all">See all</div></div></div>')
    return (f'<div class="screen">{header(0)}{sec("What needs fixing?")}{fail}'
            f'<div class="sec" style="margin-top:22px; padding:0 16px"><div class="sec__hd"><div class="h sec__t">Services</div></div></div>'
            f'<div class="cats">{cat_grid(SERVICES)}</div>{sec("New products", "Fresh arrivals")}{fail}<div style="height:24px"></div></div>')


extra_banners = "".join(f'<div class="screen">{header(i)}</div>\n' for i in (1, 2))



page = f"""<!doctype html><html><head><meta charset="utf-8">
<meta name="viewport" content="width=390">
<title>FixPapa App — Home</title>
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&family=Manrope:wght@600;700;800&display=swap" rel="stylesheet">
<style>
* {{ margin:0; padding:0; box-sizing:border-box; }}
body {{ background:#E5E7EB; font-family:'Inter',sans-serif; color:{INK2}; -webkit-font-smoothing:antialiased; display:flex; justify-content:center; align-items:flex-start; gap:40px; padding:24px 0; }}
.screen {{ width:390px; background:#FFFFFF; display:flex; flex-direction:column; position:relative; overflow:hidden; }}
.h {{ font-family:'Manrope',sans-serif; font-weight:800; color:{INK}; }}

.hdr {{ background:linear-gradient(90deg,{OR} 0%,#FF8A1F 100%); display:flex; flex-direction:column; }}
.status {{ height:44px; padding:0 24px; display:flex; align-items:center; justify-content:space-between; font-weight:600; font-size:15px; color:#FFFFFF; }}
.top {{ padding:10px 16px 0; display:flex; align-items:flex-start; gap:10px; }}
.loc {{ flex:1; min-width:0; display:flex; flex-direction:column; gap:2px; }}
.loc__a {{ font-family:'Manrope',sans-serif; font-weight:800; font-size:22px; line-height:28px; color:#FFFFFF; white-space:nowrap; }}
.loc__b {{ display:flex; align-items:center; gap:2px; white-space:nowrap; font-size:13px; font-weight:500; color:rgba(255,255,255,.85); }}
.circ {{ width:44px; height:44px; border-radius:22px; background:#FFFFFF; display:flex; align-items:center; justify-content:center; box-shadow:0 3px 10px rgba(122,46,0,.12); }}
.wal {{ width:46px; height:54px; display:flex; flex-direction:column; align-items:center; position:relative; }}
.wal__amt {{ position:absolute; bottom:0; padding:1px 7px; border-radius:10px; background:#FFFFFF; border:1px solid {OR_SOFT}; font-size:10.5px; font-weight:700; color:{INK}; }}
.cartb {{ position:relative; width:44px; height:44px; }}
.cartb__n {{ position:absolute; right:-2px; top:-2px; min-width:18px; height:18px; padding:0 4px; border-radius:9px; background:{INK}; border:1.5px solid #FFFFFF; color:#FFFFFF; font-size:10px; font-weight:700; display:flex; align-items:center; justify-content:center; }}
.search {{ margin:14px 16px 0; height:48px; border-radius:24px; background:#FFFFFF; display:flex; align-items:center; gap:10px; padding:0 16px; box-shadow:0 4px 14px rgba(122,46,0,.12); }}
.search span {{ flex:1; font-size:14.5px; color:{INK3}; }}
.promo {{ height:168px; position:relative; display:flex; }}
.promo__txt {{ position:relative; z-index:1; padding:22px 0 0 16px; display:flex; flex-direction:column; }}
.promo__e {{ font-size:15px; font-weight:600; color:#FFFFFF; }}
.promo__h {{ margin-top:4px; font-size:21px; line-height:27px; color:#FFFFFF; }}
.promo__go {{ margin-top:14px; display:flex; align-items:center; gap:8px; font-size:15px; font-weight:600; color:#FFFFFF; }}
.promo__card {{ position:absolute; right:16px; top:20px; width:150px; height:120px; border-radius:18px; border:3px solid #FFFFFF; background:#FFFFFF; overflow:hidden; transform:rotate(3deg); box-shadow:0 8px 18px rgba(122,46,0,.2); }}
.promo__card img {{ width:100%; height:100%; object-fit:cover; }}
.dots {{ display:flex; justify-content:flex-end; gap:4px; padding:0 16px 12px; }}
.dots i {{ width:6px; height:6px; border-radius:3px; background:rgba(255,255,255,.55); }}
.dots i.on {{ width:16px; background:#FFFFFF; }}

.devs {{ display:flex; gap:14px; padding:2px 16px 0; overflow:hidden; }}
.dev {{ width:68px; flex-shrink:0; display:flex; flex-direction:column; align-items:center; gap:8px; }}
.dev__c {{ width:68px; height:68px; border-radius:34px; background:#FFFFFF; border:1px solid {LINE}; box-shadow:0 6px 16px rgba(11,18,32,.07); display:flex; align-items:center; justify-content:center; }}
.dev__logo {{ width:44px; height:22px; object-fit:contain; }}
.dev__t {{ font-size:12.5px; font-weight:500; color:{INK}; }}

.cats {{ padding:0 16px; display:flex; flex-wrap:wrap; gap:16px 10px; }}
.cat {{ width:112px; display:flex; flex-direction:column; align-items:center; gap:7px; }}
.cat__box {{ width:112px; height:95px; position:relative; display:flex; justify-content:center; }}
.cat__ph {{ width:112px; height:87px; border-radius:14px; background:{BG2}; border:1px solid {LINE}; padding:5px; }}
.cat__ph img {{ width:100%; height:100%; border-radius:10px; object-fit:cover; }}
.cat__b {{ position:absolute; bottom:0; padding:2px 7px; border-radius:6px; background:#FFFFFF; border:1px solid {GREEN_SOFT}; font-size:10.5px; font-weight:700; color:{GREEN}; }}
.cat__b--new {{ background:{INK}; border-color:{INK}; color:#FFFFFF; }}
.cat__t {{ font-size:13px; line-height:17px; font-weight:500; color:{INK}; text-align:center; }}
.sc {{ width:186px; flex-shrink:0; border-radius:18px; overflow:hidden; background:#FFFFFF; border:1px solid {LINE}; box-shadow:0 5px 14px rgba(11,18,32,.04); }}
.sc__ph {{ height:108px; position:relative; }}
.sc__ph img {{ width:186px; height:108px; object-fit:cover; }}
.sc__b {{ position:absolute; left:8px; top:8px; padding:3px 8px; border-radius:8px; color:#FFFFFF; font-size:10.5px; font-weight:700; }}
.sc__body {{ padding:10px 12px 12px; }}
.sc__t {{ font-size:13.5px; font-weight:700; color:{INK}; white-space:nowrap; overflow:hidden; text-overflow:ellipsis; }}
.sc__l {{ margin-top:2px; font-size:11.5px; color:{INK3}; white-space:nowrap; overflow:hidden; text-overflow:ellipsis; }}
.sc__btn {{ margin-top:10px; height:32px; border-radius:10px; border:1px solid {OR}; color:{OR}; font-size:12.5px; font-weight:700; display:flex; align-items:center; justify-content:center; }}
.rents {{ padding:0 16px; display:flex; gap:10px; }}
.rt {{ flex:1; display:flex; flex-direction:column; align-items:center; gap:7px; }}
.rt__ph {{ width:100%; height:72px; border-radius:14px; overflow:hidden; background:{BG2}; }}
.rt__ph img {{ width:100%; height:100%; object-fit:cover; }}
.rt__t {{ font-size:12.5px; font-weight:600; color:{INK}; }}
.band {{ height:8px; background:{BG2}; margin-top:24px; }}
.dl__hd {{ align-items:center; }}
.dl__tl {{ display:flex; align-items:center; gap:6px; }}
.cd {{ display:flex; align-items:center; gap:3px; }}
.cd__l {{ margin-right:3px; font-size:11px; font-weight:600; color:{INK3}; }}
.cd__n {{ width:26px; height:26px; border-radius:7px; background:{INK}; color:#FFFFFF; font-family:'Manrope',sans-serif; font-weight:800; font-size:12.5px; display:flex; align-items:center; justify-content:center; }}
.cd__c {{ font-weight:800; font-size:13px; color:{INK}; }}
.dl {{ margin:0 16px; padding:14px; border-radius:20px; background:linear-gradient(135deg,#0B1220 0%,#111A2E 60%,#16254A 100%); position:relative; overflow:hidden; display:flex; gap:12px; }}
.dl__glow {{ position:absolute; right:-50px; top:-40px; width:200px; height:200px; border-radius:100px; background:{OR}; opacity:.25; filter:blur(40px); }}
.dl__b {{ position:relative; flex:1; min-width:0; display:flex; flex-direction:column; align-items:flex-start; }}
.dl__tags {{ display:flex; align-items:center; gap:8px; }}
.dl__off {{ padding:3px 8px; border-radius:8px; background:{OR}; color:#FFFFFF; font-size:11.5px; font-weight:800; }}
.dl__br {{ font-size:11.5px; font-weight:600; color:#94A3B8; }}
.dl__name {{ margin-top:8px; font-size:14px; line-height:19px; font-weight:600; color:#FFFFFF; height:38px; overflow:hidden; }}
.dl__price {{ margin-top:8px; display:flex; align-items:baseline; gap:7px; }}
.dl__sp {{ font-family:'Manrope',sans-serif; font-weight:800; font-size:20px; color:#FFFFFF; }}
.dl__mrp {{ font-size:12px; color:#94A3B8; text-decoration:line-through; }}
.dl__left {{ margin-top:8px; font-size:11.5px; font-weight:600; color:#FFA24D; }}
.dl__bar {{ margin-top:5px; width:100%; height:5px; border-radius:3px; background:rgba(255,255,255,.14); display:flex; }}
.dl__fill {{ height:5px; border-radius:3px; background:linear-gradient(90deg,#FFA24D,{OR}); }}
.dl__btn {{ margin-top:12px; height:32px; padding:0 14px; border-radius:16px; background:{OR}; color:#FFFFFF; font-size:12.5px; font-weight:700; display:flex; align-items:center; gap:6px; }}
.dl__ph {{ position:relative; width:122px; flex-shrink:0; border-radius:16px; background:#FFFFFF; display:flex; align-items:center; justify-content:center; }}
.dl__ph img {{ width:104px; height:104px; object-fit:contain; }}
.dcs {{ display:flex; gap:10px; padding:12px 16px 0; overflow:hidden; }}
.dc {{ width:148px; flex-shrink:0; padding:8px 8px 10px; border-radius:16px; background:#FFFFFF; border:1px solid {LINE}; display:flex; flex-direction:column; }}
.dc__ph {{ height:104px; border-radius:12px; background:{BG2}; position:relative; display:flex; align-items:center; justify-content:center; }}
.dc__ph img {{ width:80px; height:80px; object-fit:contain; mix-blend-mode:multiply; }}
.dc__off {{ position:absolute; left:6px; top:6px; padding:2px 7px; border-radius:6px; background:{OR}; color:#FFFFFF; font-size:10.5px; font-weight:800; }}
.dc__name {{ margin-top:8px; font-size:12.5px; line-height:16px; font-weight:500; color:{INK2}; height:32px; overflow:hidden; }}
.dc__price {{ margin-top:6px; display:flex; align-items:baseline; gap:5px; }}
.dc__left {{ margin-top:4px; font-size:11px; font-weight:600; color:{OR}; }}
.dl__all {{ margin:12px 16px 0; height:40px; border-radius:12px; border:1px solid #FCD9BD; background:{OR_SOFT}; color:{OR}; font-size:13px; font-weight:700; display:flex; align-items:center; justify-content:center; gap:4px; }}

.sec {{ margin-top:28px; padding:0 20px; }}
.sec__hd {{ display:flex; align-items:flex-end; justify-content:space-between; margin-bottom:14px; }}
.sec__t {{ font-size:18px; line-height:24px; }}
.sec__s {{ font-size:12.5px; color:{INK3}; margin-top:2px; }}
.sec__all {{ font-size:13px; font-weight:600; color:{OR}; }}

.tiles {{ display:flex; flex-wrap:wrap; gap:16px 10px; }}
.tile {{ width:110px; display:flex; flex-direction:column; gap:8px; }}
.tile__ph {{ width:110px; height:96px; border-radius:16px; overflow:hidden; background:{BG2}; }}
.tile__ph img {{ width:110px; height:96px; object-fit:cover; }}
.tile__t {{ font-size:13px; font-weight:600; color:{INK}; text-align:center; }}
.amc {{ margin-top:16px; padding:12px 14px; border-radius:16px; background:{OR_SOFT}; display:flex; align-items:center; gap:12px; }}
.amc__ic {{ width:40px; height:40px; border-radius:12px; background:#FFFFFF; display:flex; align-items:center; justify-content:center; }}
.amc__t {{ flex:1; display:flex; flex-direction:column; gap:2px; }}
.amc__h {{ font-family:'Manrope',sans-serif; font-weight:800; font-size:14px; color:{INK}; }}
.amc__s {{ font-size:12px; color:{INK3}; }}

.trust {{ margin:24px 20px 0; padding:14px 6px; border:1px solid {LINE}; border-radius:16px; display:flex; }}
.trust__i {{ flex:1; display:flex; flex-direction:column; align-items:center; gap:6px; }}
.trust__i + .trust__i {{ border-left:1px solid {LINE}; }}
.trust__v {{ font-family:'Manrope',sans-serif; font-weight:800; font-size:15px; color:{INK}; display:flex; align-items:center; gap:4px; }}
.trust__l {{ font-size:11px; color:{INK3}; }}

.feat {{ height:184px; border-radius:20px; background:linear-gradient(135deg,#0B1220 0%,#111A2E 60%,#16254A 100%); position:relative; overflow:hidden; display:flex; }}
.feat__glow {{ position:absolute; right:-40px; top:-30px; width:220px; height:220px; border-radius:110px; background:{OR}; opacity:.22; filter:blur(40px); }}
.feat__txt {{ position:relative; z-index:1; padding:18px 0 0 18px; width:190px; display:flex; flex-direction:column; }}
.feat__chip {{ align-self:flex-start; padding:4px 9px; border-radius:20px; background:rgba(255,106,0,.16); color:#FFA24D; font-size:11px; font-weight:600; }}
.feat__h {{ margin-top:10px; font-size:24px; line-height:29px; color:#FFFFFF; }}
.feat__h b {{ color:{OR}; font-weight:800; }}
.feat__s {{ margin-top:4px; font-size:12px; line-height:17px; color:#94A3B8; }}
.feat__btn {{ margin-top:12px; align-self:flex-start; height:34px; padding:0 14px; border-radius:17px; background:{OR}; color:#FFFFFF; font-weight:600; font-size:13px; display:flex; align-items:center; gap:6px; }}
.feat__img {{ position:absolute; right:-10px; bottom:26px; width:172px; height:118px; object-fit:contain; }}
.duo {{ margin-top:12px; display:flex; gap:12px; }}
.duo__c {{ flex:1; border-radius:18px; border:1px solid {LINE}; overflow:hidden; display:flex; flex-direction:column; background:#FFFFFF; }}
.duo__ph {{ height:96px; position:relative; }}
.duo__ph img {{ width:100%; height:96px; object-fit:cover; }}
.duo__tag {{ position:absolute; left:8px; top:8px; padding:3px 8px; border-radius:6px; font-size:10.5px; font-weight:700; color:#FFFFFF; }}
.duo__b {{ padding:10px 12px 12px; display:flex; align-items:center; justify-content:space-between; }}
.duo__h {{ font-size:14.5px; line-height:19px; }}
.duo__s {{ margin-top:2px; font-size:11.5px; color:{INK3}; }}
.duo__a {{ width:30px; height:30px; border-radius:15px; background:{BG2}; display:flex; align-items:center; justify-content:center; }}

.rail {{ display:flex; gap:12px; overflow:hidden; margin-right:-20px; }}
.pc {{ width:148px; flex-shrink:0; display:flex; flex-direction:column; }}
.pc__img {{ width:148px; height:148px; border-radius:16px; background:{BG2}; display:flex; align-items:center; justify-content:center; position:relative; }}
.pc__img img {{ width:108px; height:108px; object-fit:contain; mix-blend-mode:multiply; }}
.pc__off {{ position:absolute; left:8px; top:8px; padding:3px 7px; border-radius:6px; background:#FFFFFF; font-size:10.5px; font-weight:700; color:{GREEN}; }}
.pc__brand {{ margin-top:10px; font-size:11px; color:{MUTED}; font-weight:500; }}
.pc__name {{ margin-top:2px; font-size:13px; line-height:17px; font-weight:500; color:{INK2}; height:34px; overflow:hidden; }}
.pc__price {{ margin-top:6px; display:flex; align-items:baseline; gap:6px; }}
.pc__sp {{ font-family:'Manrope',sans-serif; font-weight:800; font-size:15px; color:{INK}; }}
.pc__mrp {{ font-size:11.5px; color:{MUTED}; text-decoration:line-through; }}

.how {{ border-radius:18px; background:{BG2}; padding:16px; display:flex; flex-direction:column; }}
.how__r {{ display:flex; gap:12px; }}
.how__rail {{ display:flex; flex-direction:column; align-items:center; width:28px; }}
.how__n {{ width:28px; height:28px; border-radius:14px; background:{OR}; color:#FFFFFF; font-family:'Manrope',sans-serif; font-weight:800; font-size:13px; display:flex; align-items:center; justify-content:center; }}
.how__rail i {{ width:2px; height:22px; background:#FCD9BD; }}
.how__b {{ display:flex; flex-direction:column; gap:2px; padding:3px 0 12px; }}
.how__t {{ font-size:14px; font-weight:700; color:{INK}; }}
.how__s {{ font-size:12px; color:{INK3}; }}
.how__btn {{ margin-top:6px; height:44px; border-radius:14px; background:{OR}; color:#FFFFFF; font-weight:600; font-size:14px; display:flex; align-items:center; justify-content:center; gap:6px; }}
.brands {{ display:flex; flex-wrap:wrap; gap:10px; }}
.bt {{ width:80px; height:56px; border-radius:14px; border:1px solid {LINE}; background:#FFFFFF; display:flex; align-items:center; justify-content:center; }}
.bt img {{ width:52px; height:26px; object-fit:contain; }}
.expert {{ margin:28px 20px 0; padding:16px; border-radius:18px; background:{INK}; display:flex; align-items:center; gap:14px; }}
.expert__ic {{ width:46px; height:46px; border-radius:23px; background:#1A2540; display:flex; align-items:center; justify-content:center; }}
.expert__t {{ flex:1; display:flex; flex-direction:column; gap:3px; }}
.expert__h {{ font-family:'Manrope',sans-serif; font-weight:800; font-size:15px; color:#FFFFFF; }}
.expert__s {{ font-size:12px; color:#94A3B8; }}
.expert__go {{ width:36px; height:36px; border-radius:18px; background:{OR}; display:flex; align-items:center; justify-content:center; }}

.hws {{ margin:0 20px; padding:18px 16px 18px 18px; border-radius:20px; background:linear-gradient(135deg,{OR} 0%,#FF8A1F 100%); display:flex; gap:12px; align-items:flex-start; }}
.hws__l {{ flex:1; display:flex; flex-direction:column; }}
.hws__t {{ font-size:18px; line-height:23px; color:#FFFFFF; margin-bottom:14px; }}
.hw {{ display:flex; align-items:center; gap:10px; margin-bottom:12px; }}
.hw__n {{ width:26px; height:26px; border-radius:13px; background:#FFFFFF; color:{OR}; font-family:'Manrope',sans-serif; font-weight:800; font-size:12.5px; display:flex; align-items:center; justify-content:center; flex-shrink:0; }}
.hw__t {{ font-size:13.5px; font-weight:700; color:#FFFFFF; }}
.hw__s {{ font-size:11.5px; color:rgba(255,255,255,.85); }}
.hws__btn {{ margin-top:2px; align-self:flex-start; height:38px; padding:0 16px; border-radius:19px; background:#FFFFFF; color:{OR}; font-size:13.5px; font-weight:700; display:flex; align-items:center; gap:6px; }}
.hws__ph {{ width:104px; height:196px; border-radius:16px; border:3px solid #FFFFFF; overflow:hidden; box-shadow:0 6px 16px rgba(122,46,0,.2); flex-shrink:0; }}
.hws__ph img {{ width:100%; height:100%; object-fit:cover; }}
.spacer {{ height:110px; }}
.nav {{ position:absolute; left:0; right:0; bottom:0; height:84px; background:#FFFFFF; border-top:1px solid {LINE}; display:flex; padding:10px 8px 0; }}
.nav__i {{ flex:1; display:flex; flex-direction:column; align-items:center; gap:4px; font-size:11px; font-weight:500; color:{MUTED}; }}
.nav__i.on {{ color:{OR}; font-weight:600; }}
.lf {{ height:52px; margin:4px 16px 0; padding:0 14px; border-radius:14px; background:{BG2}; display:flex; align-items:center; gap:10px; font-size:13px; }}
.lf__t {{ flex:1; color:{INK3}; }}
.lf__a {{ font-weight:700; color:{OR}; }}
.homebar {{ position:absolute; bottom:8px; left:128px; width:134px; height:5px; border-radius:3px; background:{INK}; }}
</style></head><body>
<div class="screen">
  {header(0)}
  <div class="sec" style="margin-top:20px; padding:0 16px">
    <div class="sec__hd"><div class="h sec__t">What needs fixing?</div><div class="sec__all">See all</div></div>
  </div>
  <div class="devs">{dev_tiles}</div>

  <div class="sec" style="margin-top:22px; padding:0 16px">
    <div class="sec__hd"><div class="h sec__t">Services</div></div>
  </div>
  <div class="cats">{cat_grid(SERVICES)}</div>

  <div class="sec" style="padding:0 16px">
    <div class="sec__hd"><div><div class="h sec__t">New products</div><div class="sec__s">Fresh arrivals</div></div><div class="sec__all">See all</div></div>
    <div class="rail">{new_cards}</div>
  </div>

  <div class="band"></div>
  <div class="sec" style="margin-top:22px; padding:0 16px">
    <div class="sec__hd dl__hd"><div><div class="dl__tl">{ic("bolt", 20, OR, 2, OR)}<div class="h sec__t">Deal of the day</div></div>
      <div class="sec__s">Fresh prices every midnight</div></div>
      <div class="cd"><div class="cd__l">Ends in</div>{countdown}</div></div>
  </div>
  {deal_hero}
  <div class="dcs">{deal_cards}</div>
  <div class="dl__all">See all deals {ic("right", 15, OR, 2.2)}</div>

  <div class="sec" style="margin-top:28px; padding:0 16px">
    <div class="sec__hd"><div><div class="h sec__t">Rent a device</div><div class="sec__s">Monthly plans for home &amp; office</div></div><div class="sec__all">See all</div></div>
  </div>
  <div class="rents">{rent_cards}</div>

  <div class="sec">
    <div class="sec__hd"><div><div class="h sec__t">Certified refurbished</div><div class="sec__s">Quality tested · with warranty</div></div><div class="sec__all">See all</div></div>
    <div class="rail">{refurb_cards}</div>
  </div>

  <div class="sec" style="padding:0 16px">
    <div class="sec__hd"><div><div class="h sec__t">Brands we repair</div><div class="sec__s">And many more</div></div><div class="sec__all">Book now</div></div>
    </div>
  <div class="devs" style="padding:2px 16px 0">{brand_tiles}</div>

  <div class="sec">
    <div class="sec__hd"><div><div class="h sec__t">How a repair works</div><div class="sec__s">Simple, at your doorstep</div></div></div>
  </div>
  <div class="hws">
    <div class="hws__l"><div class="h hws__t">Repair in 3 easy steps</div>{how_rows}
      <div class="hws__btn">Book now {ic("arrow", 15, OR, 2.2)}</div></div>
    <div class="hws__ph"><img src="{ENGINEER}" alt=""></div>
  </div>

  <div class="expert">
    <div class="expert__ic">{ic("headset", 22, OR, 1.8)}</div>
    <div class="expert__t"><div class="expert__h">Talk to an expert</div><div class="expert__s">Fix it on a call · from ₹5/min</div></div>
    <div class="expert__go">{ic("arrow", 17, "#FFFFFF", 2.2)}</div>
  </div>

  <div class="spacer"></div>
  <div class="nav">
    <div class="nav__i on">{ic("home", 22, OR, 2)}Home</div>
    <div class="nav__i">{ic("wrench", 22, MUTED, 1.8)}Bookings</div>
    <div class="nav__i">{ic("user", 22, MUTED, 1.8)}Account</div>
  </div>
  <div class="homebar"></div>
</div>
{extra_banners}{offline_frame()}</body></html>"""

open(OUT, "w").write(page)
print("wrote", OUT, len(page) // 1024, "KB")
