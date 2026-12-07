"""Generate design-html/11-rent-list.html — rental listing (frames: Rent a desktop, laptop, printer, projector): orange header with category tabs
(Laptop / Desktop / Printer / Projector), count + Filter, brand chips, list cards (photo | processor, spec chips,
price per month, Add to cart / Remove). Same layout as lib/features/rental/rental_list_screen.dart.

Run: python3 -I gen_rent_list.py <generators dir> <out>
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

P = dict(re.findall(r"^  '(\w+)': '(.*)',$", open(APP + "lib/shared/widgets/app_icons_data.dart").read(), re.M))


def ic(name, size=20, color=INK2, sw=1.8, fill="none"):
    return (f'<svg width="{size}" height="{size}" viewBox="0 0 24 24" fill="{fill}" stroke="{color}" '
            f'stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round">{P[name]}</svg>')


def svg(kind, w, h):
    b = base64.b64encode(open(f"{APP}assets/images/devices/{kind}.svg", "rb").read()).decode()
    return f'<img src="data:image/svg+xml;base64,{b}" width="{w}" height="{h}" alt="">'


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




def pimg(p):
    g = [x for x in p.get("product_gallery") or [] if not x.lower().endswith(".avif")]
    return img(CDN + "product_gallery/" + quote(g[0] if g else "default_image.png"), 260)


# same list as _rentTabs in rental_list_screen.dart (id = rental category, art = device svg)
TABS = [("laptop", "Laptop"), ("desktop", "Desktop"), ("printer", "Printer"), ("projector", "Projector")]


def clean(v):
    """Trim + drop invisible marks (live data has "Otek ", "\u200eBluetooth, …")."""
    return re.sub(r"[\u200b\u200e\u200f\ufeff]", "", str(v or "")).strip()


def specs(p):
    out = []
    if p.get("ram"):
        out.append(f'{p["ram"]} RAM')
    if p.get("storage"):
        out.append(f'{p["storage"]} storage')
    for k in ("printer_type", "printer_technology", "projector_type", "port"):
        if clean(p.get(k)):
            out.append(clean(p[k]))
    return out


def model(p):
    """Model name from the description (printers/projectors have no processor) — same rules as rentalTitle() in
    rental_list_screen.dart: "Model: X", else "The X is/offers…", else "<Brand> <model>…"; drop "/ alt" and "(codes)"."""
    t = re.sub(r"<[^>]+>", " ", p.get("description") or "")
    t = re.sub(r"\s+", " ", html.unescape(t).replace("\u200b", " ").replace("\xa0", " ")).strip()
    b = clean(p.get("brand"))
    m = re.search(r"\bModel\s*:?\s+(.{2,40}?)\s+(?:Printer|Type|Functions?|Print|Brand|Colou?r|Projector|Resolution)\b", t)
    if m:
        name = m.group(1)
    else:
        m = re.match(r"(?:The\s+)?(.{3,45}?)\s+(?:is|offers|are|delivers)\b", t)
        name = m.group(1) if m and len(m.group(1).split()) <= 6 else ""
        if not name and b and t.lower().startswith(b.lower() + " "):
            name = " ".join(t.split()[:2])
    name = re.sub(r"\s*\(.*?\)", "", name.split(" / ")[0]).strip(" :,-")
    if name and b and not name.lower().startswith(b.lower()):
        name = f"{b} {name}"
    return name


def title(p):
    if p.get("processor"):
        return p["processor"]
    if m := model(p):
        return m
    kind = clean(p.get("printer_type")) or clean(p.get("projector_type"))
    return " ".join(x for x in (clean(p.get("brand")), kind, (p.get("category") or "").lower()) if x)


def card(p, i):
    in_cart = i == 1  # show the state in the mock
    btn = (f'<div class="rl__btn rl__btn--rm">{ic("trash", 14, INK3, 2)}Remove</div>' if in_cart
           else f'<div class="rl__btn">{ic("cart", 15, OR, 2)}Add</div>')
    sp = "".join(f'<div class="sp">{e(s)}</div>' for s in specs(p))
    return (f'<div class="rl"><div class="rl__ph"><img src="{pimg(p)}" alt="">'
            + (f'<div class="rl__in">{ic("check", 11, "#FFFFFF", 3)}In cart</div>' if in_cart else "") + '</div>'
            f'<div class="rl__b"><div class="rl__br">{e(clean(p["brand"]))} · {e(p["category"])}</div>'
            f'<div class="rl__t">{e(title(p))}</div>'
            f'<div class="sps">{sp}</div>'
            f'<div class="rl__ft"><div class="rl__pr"><span class="rl__sp">{inr(p["selling_price"])}</span><span class="rl__per">/month</span></div>{btn}</div>'
            f'</div></div>')


TRUST = [("calendar", "Monthly plans"), ("truck", "Delivered &amp; set up"), ("office", "Home &amp; office")]
trust = "".join(f'<div class="tr">{ic(k, 14, OR, 2)}{t}</div>' for k, t in TRUST)

def screen(cat):
    """One frame per category: live rent_<cat>.json + rent_filters_<cat>.json."""
    data = json.load(open(f"{SP}/rent_{cat}.json"))["data"]
    items, total = data["items"][:6], data["paginator"]["totalItems"]
    brands = [clean(b["name"]) for b in json.load(open(f"{SP}/rent_filters_{cat}.json"))["data"]["brand"] if isinstance(b, dict)]
    tabs = "".join(f'<div class="tab{" on" if k == cat else ""}"><div class="tab__ic">{svg(k, 28, 21)}</div>{t}</div>' for k, t in TABS)
    chips = "".join(f'<div class="chip{" on" if i == 0 else ""}">{e(b)}</div>' for i, b in enumerate(["All brands"] + brands))
    cards = "".join(card(p, i) for i, p in enumerate(items))
    label = dict(TABS)[cat].lower()
    return f"""<div class="screen">
  <div class="hdr">
    <div class="status"><span>9:41</span><span style="font-size:12px">●●● ▮</span></div>
    <div class="top">
      <div class="circ">{ic("back", 20, INK, 2)}</div>
      <div class="ttl"><div class="h ttl__h">Rent a {label}</div><div class="ttl__s">Pick a device · pay monthly</div></div>
      <div class="circ">{ic("cart", 20, INK, 1.9)}<div class="circ__n">1</div></div>
    </div>
    <div class="tabs">{tabs}</div>
  </div>

  <div class="trs">{trust}</div>
  <div class="bar">
    <div class="bar__n"><div class="h bar__c">{total} {label}{"" if total == 1 else "s"}</div><div class="bar__s">Prices per month</div></div>
    <div class="pill">{ic("filter", 15, INK, 2)}Filter</div>
  </div>
  <div class="chips">{chips}</div>
  <div class="list">{cards}</div>
  <div class="help">
    <div class="help__ic">{ic("headset", 22, OR, 1.8)}</div>
    <div class="help__t"><div class="help__h">Need more units or another model?</div><div class="help__s">Tell us what you need — we'll arrange it</div></div>
    <div class="help__go">{ic("arrow", 16, "#FFFFFF", 2.2)}</div>
  </div>
  <div style="height:24px"></div>
</div>
"""


SCREENS = ["desktop", "laptop", "printer", "projector"]  # categories drawn side by side


screens = "".join(screen(c) for c in SCREENS)
page = f"""<!doctype html><html><head><meta charset="utf-8">
<meta name="viewport" content="width=390">
<title>FixPapa App — Rent a device</title>
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&family=Manrope:wght@600;700;800&display=swap" rel="stylesheet">
<style>
* {{ margin:0; padding:0; box-sizing:border-box; }}
body {{ background:#E5E7EB; font-family:'Inter',sans-serif; color:{INK2}; -webkit-font-smoothing:antialiased; display:flex; justify-content:center; align-items:flex-start; gap:40px; padding:24px 0; }}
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
.tabs {{ margin:16px 16px 0; display:flex; gap:8px; }}
.tab {{ flex:1; height:62px; border-radius:16px; background:rgba(255,255,255,.18); border:1px solid rgba(255,255,255,.35); display:flex; flex-direction:column; align-items:center; justify-content:center; gap:4px; font-size:12px; font-weight:600; color:#FFFFFF; }}
.tab__ic {{ width:34px; height:24px; border-radius:7px; background:#FFFFFF; display:flex; align-items:center; justify-content:center; }}
.tab.on {{ background:#FFFFFF; border-color:#FFFFFF; color:{OR}; font-weight:700; box-shadow:0 6px 14px rgba(122,46,0,.18); }}
.tab.on .tab__ic {{ background:{OR_SOFT}; }}

.trs {{ margin:14px 16px 0; padding:10px 6px; border-radius:14px; background:{OR_SOFT}; display:flex; justify-content:space-around; }}
.tr {{ display:flex; align-items:center; gap:5px; font-size:11.5px; font-weight:600; color:{INK2}; white-space:nowrap; }}
.bar {{ margin:18px 16px 0; display:flex; align-items:center; gap:8px; }}
.bar__n {{ flex:1; display:flex; flex-direction:column; }}
.bar__c {{ font-size:16px; }}
.bar__s {{ font-size:11.5px; color:{INK3}; }}
.pill {{ height:36px; padding:0 12px; border-radius:18px; border:1px solid {LINE}; background:#FFFFFF; display:flex; align-items:center; gap:6px; font-size:12.5px; font-weight:600; color:{INK}; }}
.chips {{ display:flex; gap:8px; padding:12px 16px 0; overflow:hidden; }}
.chip {{ height:32px; padding:0 14px; border-radius:16px; background:#FFFFFF; border:1px solid {LINE}; font-size:12.5px; font-weight:500; color:{INK2}; display:flex; align-items:center; flex-shrink:0; }}
.chip.on {{ background:{INK}; border-color:{INK}; color:#FFFFFF; font-weight:600; }}

.list {{ padding:14px 16px 0; display:flex; flex-direction:column; gap:12px; }}
.help {{ margin:16px 16px 0; padding:14px; border-radius:18px; background:{INK}; display:flex; align-items:center; gap:12px; }}
.help__ic {{ width:44px; height:44px; border-radius:22px; background:#1A2540; display:flex; align-items:center; justify-content:center; flex-shrink:0; }}
.help__t {{ flex:1; display:flex; flex-direction:column; gap:3px; }}
.help__h {{ font-family:'Manrope',sans-serif; font-weight:800; font-size:14px; color:#FFFFFF; }}
.help__s {{ font-size:12px; color:#94A3B8; }}
.help__go {{ width:34px; height:34px; border-radius:17px; background:{OR}; display:flex; align-items:center; justify-content:center; flex-shrink:0; }}
.rl {{ padding:10px; border-radius:18px; background:#FFFFFF; border:1px solid {LINE}; box-shadow:0 4px 12px rgba(11,18,32,.04); display:flex; gap:12px; }}
.rl__ph {{ width:112px; height:122px; flex-shrink:0; border-radius:14px; background:{BG2}; position:relative; display:flex; align-items:center; justify-content:center; overflow:hidden; }}
.rl__ph img {{ width:96px; height:96px; object-fit:contain; mix-blend-mode:multiply; }}
.rl__in {{ position:absolute; left:6px; top:6px; padding:2px 7px 2px 5px; border-radius:6px; background:{GREEN}; color:#FFFFFF; font-size:10px; font-weight:700; display:flex; align-items:center; gap:3px; }}
.rl__b {{ flex:1; min-width:0; display:flex; flex-direction:column; }}
.rl__br {{ font-size:11px; font-weight:600; color:{MUTED}; }}
.rl__t {{ margin-top:2px; font-size:14px; line-height:19px; font-weight:700; color:{INK}; }}
.sps {{ margin-top:7px; display:flex; flex-wrap:wrap; gap:5px; }}
.sp {{ height:22px; padding:0 7px; border-radius:6px; background:{BG2}; font-size:11px; font-weight:500; color:{INK3}; display:flex; align-items:center; }}
.rl__ft {{ margin-top:auto; padding-top:8px; display:flex; align-items:flex-end; justify-content:space-between; gap:8px; }}
.rl__pr {{ display:flex; flex-direction:column; }}
.rl__sp {{ font-family:'Manrope',sans-serif; font-weight:800; font-size:16px; color:{INK}; }}
.rl__per {{ margin-top:-1px; font-size:11px; color:{INK3}; }}
.rl__btn {{ height:32px; padding:0 12px; border-radius:10px; background:{OR_SOFT}; color:{OR}; font-size:12.5px; font-weight:700; display:flex; align-items:center; gap:5px; }}
.rl__btn--rm {{ background:#FFFFFF; border:1px solid {LINE}; color:{INK3}; }}
</style></head><body>
{screens}</body></html>"""

open(OUT, "w").write(page)
print("wrote", OUT, len(page) // 1024, "KB")
