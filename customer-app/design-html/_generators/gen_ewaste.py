"""Generate design-html/06-ewaste.html — Sell e-waste, green + minimal (same layout as lib/features/ewaste/ewaste_screen.dart).

Run: python3 -I gen_ewaste.py <generators dir> <out.html>
Items come from ewaste.json (live master/ewaste-items). Figma-safe: images inlined, flexbox only.
Frames: 01 list · 02 three items selected (+ footer) · 03 pickup-details sheet.
"""
import json
import re
import sys
from urllib.parse import quote

sys.path.insert(0, sys.argv[1])
from figma_safe import img  # noqa: E402

SP, OUT = sys.argv[1], sys.argv[2]
APP = "/home/sharasti/theme/customer-app/"
CDN = "https://cdn.fixpapa.com/ewaste_logo/"

INK, INK2, INK3, MUTED = "#0B1220", "#1E293B", "#475569", "#94A3B8"
OR, OR_SOFT, LINE, LINE2, BG2 = "#FF6A00", "#FFF4EC", "#EEF0F4", "#D5DBE5", "#F6F7F9"
GREEN, GREEN_SOFT = "#16A34A", "#DCFCE7"
EG, EG_SOFT, MINT, MINT2, MINT_LINE = "#16A34A", "#F0FDF4", "#DCFCE7", "#C3EBD2", "#B3E2C4"  # AppColors.ewGreen / greenSofter / ewMint / ewMint2
DARK, DARK2 = "#16A34A", "#1BB257"  # AppColors.ewDark / ewDark2

ICONS = dict(re.findall(r"^\s*'([a-z0-9-]+)':\s*'(.*?)',\s*$", open(APP + "lib/shared/widgets/app_icons_data.dart").read(), re.M))


def ic(name, size=20, color=INK2, sw=2.0):
    return (f'<svg width="{size}" height="{size}" viewBox="0 0 24 24" fill="none" stroke="{color}" stroke-width="{sw}" '
            f'stroke-linecap="round" stroke-linejoin="round">{ICONS[name]}</svg>')


def name(c):  # same as ewasteName() in ewaste_screen.dart
    n = re.sub(r"\s*\(.*?\)", "", c).strip()
    return n[:1].upper() + n[1:]


def price(it):  # same as ewastePrice()
    return f'₹{it["price"]}/{"kg" if it["unit_type"] == "weight" else "pc"}'


ITEMS = json.load(open(f"{SP}/ewaste.json"))["data"]
PHOTO = {it["id"]: img(CDN + quote(it["icon"]), 240) for it in ITEMS}
PICK = [1, 3, 4]  # Laptop, Desktop, Monitor
QTY = {1: 2, 3: 6, 4: 1}


def tile(it, on=False):
    tick = f'<div class="it__tick">{ic("check", 12, "#FFFFFF", 3)}</div>' if on else ""
    return (f'<div class="it"><div class="it__box"><div class="it__ph{" on" if on else ""}"><img src="{PHOTO[it["id"]]}" alt=""></div>{tick}</div>'
            f'<div class="it__t">{name(it["category"])}</div><div class="it__p">{price(it)}</div></div>')


GROUPS = [("Computers &amp; laptops", [1, 3, 14, 15, 11, 4, 12]), ("Printers &amp; office", [2, 16, 17, 18, 13, 6]),
          ("Parts &amp; accessories", [19, 20, 21, 22, 23, 5, 7, 9, 24])]  # same as _groups in ewaste_screen.dart
MIXED = 10
BYID = {it["id"]: it for it in ITEMS}


def grid(sel=()):
    """Default layout: one sideways row per group, then the 'mixed items' card."""
    out = ""
    for title, ids in GROUPS:
        out += (f'<div class="row__hd"><div class="row__t">{title}</div><div class="row__n">{len(ids)} items</div></div>'
                f'<div class="row">{"".join(tile(BYID[i], i in sel) for i in ids)}</div>')
    m = BYID[MIXED]
    on = MIXED in sel
    out += (f'<div class="mix{" on" if on else ""}"><img src="{PHOTO[MIXED]}" alt=""><div class="mix__b"><div class="mix__t">Have a mix of items?</div>'
            f'<div class="mix__s">Sell them together by weight · {price(m)}</div></div><div class="mix__c">{ic("plus", 13, INK3, 2.4)}</div></div>')
    return out


STATUS = '<div class="status"><span>9:41</span><span style="font-size:12px">●●● ▮</span></div>'
HEADER = f"""<div class="hdr">
  <div class="hdr__mark">{ic("recycle", 190, "#FFFFFF", 1.4)}</div>
  {STATUS}
  <div class="bar"><div class="back">{ic("back", 20, INK, 2)}</div><div class="h bar__t">Sell e-waste</div></div>
  <div class="h hero__h">Turn old electronics<br>into cash</div>
  <div class="hero__s">Free pickup · Data wiped · Recycled responsibly</div>
  <div class="search">{ic("search", 20, INK3, 2)}<span>Search item, e.g. laptop</span></div>
</div>"""
SEC = '<div class="sec"><div class="h sec__t">What are you selling?</div><div class="sec__s">Tap items to add them · prices are estimates</div></div>'
WHY = [("wallet", "Get paid", "Instant estimate,<br>quick payment"), ("truck", "Free pickup", "From your home<br>or office"),
       ("shield", "Data wiped", "Files erased before<br>recycling"), ("recycle", "Eco-friendly", "Certified, responsible<br>disposal")]
PARTNER = (f'<div class="pt"><div class="pt__ic">{ic("recycle", 21, GREEN, 2)}</div><div><div class="pt__k">AUTHORISED RECYCLING PARTNER</div>'
           '<div class="pt__t">M/s MARS RECYCLER PVT LTD</div><div class="pt__s">Unit ID 113980 · Application No 310181</div>'
           '<div class="pt__d">Every item you sell is recycled responsibly for a greener, circular economy.</div></div></div>')
WHY_HTML = PARTNER + ('<div class="band" style="margin-top:24px"></div><div class="sec"><div class="h sec__t">Why sell with FixPapa</div></div><div class="why">'
            + "".join(f'<div class="why__c"><div class="why__ic">{ic(i, 20, EG, 2)}</div><div class="why__t">{t}</div><div class="why__s">{s}</div></div>'
                      for i, t, s in WHY) + "</div>")

est = sum(next(x for x in ITEMS if x["id"] == i)["price"] * QTY[i] for i in PICK)
FOOT = (f'<div class="foot"><div><div class="foot__k">{len(PICK)} items · Estimated value</div><div class="h foot__v">₹{est:,}</div></div>'
        f'<div class="btn">Continue {ic("arrow", 17, "#FFFFFF", 2.2)}</div></div>')


def qty_row(i):
    it = next(x for x in ITEMS if x["id"] == i)
    unit = " kg" if it["unit_type"] == "weight" else ""
    return (f'<div class="q"><img src="{PHOTO[i]}" alt=""><div class="q__b"><div class="q__t">{name(it["category"])}</div><div class="q__p">{price(it)}</div></div>'
            f'<div class="q__btn">{ic("minus", 15, INK, 2.4)}</div><div class="q__n">{QTY[i]}{unit}</div><div class="q__btn">{ic("plus", 15, INK, 2.4)}</div></div>')


def field(label, icon, value, ph=False, opt=False):
    o = ' <span class="opt">(optional)</span>' if opt else ""
    return (f'<div class="lab">{label}{o}</div><div class="fld">{ic(icon, 18, INK3, 1.8) if icon else ""}'
            f'<span class="{"ph" if ph else ""}">{value}</span></div>')


SHEET = f"""<div class="dim"></div><div class="sheet"><div class="handle"></div>
  <div class="h sh__t">Pickup details</div><div class="sh__s">Set how much you have, then where we should pick it up.</div>
  {"".join(qty_row(i) for i in PICK)}
  {field("Full name", "user", "Asha Rao")}
  {field("Mobile number", "phone", "+91 98765 43210")}
  {field("Pickup address", "pin", "17B, Kumawat Colony, Alpana Colony")}
  <div class="two"><div>{field("State", "", "Rajasthan")}</div><div>{field("City", "", "Jaipur")}</div></div>
  <div class="sh__foot"><div><div class="foot__k">Estimated value</div><div class="h foot__v">₹{est:,}</div></div><div class="btn">Submit</div></div>
</div>"""

CSS = f"""
* {{ margin:0; padding:0; box-sizing:border-box; }}
body {{ background:#E5E7EB; font-family:'Inter',sans-serif; color:{INK2}; -webkit-font-smoothing:antialiased; display:flex; align-items:flex-start; justify-content:center; gap:40px; padding:24px 0; }}
.col {{ display:flex; flex-direction:column; }}
.cap {{ width:390px; font:600 12px/1 'JetBrains Mono',monospace; color:{INK3}; letter-spacing:.06em; margin-bottom:10px; }}
.screen {{ width:390px; background:#FFFFFF; display:flex; flex-direction:column; position:relative; overflow:hidden; }}
.screen--fixed {{ height:844px; }}
.h {{ font-family:'Manrope',sans-serif; font-weight:800; color:{INK}; }}
.status {{ height:44px; padding:0 8px; display:flex; align-items:center; justify-content:space-between; font-weight:600; font-size:15px; color:#FFFFFF; }}

.hdr {{ background:linear-gradient(135deg,{DARK} 0%,{DARK2} 100%); padding:0 16px 20px; display:flex; flex-direction:column; flex:none; position:relative; overflow:hidden; }}
.hdr__mark {{ position:absolute; right:-36px; top:74px; opacity:.12; }}
.bar {{ margin-top:6px; display:flex; align-items:center; gap:12px; position:relative; }}
.back {{ width:40px; height:40px; border-radius:20px; background:#FFFFFF; display:flex; align-items:center; justify-content:center; }}
.bar__t {{ font-size:17px; color:#FFFFFF; }}
.hero__h {{ margin-top:22px; font-size:24px; line-height:30px; color:#FFFFFF; position:relative; }}
.hero__s {{ margin-top:6px; font-size:13px; font-weight:600; color:#E7FBEF; position:relative; }}
.search {{ margin-top:18px; height:48px; border-radius:24px; background:#FFFFFF; display:flex; align-items:center; gap:10px; padding:0 16px; position:relative; }}
.search span {{ font-size:14.5px; color:{INK3}; }}

.sec {{ padding:20px 16px 4px; }}
.sec__t {{ font-size:18px; line-height:24px; }}
.sec__s {{ margin-top:2px; font-size:12.5px; color:{INK3}; }}
.grid {{ padding:0 16px; display:flex; flex-wrap:wrap; gap:18px 10px; }}
.it {{ width:112px; display:flex; flex-direction:column; }}
.it__box {{ position:relative; }}
.it__ph {{ width:112px; height:92px; border-radius:16px; background:#FFFFFF; border:1px solid {LINE}; padding:8px; }}
.it__ph.on {{ background:{EG_SOFT}; border:1.6px solid {EG}; }}
.it__ph img {{ width:100%; height:100%; object-fit:contain; }}
.it__tick {{ position:absolute; right:-4px; top:-4px; width:22px; height:22px; border-radius:11px; background:{EG}; border:2px solid #FFFFFF; display:flex; align-items:center; justify-content:center; }}
.it__t {{ margin-top:8px; font-size:13px; font-weight:600; color:{INK}; white-space:nowrap; overflow:hidden; text-overflow:ellipsis; }}
.it__p {{ font-size:12px; font-weight:600; color:{EG}; }}

.pt {{ margin:26px 16px 0; padding:14px; border-radius:16px; background:#F0FDF4; border:1px solid {GREEN_SOFT}; display:flex; align-items:flex-start; gap:12px; }}
.pt__ic {{ width:42px; height:42px; border-radius:21px; background:#FFFFFF; display:flex; align-items:center; justify-content:center; flex-shrink:0; }}
.pt__k {{ font-size:10.5px; font-weight:800; letter-spacing:.06em; color:{GREEN}; }}
.pt__t {{ margin-top:3px; font-size:14px; font-weight:700; color:{INK}; }}
.pt__s {{ margin-top:2px; font-size:12px; color:{INK3}; }}
.pt__d {{ margin-top:6px; font-size:12px; line-height:17px; color:{INK2}; }}
.row__hd {{ padding:10px 16px 10px; display:flex; align-items:center; }}
.row__t {{ flex:1; font-size:15px; font-weight:700; color:{INK}; }}
.row__n {{ font-size:12px; color:{MUTED}; }}
.row {{ display:flex; gap:10px; padding:4px 16px 0; overflow:hidden; }}
.row .it {{ width:104px; flex-shrink:0; }}
.row .it__ph {{ width:104px; height:86px; }}
.mix {{ margin:14px 16px 0; padding:12px; border-radius:16px; background:#FFFFFF; border:1px solid {LINE}; display:flex; align-items:center; gap:12px; }}
.mix img {{ width:56px; height:56px; border-radius:12px; object-fit:contain; }}
.mix__b {{ flex:1; }}
.mix__t {{ font-size:14px; font-weight:700; color:{INK}; }}
.mix__s {{ margin-top:2px; font-size:12px; color:{INK3}; }}
.mix__c {{ width:26px; height:26px; border-radius:13px; border:1.5px solid {LINE2}; display:flex; align-items:center; justify-content:center; }}
.band {{ height:8px; background:{BG2}; margin-top:26px; }}
.why {{ padding:10px 16px 28px; display:flex; flex-wrap:wrap; gap:10px; }}
.why__c {{ width:174px; padding:14px; border-radius:18px; background:{MINT}; display:flex; flex-direction:column; }}
.why__ic {{ width:40px; height:40px; border-radius:20px; background:#FFFFFF; display:flex; align-items:center; justify-content:center; }}
.why__t {{ margin-top:12px; font-size:14.5px; font-weight:700; color:{INK}; }}
.why__s {{ margin-top:3px; font-size:12px; line-height:16px; color:{INK3}; }}

.foot {{ position:absolute; left:0; right:0; bottom:0; padding:12px 20px 30px; background:#FFFFFF; border-top:1px solid {LINE}; display:flex; align-items:center; gap:14px; }}
.foot__k {{ font-size:11.5px; color:{MUTED}; }}
.foot__v {{ font-size:17px; }}
.btn {{ flex:1; height:54px; border-radius:16px; background:{OR}; color:#FFFFFF; font-weight:600; font-size:16px; display:flex; align-items:center; justify-content:center; gap:8px; }}
.homebar {{ position:absolute; bottom:8px; left:128px; width:134px; height:5px; border-radius:3px; background:{INK}; }}

.dim {{ position:absolute; inset:0; background:rgba(11,18,32,.45); }}
.sheet {{ position:absolute; left:0; right:0; bottom:0; background:#FFFFFF; border-radius:26px 26px 0 0; padding:0 20px 30px; display:flex; flex-direction:column; }}
.handle {{ width:40px; height:5px; border-radius:3px; background:{LINE2}; margin:10px auto 14px; }}
.sh__t {{ font-size:20px; }}
.sh__s {{ margin:4px 0 14px; font-size:13px; color:{INK3}; }}
.q {{ margin-bottom:10px; padding:10px; border-radius:16px; background:{BG2}; display:flex; align-items:center; gap:10px; }}
.q img {{ width:46px; height:46px; border-radius:12px; object-fit:cover; background:#FFFFFF; }}
.q__b {{ flex:1; }}
.q__t {{ font-size:14px; font-weight:700; color:{INK}; }}
.q__p {{ font-size:12px; font-weight:600; color:{EG}; }}
.q img {{ object-fit:contain; }}
.q__btn {{ width:32px; height:32px; border-radius:16px; background:#FFFFFF; border:1px solid {LINE2}; display:flex; align-items:center; justify-content:center; }}
.q__n {{ width:52px; text-align:center; font-size:14px; font-weight:700; color:{INK}; }}
.lab {{ margin:12px 0 6px; font-size:13px; font-weight:600; color:{INK2}; }}
.opt {{ color:{MUTED}; font-weight:500; }}
.fld {{ height:50px; border-radius:14px; border:1.5px solid {LINE}; padding:0 14px; display:flex; align-items:center; gap:10px; font-size:14.5px; color:{INK}; }}
.fld .ph {{ color:{MUTED}; }}
.two {{ display:flex; gap:10px; }}
.two > div {{ flex:1; }}
.sh__foot {{ margin-top:18px; display:flex; align-items:center; gap:14px; }}
"""

frames = [
    ("01 · SELL E-WASTE — PICK ITEMS", f'<div class="screen">{HEADER}{SEC}{grid()}{WHY_HTML}</div>'),
    ("02 · 3 ITEMS SELECTED", f'<div class="screen screen--fixed">{HEADER}{SEC}{grid(PICK)}{FOOT}<div class="homebar"></div></div>'),
    ("03 · PICKUP DETAILS (SHEET)", f'<div class="screen screen--fixed">{HEADER}{SEC}{grid(PICK)}{SHEET}<div class="homebar"></div></div>'),
]
page = (f'<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=390"><title>FixPapa App — Sell e-waste</title>'
        f'<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&family=Manrope:wght@600;700;800&family=JetBrains+Mono:wght@600&display=swap" rel="stylesheet">'
        f'<style>{CSS}</style></head><body>'
        + "".join(f'<div class="col"><div class="cap">{c}</div>{b}</div>' for c, b in frames) + "</body></html>")
open(OUT, "w").write(page)
print("wrote", OUT, len(page) // 1024, "KB")
