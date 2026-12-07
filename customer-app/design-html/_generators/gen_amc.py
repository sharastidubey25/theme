"""Generate design-html/07-amc.html — AMC plans (same layout as lib/features/amc/amc_screen.dart).

Run: python3 -I gen_amc.py <generators dir> <out.html>
Live data saved beside this script: amc.json (amc/amc-plans), brands_hl.json (master/brands?highlighted=1),
faq_amc.json (master/faqs?searchFilter=AMC). Figma-safe: images inlined, flexbox only.
"""
import json
import re
import sys
from urllib.parse import quote

sys.path.insert(0, sys.argv[1])
from figma_safe import img  # noqa: E402

SP, OUT = sys.argv[1], sys.argv[2]
APP = "/home/sharasti/theme/customer-app/"
CDN = "https://cdn.fixpapa.com/brand_logo/"

INK, INK2, INK3, MUTED = "#0B1220", "#1E293B", "#475569", "#94A3B8"
OR, OR2, OR_SOFT, LINE, BG2, GREEN = "#FF6A00", "#FF8A1F", "#FFF4EC", "#EEF0F4", "#F6F7F9", "#16A34A"
ICONS = dict(re.findall(r"^\s*'([a-z0-9-]+)':\s*'(.*?)',\s*$", open(APP + "lib/shared/widgets/app_icons_data.dart").read(), re.M))


def ic(name, size=20, color=INK2, sw=2.0):
    return (f'<svg width="{size}" height="{size}" viewBox="0 0 24 24" fill="none" stroke="{color}" stroke-width="{sw}" '
            f'stroke-linecap="round" stroke-linejoin="round">{ICONS[name]}</svg>')


def data(f):
    d = json.load(open(f"{SP}/{f}"))["data"]
    return d["items"] if isinstance(d, dict) and "items" in d else d


PLANS, BRANDS, FAQS = data("amc.json"), data("brands_hl.json"), data("faq_amc.json")
STATS = [("1K+", "B2B clients"), ("2K+", "B2C clients"), ("850+", "Engineers"), ("14K+", "Partners"), ("500+", "Brands")]


def devices(v):  # same as _devices() in amc_screen.dart
    v = re.sub(r"Upto", "Up to", v or "", flags=re.I)
    return re.sub(r"Unites?|Units?", "devices", v, flags=re.I)


def inr(v):
    s = str(int(v))
    if len(s) > 3:
        head, tail, parts = s[:-3], s[-3:], []
        while len(head) > 2:
            parts.insert(0, head[-2:])
            head = head[:-2]
        if head:
            parts.insert(0, head)
        s = ",".join(parts) + "," + tail
    return "₹" + s


def plan_card(p, top):
    d = p["plan_details"]
    ded = d.get("DedicatedEngineer") == "true"
    feats = [(True, devices(d.get("CoveredDevices"))), (True, d.get("TotalServiceCalls", "")),
             (True, "Engineer visit " + d.get("EngineerVisitTime", "").lower()), (ded, "Dedicated engineer" if ded else "No dedicated engineer")]
    rows = "".join(f'<div class="pf{"" if ok else " off"}">{ic("check" if ok else "x", 16, GREEN if ok else MUTED, 2.6)}<span>{t}</span></div>' for ok, t in feats)
    badge = '<div class="pc__badge">Most coverage</div>' if top else ""
    return (f'<div class="pc{" top" if top else ""}"><div class="pc__hd"><div class="h pc__n">{p["plan_name"]}</div>{badge}</div>'
            f'<div class="pc__pr"><span class="h">{inr(p["price"])}</span><i>+ GST</i></div><div class="pc__m">{p["valid_for"]} months</div>'
            f'<div class="pc__hr"></div>{rows}<div class="pc__sp"></div><div class="btn">Choose plan</div><div class="pc__link">View all details</div></div>')


def brand(b):
    return (f'<div class="br"><div class="br__c"><img src="{img(CDN + quote(b["logo"]), 120)}" alt=""></div>'
            f'<div class="br__t">{b["brand_name"].strip()}</div></div>')


def faq(q, open_=False):
    a = f'<div class="fq__a">{q["description"]}</div>' if open_ else ""
    return (f'<div class="fq{" on" if open_ else ""}"><div class="fq__r"><div class="fq__q">{q["title"]}</div>'
            f'<div class="fq__c">{ic("minus" if open_ else "plus", 14, OR, 2.6)}</div></div>{a}</div>')


STATUS = '<div class="status"><span>9:41</span><span style="font-size:12px">●●● ▮</span></div>'
HEADER = f"""<div class="hdr">{STATUS}
  <div class="bar"><div class="back">{ic("back", 20, INK, 2)}</div><div class="h bar__t">AMC plans</div></div>
  <div class="hero"><div class="hero__card"><img src="{img(APP + 'assets/images/banners/amc.jpg', 300)}" alt=""></div>
    <div class="hero__txt"><div class="h hero__h">Exclusive discounts<br>on AMC service<br>packages</div><div class="tag">Non-comprehensive IT support</div></div></div>
</div>"""


def page_body(open_faq=-1):
    stats = "".join(f'<div class="st"><div class="h st__v">{v}</div><div class="st__l">{l}</div></div>' for v, l in STATS)
    plans = "".join(plan_card(p, i == 0) for i, p in enumerate(PLANS))
    brands = "".join(brand(b) for b in BRANDS)
    faqs = "".join(faq(q, i == open_faq) for i, q in enumerate(FAQS[:4])) + f'<div class="fq__all">View all {len(FAQS)} questions{ic("down", 15, INK, 2.2)}</div>'
    return (f'{HEADER}<div class="stats">{stats}</div>'
            f'<div class="sec"><div class="h sec__t">Prepaid plans</div><div class="sec__s">Service packages · non-comprehensive IT support</div></div>'
            f'<div class="plans">{plans}</div>'
            f'<div class="sec sec--row"><div class="h sec__t">Brands we deal in</div><div class="sec__a">View all</div></div><div class="brs">{brands}</div>'
            f'<div class="sec"><div class="h sec__t">Frequently asked questions</div></div><div class="faqs">{faqs}</div><div style="height:32px"></div>')


CSS = f"""
* {{ margin:0; padding:0; box-sizing:border-box; }}
body {{ background:#E5E7EB; font-family:'Inter',sans-serif; color:{INK2}; -webkit-font-smoothing:antialiased; display:flex; align-items:flex-start; justify-content:center; gap:40px; padding:24px 0; }}
.col {{ display:flex; flex-direction:column; }}
.cap {{ width:390px; font:600 12px/1 'JetBrains Mono',monospace; color:{INK3}; letter-spacing:.06em; margin-bottom:10px; }}
.screen {{ width:390px; background:#FFFFFF; display:flex; flex-direction:column; position:relative; overflow:hidden; }}
.h {{ font-family:'Manrope',sans-serif; font-weight:800; color:{INK}; }}
.status {{ height:44px; padding:0 8px; display:flex; align-items:center; justify-content:space-between; font-weight:600; font-size:15px; color:{INK}; }}
.hdr {{ background:linear-gradient(135deg,#FFF1E6 0%,#FFDDC2 100%); padding:0 16px 20px; display:flex; flex-direction:column; }}
.bar {{ margin-top:6px; display:flex; align-items:center; gap:12px; }}
.back {{ width:40px; height:40px; border-radius:20px; background:#FFFFFF; border:1px solid #FFD3B0; display:flex; align-items:center; justify-content:center; }}
.bar__t {{ font-size:17px; color:{INK}; }}
.hero {{ height:150px; position:relative; }}
.hero__card {{ position:absolute; right:0; top:16px; width:132px; height:112px; border-radius:18px; border:3px solid #FFFFFF; overflow:hidden; transform:rotate(3deg); box-shadow:0 8px 18px rgba(122,46,0,.12); }}
.hero__card img {{ width:100%; height:100%; object-fit:cover; }}
.hero__txt {{ position:relative; padding-top:18px; display:flex; flex-direction:column; align-items:flex-start; }}
.hero__h {{ font-size:22px; line-height:28px; color:{INK}; }}
.tag {{ margin-top:10px; padding:5px 10px; border-radius:20px; background:#FFFFFF; font-size:12px; font-weight:600; color:{OR}; }}

.stats {{ margin-top:16px; display:flex; gap:10px; padding:0 16px; overflow:hidden; }}
.st {{ width:104px; height:74px; flex-shrink:0; border-radius:16px; background:{OR_SOFT}; padding:0 12px; display:flex; flex-direction:column; justify-content:center; }}
.st__v {{ font-size:20px; color:{OR}; }}
.st__l {{ font-size:12px; font-weight:500; color:{INK2}; }}

.sec {{ padding:26px 16px 14px; }}
.sec--row {{ display:flex; align-items:flex-end; padding-top:24px; }}
.sec--row .sec__t {{ flex:1; }}
.sec__t {{ font-size:18px; line-height:24px; }}
.sec__s {{ margin-top:2px; font-size:12.5px; color:{INK3}; }}
.sec__a {{ font-size:13px; font-weight:600; color:{OR}; }}

.plans {{ display:flex; gap:12px; padding:4px 16px 8px; overflow:hidden; }}
.pc {{ width:252px; height:316px; flex-shrink:0; padding:16px; border-radius:20px; background:#FFFFFF; border:1px solid {LINE}; box-shadow:0 6px 14px rgba(11,18,32,.06); display:flex; flex-direction:column; }}
.pc.top {{ background:{OR_SOFT}; border:1.6px solid {OR}; }}
.pc__hd {{ display:flex; align-items:center; }}
.pc__n {{ flex:1; font-size:18px; }}
.pc__badge {{ padding:3px 8px; border-radius:8px; background:{OR}; color:#FFFFFF; font-size:10.5px; font-weight:700; }}
.pc__pr {{ margin-top:8px; display:flex; align-items:flex-end; gap:6px; }}
.pc__pr .h {{ font-size:26px; line-height:30px; }}
.pc__pr i {{ font-style:normal; font-size:12px; color:{INK3}; padding-bottom:4px; }}
.pc__m {{ font-size:12.5px; font-weight:500; color:{INK3}; }}
.pc__hr {{ height:1px; background:{LINE}; margin:12px 0; }}
.pf {{ display:flex; align-items:flex-start; gap:8px; margin-bottom:8px; font-size:12.5px; line-height:17px; color:{INK2}; }}
.pf.off {{ color:{MUTED}; }}
.pc__sp {{ flex:1; }}
.btn {{ height:44px; border-radius:14px; background:{OR}; color:#FFFFFF; font-weight:600; font-size:13.5px; display:flex; align-items:center; justify-content:center; }}
.pc__link {{ margin-top:8px; text-align:center; font-size:12.5px; font-weight:600; color:{OR}; }}

.brs {{ display:flex; gap:14px; padding:2px 16px 0; overflow:hidden; }}
.br {{ width:68px; flex-shrink:0; display:flex; flex-direction:column; align-items:center; gap:8px; }}
.br__c {{ width:68px; height:68px; border-radius:34px; background:#FFFFFF; border:1px solid {LINE}; box-shadow:0 6px 16px rgba(11,18,32,.07); padding:12px; display:flex; align-items:center; justify-content:center; }}
.br__c img {{ width:100%; height:100%; object-fit:contain; border-radius:22px; }}
.br__t {{ font-size:12.5px; font-weight:500; color:{INK}; white-space:nowrap; }}

.faqs {{ margin:0 16px; display:flex; flex-direction:column; align-items:center; }}
.fq {{ width:100%; margin-bottom:8px; padding:12px 12px 12px 14px; border-radius:14px; background:{BG2}; border:1px solid {BG2}; }}
.fq.on {{ background:#FFFFFF; border-color:#FFD3B0; }}
.fq__r {{ display:flex; align-items:flex-start; gap:10px; }}
.fq__q {{ flex:1; padding-top:3px; font-size:13.5px; line-height:19px; font-weight:600; color:{INK}; }}
.fq__c {{ width:26px; height:26px; border-radius:13px; background:{OR_SOFT}; display:flex; align-items:center; justify-content:center; flex-shrink:0; }}
.fq__a {{ margin-top:8px; font-size:13px; line-height:19px; color:{INK3}; }}
.fq__all {{ margin-top:4px; height:38px; padding:0 16px; border-radius:19px; border:1px solid #D5DBE5; display:flex; align-items:center; gap:6px; font-size:13px; font-weight:600; color:{INK}; }}
"""

frames = [("01 · AMC PLANS", page_body()), ("02 · FAQ OPEN", page_body(open_faq=0))]
page = (f'<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=390"><title>FixPapa App — AMC plans</title>'
        f'<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&family=Manrope:wght@600;700;800&family=JetBrains+Mono:wght@600&display=swap" rel="stylesheet">'
        f'<style>{CSS}</style></head><body>'
        + "".join(f'<div class="col"><div class="cap">{c}</div><div class="screen">{b}</div></div>' for c, b in frames) + "</body></html>")
open(OUT, "w").write(page)
print("wrote", OUT, len(page) // 1024, "KB")
