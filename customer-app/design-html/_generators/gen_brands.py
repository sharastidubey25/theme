"""Generate design-html/32-brands.html — All brands (redesign 2026-12-08): orange header (back, 'All brands', 'N brands',
white search field), POPULAR BRANDS 4-col logo circles (is_highlighted), A–Z grouped white blocks of rows (logo tile,
name, 'Warranty ↗' link when product_warranty_link, chevron → products). Frames: 01 browse · 02 searching "de".
Live data: brands_all.json. Same layout as lib/features/shop/brands_screen.dart.

Run: python3 -I gen_brands.py <generators dir> <out>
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
CDN = "https://cdn.fixpapa.com/brand_logo/"
e = html.escape
INK, INK2, INK3, MUTED = "#0B1220", "#1E293B", "#475569", "#94A3B8"
OR, OR2, LINE, LINE2, BG2 = "#FF6A00", "#FF8A1F", "#EEF0F4", "#D5DBE5", "#F6F7F9"
P = dict(re.findall(r"^  '(\w+)': '(.*)',$", open(APP + "lib/shared/widgets/app_icons_data.dart").read(), re.M))


def ic(name, size=20, color=INK2, sw=1.8):
    return (f'<svg width="{size}" height="{size}" viewBox="0 0 24 24" fill="none" stroke="{color}" '
            f'stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round">{P[name]}</svg>')


brands = [dict(b, brand_name=b["brand_name"].strip()) for b in json.load(open(f"{SP}/brands_all.json"))["data"]]
brands.sort(key=lambda b: b["brand_name"].lower())
logo = {b["brand_name"]: img(CDN + quote(b["logo"]), 120) for b in brands if b.get("logo")}


def row(b):
    w = f'<span class="wl">{ic("shield", 13, OR, 2)}Warranty</span>' if b.get("product_warranty_link") else ""
    return (f'<div class="r"><div class="lg"><img src="{logo.get(b["brand_name"], "")}" alt=""></div>'
            f'<div class="r__in"><span class="r__n">{e(b["brand_name"])}</span>{w}{ic("right", 16, LINE2, 2.2)}</div></div>')


def groups(lst):
    out, cur = "", None
    for b in lst:
        k = b["brand_name"][0].upper()
        k = k if k.isalpha() else "#"
        if k != cur:
            out += ("</div>" if cur else "") + f'<div class="lb">{k}</div><div class="blk">'
            cur = k
        out += row(b)
    return out + ("</div>" if cur else "")


def screen(q):
    shown = [b for b in brands if q.lower() in b["brand_name"].lower()]
    box = (f'<div class="sb">{ic("search", 18, INK3 if q else MUTED, 2)}<span class="{"" if q else "ph"}">{e(q) if q else "Search 90+ brands"}</span>'
           + (ic("x", 16, MUTED, 2.4) if q else "") + "</div>")
    if q:
        body = f'<div class="cnt">{len(shown)} brands match “{e(q)}”</div>' + groups(shown)
    else:
        pop = [b for b in brands if b["is_highlighted"] == 1][:8]
        tiles = "".join(f'<div class="pt"><div class="pt__c"><img src="{logo.get(b["brand_name"], "")}" alt=""></div><div class="pt__t">{e(b["brand_name"])}</div></div>' for b in pop)
        body = f'<div class="lb">POPULAR BRANDS</div><div class="pop">{tiles}</div>' + groups(brands)
    return (f'<div class="screen"><div class="hdr"><div class="status"><span>9:41</span><span style="font-size:12px">●●● ▮</span></div>'
            f'<div class="top"><div class="circ">{ic("back", 20, INK, 2)}</div><div><div class="h ttl">All brands</div><div class="sub">{len(brands)} brands · tap to see products</div></div></div>{box}</div>'
            f'{body}</div>')


CSS = f"""
* {{ margin:0; padding:0; box-sizing:border-box; }}
body {{ background:#E5E7EB; font-family:'Inter',sans-serif; color:{INK2}; -webkit-font-smoothing:antialiased; display:flex; justify-content:center; align-items:flex-start; gap:40px; padding:24px 0; }}
.col {{ display:flex; flex-direction:column; gap:10px; }}
.frame-title {{ font-size:13px; font-weight:700; letter-spacing:.6px; color:{INK3}; }}
.screen {{ width:390px; height:844px; background:{BG2}; display:flex; flex-direction:column; overflow:hidden; }}
.screen > div {{ flex-shrink:0; }}
.h {{ font-family:'Manrope',sans-serif; font-weight:800; color:{INK}; }}
.hdr {{ background:linear-gradient(135deg,{OR} 0%,{OR2} 100%); padding-bottom:16px; display:flex; flex-direction:column; }}
.status {{ height:44px; padding:0 24px; display:flex; align-items:center; justify-content:space-between; font-weight:600; font-size:15px; color:#FFFFFF; }}
.top {{ padding:6px 16px 0; display:flex; align-items:center; gap:12px; }}
.circ {{ width:40px; height:40px; border-radius:20px; background:#FFFFFF; display:flex; align-items:center; justify-content:center; flex-shrink:0; }}
.ttl {{ font-size:22px; line-height:27px; color:#FFFFFF; }}
.sub {{ font-size:12.5px; color:rgba(255,255,255,.88); }}
.sb {{ margin:14px 16px 0; height:44px; border-radius:22px; background:#FFFFFF; padding:0 14px 0 16px; display:flex; align-items:center; gap:10px; font-size:15px; color:{INK}; }}
.sb span {{ flex:1; }}
.sb .ph {{ font-size:14px; color:{MUTED}; }}
.lb {{ padding:18px 16px 8px; font-size:11.5px; font-weight:700; letter-spacing:.6px; color:{MUTED}; }}
.cnt {{ padding:14px 16px 0; font-size:12.5px; color:{MUTED}; }}
.pop {{ background:#FFFFFF; border-top:1px solid {LINE}; border-bottom:1px solid {LINE}; display:flex; flex-wrap:wrap; padding:14px 8px 4px; }}
.pt {{ width:25%; display:flex; flex-direction:column; align-items:center; gap:6px; margin-bottom:12px; }}
.pt__c {{ width:56px; height:56px; border-radius:28px; border:1px solid {LINE}; background:#FFFFFF; display:flex; align-items:center; justify-content:center; overflow:hidden; }}
.pt__c img {{ width:40px; height:40px; object-fit:contain; }}
.pt__t {{ font-size:11.5px; color:{INK2}; max-width:80px; overflow:hidden; white-space:nowrap; text-overflow:ellipsis; }}
.blk {{ background:#FFFFFF; border-top:1px solid {LINE}; border-bottom:1px solid {LINE}; display:flex; flex-direction:column; }}
.r {{ height:56px; padding-left:16px; display:flex; align-items:center; gap:12px; }}
.lg {{ width:40px; height:40px; border-radius:10px; border:1px solid {LINE}; display:flex; align-items:center; justify-content:center; overflow:hidden; flex-shrink:0; }}
.lg img {{ width:30px; height:30px; object-fit:contain; }}
.r__in {{ flex:1; height:100%; padding-right:16px; display:flex; align-items:center; gap:10px; }}
.r + .r .r__in {{ border-top:1px solid {LINE}; }}
.r__n {{ flex:1; font-size:14px; font-weight:500; color:{INK}; overflow:hidden; white-space:nowrap; text-overflow:ellipsis; }}
.wl {{ display:flex; align-items:center; gap:3px; font-size:12px; font-weight:600; color:{OR}; }}
"""

page = f"""<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=390">
<title>FixPapa App — All brands</title>
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&family=Manrope:wght@600;700;800&display=swap" rel="stylesheet">
<style>{CSS}</style></head><body>
<div class="col"><div class="frame-title">01 · ALL BRANDS</div>{screen("")}</div>
<div class="col"><div class="frame-title">02 · SEARCHING “DE”</div>{screen("de")}</div>
</body></html>"""
open(OUT, "w").write(page)
print("wrote", OUT, len(page) // 1024, "KB")
