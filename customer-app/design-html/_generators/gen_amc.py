"""Generate design-html/07-amc.html — AMC plans (redesign 2026-12-08): orange header (back, title, subtitle, headline,
"Non-comprehensive IT support"), white stats strip with thin dividers, CHOOSE A PLAN underline tabs (Gold / Silver /
Bronze / Starter), one white plan block (name + "Most coverage", price + GST, tenure, key numbers row, ✓/✗ feature rows,
covered gadgets, extra call charge), BRANDS WE DEAL IN logo row, FAQ divider rows, sticky price + "Choose <plan>" bar.
Frames: 01 Gold (full page) · 02 Starter. Live data: amc_amc-plans.json, amc_brands.json, amc_faqs.json.
Same layout as lib/features/amc/amc_screen.dart.

Run: python3 -I gen_amc.py <generators dir> <out>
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
OR, OR2, OR_SOFT, LINE, LINE2, BG2, GREEN = "#FF6A00", "#FF8A1F", "#FFF4EC", "#EEF0F4", "#D5DBE5", "#F6F7F9", "#16A34A"

P = dict(re.findall(r"^  '(\w+)': '(.*)',$", open(APP + "lib/shared/widgets/app_icons_data.dart").read(), re.M))


def ic(name, size=20, color=INK2, sw=1.8, fill="none"):
    return (f'<svg width="{size}" height="{size}" viewBox="0 0 24 24" fill="{fill}" stroke="{color}" '
            f'stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round">{P[name]}</svg>')


def inr(v):
    s = str(int(round(float(v))))
    if len(s) > 3:
        head, tail, parts = s[:-3], s[-3:], []
        while len(head) > 2:
            parts.insert(0, head[-2:])
            head = head[:-2]
        if head:
            parts.insert(0, head)
        s = ",".join(parts) + "," + tail
    return "₹" + s


plans = json.load(open(f"{SP}/amc_amc-plans.json"))["data"]
brands = json.load(open(f"{SP}/amc_brands.json"))["data"][:6]
faqs = json.load(open(f"{SP}/amc_faqs.json"))["data"][:5]

STATS = [("office", "1K+", "B2B clients"), ("user", "2K+", "B2C clients"), ("wrench", "850+", "Engineers"), ("star", "14K+", "Partners")]
# ✓/✗ rows, same order as _features() in amc_screen.dart
BOOLS = [("OnSiteSupport", "On-site support"), ("DedicatedEngineer", "Dedicated engineer"), ("HealthReport", "Health report of all devices"),
         ("ReportHistory", "Service report history"), ("MultiLocationInSameCity", "Multiple locations in the same city"),
         ("DiscountOnRefurbished", "Discount on refurbished products")]


def devices(v):
    return re.sub(r"Unites?|Units?", "devices", re.sub(r"Upto", "Up to", v or "", flags=re.I), flags=re.I)


def first_num(v):  # "Upto 100 Unites" → "100"
    m = re.search(r"\d+", v or "")
    return m.group(0) if m else (v or "-")


def visit(v):  # "within 12 Hours" → "12 hrs", "between 24-48 Hours" → "24–48 hrs"
    n = re.findall(r"\d+", v or "")
    return "–".join(n) + " hrs" if n else (v or "-")


def extra(v):  # "3 Months, Total duration 15 Months" → "incl. 3 months extra"
    m = re.match(r"\s*(\d+)\s*(\w+)", v or "")
    return f"incl. {m.group(1)} {m.group(2).lower()} extra" if m and m.group(1) != "0" else ""


def plan_block(p, top):
    d = p["plan_details"]
    nums = [(first_num(d["CoveredDevices"]), "devices"), (first_num(d["TotalServiceCalls"]), "service calls"), (visit(d["EngineerVisitTime"]), "engineer visit")]
    num = "".join(f'<div class="n"><div class="h n__v">{v}</div><div class="n__l">{l}</div></div>' for v, l in nums)
    rows = "".join(
        f'<div class="fr">{ic("check" if d[k] == "true" else "x", 16, INK3 if d[k] == "true" else LINE2, 2.4)}<span class="{"" if d[k] == "true" else "off"}">{l}</span></div>'
        for k, l in BOOLS)
    ten = " · ".join(x for x in [f'{p["valid_for"]} months', extra(d["AdditionalTenure"])] if x)
    return (f'<div class="pb"><div class="pb__top"><div class="h pb__n">{p["plan_name"]}</div>' + ('<span class="pb__tag">Most coverage</span>' if top else "") + '</div>'
            f'<div class="pb__p"><span class="h pb__v">{inr(p["price"])}</span><span class="pb__g">+ GST</span></div><div class="pb__t">{ten}</div>'
            f'<div class="nums">{num}</div><div class="fl">{rows}</div>'
            f'<div class="cov"><span class="cov__l">Covers</span>{e(d["CoveredGadgets"])}</div>'
            f'<div class="cov"><span class="cov__l">Extra call</span>{inr(d["AdditionalChargePerCall"])} per call after the included calls</div></div>')


def screen(sel, full):
    p = plans[sel]
    tabs = "".join(f'<div class="tab{" tab--on" if i == sel else ""}">{x["plan_name"]}</div>' for i, x in enumerate(plans))
    stats = "".join(f'<div class="st"><div class="st__i">{ic(i, 15, OR, 2)}</div><div class="h st__v">{v}</div><div class="st__l">{l}</div></div>' for i, v, l in STATS)
    logos = "".join(f'<div class="bl"><div class="bl__c"><img src="{img(CDN + "brand_logo/" + quote(b["logo"]), 120)}" alt=""></div><div class="bl__t">{e(b["brand_name"].strip().title())}</div></div>' for b in brands)
    fq = "".join(f'<div class="fq"><div class="fq__q"><span>{e(f["title"])}</span>{ic("down", 16, MUTED, 2.2)}</div>'
                 + (f'<div class="fq__a">{e(re.sub("<[^>]+>", "", f["description"]))[:190]}</div>' if i == 0 else "") + '</div>' for i, f in enumerate(faqs))
    rest = (f'<div class="lb"><span>BRANDS WE DEAL IN</span><span class="lb__a">View all ›</span></div><div class="logos">{logos}</div>'
            f'<div class="lb"><span>FREQUENTLY ASKED</span></div><div class="blk">{fq}</div><div style="height:96px"></div>') if full else ""
    return (f'<div class="screen{"" if full else " fold"}"><div class="hdr"><div class="status"><span>9:41</span><span style="font-size:12px">●●● ▮</span></div>'
            f'<div class="top"><div class="circ">{ic("back", 20, INK, 2)}</div><div class="ttl"><div class="h ttl__h">AMC plans</div><div class="ttl__s">Annual maintenance for your IT</div></div></div>'
            f'<div class="hero"><div class="h hero__h">Exclusive discounts on AMC service packages</div>'
            f'<div class="hero__s">{ic("shield", 14, "#FFFFFF", 2)}Non-comprehensive IT support</div></div></div>'
            f'<div class="stats">{stats}</div>'
            f'<div class="lb"><span>CHOOSE A PLAN</span></div><div class="tabs">{tabs}</div>{plan_block(p, sel == 0)}{rest}'
            f'<div class="bar"><div class="bar__b"><div class="h bar__p">{inr(p["price"])} <span>+ GST</span></div><div class="bar__s">{p["plan_name"]} · {p["valid_for"]} months</div></div>'
            f'<div class="btn">Choose {p["plan_name"]}</div></div></div>')


CSS = f"""
* {{ margin:0; padding:0; box-sizing:border-box; }}
body {{ background:#E5E7EB; font-family:'Inter',sans-serif; color:{INK2}; -webkit-font-smoothing:antialiased; display:flex; justify-content:center; align-items:flex-start; gap:40px; padding:24px 0; }}
.col {{ display:flex; flex-direction:column; gap:10px; }}
.frame-title {{ font-size:13px; font-weight:700; letter-spacing:.6px; color:{INK3}; }}
.screen {{ width:390px; background:{BG2}; display:flex; flex-direction:column; overflow:hidden; position:relative; }}
.screen.fold {{ height:844px; }}
.screen > div {{ flex-shrink:0; }}
.h {{ font-family:'Manrope',sans-serif; font-weight:800; color:{INK}; }}
.hdr {{ background:linear-gradient(135deg,{OR} 0%,{OR2} 100%); padding-bottom:50px; display:flex; flex-direction:column; }}
.status {{ height:44px; padding:0 24px; display:flex; align-items:center; justify-content:space-between; font-weight:600; font-size:15px; color:#FFFFFF; }}
.top {{ padding:6px 16px 0; display:flex; align-items:center; gap:12px; }}
.circ {{ width:40px; height:40px; border-radius:20px; background:#FFFFFF; display:flex; align-items:center; justify-content:center; flex-shrink:0; }}
.ttl {{ display:flex; flex-direction:column; }}
.ttl__h {{ font-size:22px; line-height:27px; color:#FFFFFF; }}
.ttl__s {{ font-size:12.5px; color:rgba(255,255,255,.88); }}
.hero {{ padding:18px 16px 0; display:flex; flex-direction:column; gap:8px; }}
.hero__h {{ font-size:21px; line-height:27px; color:#FFFFFF; max-width:300px; }}
.hero__s {{ display:flex; align-items:center; gap:6px; font-size:12.5px; font-weight:600; color:rgba(255,255,255,.92); }}
.stats {{ margin:-34px 16px 0; background:#FFFFFF; border-radius:18px; box-shadow:0 10px 24px rgba(11,18,32,.08); display:flex; padding:14px 0 12px; }}
.st {{ flex:1; display:flex; flex-direction:column; align-items:center; }}
.st + .st {{ border-left:1px solid {LINE}; }}
.st__i {{ width:30px; height:30px; border-radius:15px; background:{OR_SOFT}; display:flex; align-items:center; justify-content:center; margin-bottom:6px; }}
.st__v {{ font-size:17px; line-height:22px; }}
.st__l {{ font-size:11px; color:{INK3}; }}
.lb {{ padding:20px 16px 8px; display:flex; justify-content:space-between; font-size:11.5px; font-weight:700; letter-spacing:.6px; color:{MUTED}; }}
.lb__a {{ letter-spacing:0; font-size:13px; color:{OR}; }}
.tabs {{ background:#FFFFFF; border-top:1px solid {LINE}; border-bottom:1px solid {LINE}; display:flex; padding:0 8px; }}
.tab {{ flex:1; height:46px; border-bottom:2.5px solid transparent; display:flex; align-items:center; justify-content:center; font-size:13.5px; font-weight:600; color:{INK3}; }}
.tab--on {{ color:{OR}; font-weight:700; border-bottom-color:{OR}; }}
.pb {{ background:#FFFFFF; border-bottom:1px solid {LINE}; padding:18px 16px; display:flex; flex-direction:column; }}
.pb__top {{ display:flex; align-items:center; gap:10px; }}
.pb__n {{ font-size:19px; }}
.pb__tag {{ font-size:12px; font-weight:700; color:{OR}; }}
.pb__p {{ margin-top:8px; display:flex; align-items:baseline; gap:6px; }}
.pb__v {{ font-size:30px; line-height:36px; }}
.pb__g {{ font-size:13px; color:{INK3}; }}
.pb__t {{ font-size:12.5px; color:{MUTED}; }}
.nums {{ margin-top:16px; border:1px solid {LINE}; border-radius:14px; display:flex; padding:12px 0; }}
.n {{ flex:1; display:flex; flex-direction:column; align-items:center; text-align:center; padding:0 6px; }}
.n + .n {{ border-left:1px solid {LINE}; }}
.n__v {{ font-size:16px; line-height:21px; }}
.n__l {{ font-size:11px; color:{MUTED}; }}
.fl {{ margin-top:14px; display:flex; flex-direction:column; gap:10px; }}
.fr {{ display:flex; align-items:center; gap:10px; font-size:13.5px; color:{INK}; }}
.fr .off {{ color:{MUTED}; }}
.cov {{ margin-top:12px; padding-top:12px; border-top:1px solid {LINE}; font-size:12.5px; line-height:18px; color:{INK3}; }}
.cov__l {{ display:block; font-size:11px; font-weight:700; letter-spacing:.4px; color:{MUTED}; text-transform:uppercase; margin-bottom:2px; }}
.logos {{ padding:2px 16px 0; display:flex; gap:14px; overflow:hidden; }}
.bl {{ width:64px; flex-shrink:0; display:flex; flex-direction:column; align-items:center; gap:6px; }}
.bl__c {{ width:64px; height:64px; border-radius:32px; background:#FFFFFF; border:1px solid {LINE}; display:flex; align-items:center; justify-content:center; overflow:hidden; }}
.bl__c img {{ width:44px; height:44px; object-fit:contain; }}
.bl__t {{ font-size:11.5px; color:{INK2}; }}
.blk {{ background:#FFFFFF; border-top:1px solid {LINE}; border-bottom:1px solid {LINE}; display:flex; flex-direction:column; }}
.fq {{ margin-left:16px; padding:14px 16px 14px 0; }}
.fq + .fq {{ border-top:1px solid {LINE}; }}
.fq__q {{ display:flex; gap:10px; font-size:14px; font-weight:600; color:{INK}; }}
.fq__q span {{ flex:1; }}
.fq__a {{ margin-top:6px; font-size:13px; line-height:19px; color:{INK3}; }}
.bar {{ position:absolute; left:0; right:0; bottom:0; background:#FFFFFF; border-top:1px solid {LINE}; padding:12px 16px 26px; display:flex; align-items:center; gap:12px; }}
.bar__b {{ flex:1; display:flex; flex-direction:column; }}
.bar__p {{ font-size:19px; line-height:24px; }}
.bar__p span {{ font-family:'Inter',sans-serif; font-size:12px; font-weight:500; color:{INK3}; }}
.bar__s {{ font-size:11.5px; color:{MUTED}; }}
.btn {{ height:50px; padding:0 26px; border-radius:14px; background:{OR}; color:#FFFFFF; font-size:15px; font-weight:700; display:flex; align-items:center; }}
"""

page = f"""<!doctype html><html><head><meta charset="utf-8">
<meta name="viewport" content="width=390">
<title>FixPapa App — AMC plans</title>
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&family=Manrope:wght@600;700;800&display=swap" rel="stylesheet">
<style>{CSS}</style></head><body>
<div class="col"><div class="frame-title">01 · GOLD — FULL PAGE</div>{screen(0, True)}</div>
<div class="col"><div class="frame-title">02 · STARTER</div>{screen(3, False)}</div>
</body></html>"""

open(OUT, "w").write(page)
print("wrote", OUT, len(page) // 1024, "KB")
