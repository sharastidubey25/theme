"""Generate design-html/33-service-centres.html — Service centres (redesign 2026-12-08): orange header (back, title,
'N authorised centres'), white filter strip with two picker links (Brand / Category), count line, white block of centre
rows (name, brand · what it handles, pin + address, Call / Directions / Email text actions).
Frames: 01 all · 02 brand = HP. Live data: sc_list.json, sc_hp.json. Same layout as
lib/features/service_centers/service_centers_screen.dart.

Run: python3 -I gen_service_centres.py <generators dir> <out>
Figma-safe: flexbox only, no pseudo elements / sticky / line-clamp.
"""
import html
import json
import re
import sys

SP, OUT = sys.argv[1], sys.argv[2]
APP = "/home/sharasti/theme/customer-app/"
e = html.escape
INK, INK2, INK3, MUTED = "#0B1220", "#1E293B", "#475569", "#94A3B8"
OR, OR2, LINE, LINE2, BG2 = "#FF6A00", "#FF8A1F", "#EEF0F4", "#D5DBE5", "#F6F7F9"
P = dict(re.findall(r"^  '(\w+)': '(.*)',$", open(APP + "lib/shared/widgets/app_icons_data.dart").read(), re.M))


def ic(name, size=20, color=INK2, sw=1.8):
    return (f'<svg width="{size}" height="{size}" viewBox="0 0 24 24" fill="none" stroke="{color}" '
            f'stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round">{P[name]}</svg>')


def deals(v):  # same cleanup as _deals() in the Dart screen
    parts = [re.sub(r"Repairr", "Repair", x.strip()) for x in (v or "").split(",") if x.strip()]
    return ", ".join(parts[:3]) + (f" +{len(parts) - 3} more" if len(parts) > 3 else "")


def unique(items):  # the API repeats some centres; same name + address shown once
    seen, out = set(), []
    for s in items:
        k = (s["service_center_name"].strip().lower(), re.sub(r"\s+", " ", s["service_center_address"]).strip().lower())
        if k not in seen:
            seen.add(k)
            out.append(s)
    return out


def row(s):
    addr = re.sub(r"\s+", " ", s["service_center_address"].replace("\xa0", " ")).strip()
    acts = [("phone", "Call"), ("map", "Directions")] + ([("mail", "Email")] if s.get("service_center_email") else [])
    a = "".join(f'<span class="act">{ic(i, 15, OR, 2)}{l}</span>' for i, l in acts)
    return (f'<div class="r"><div class="r__n">{e(s["service_center_name"].strip())}</div>'
            f'<div class="r__m">{e(s["service_center_brand"].strip())} · {e(deals(s["service_center_deals_in"]))}</div>'
            f'<div class="r__a">{ic("pin", 15, MUTED, 2)}<span>{e(addr)}</span></div><div class="acts">{a}</div></div>')


def screen(fixture, brand):
    d = json.load(open(f"{SP}/{fixture}"))["data"]
    total = d["paginator"]["totalItems"]
    rows = "".join(row(s) for s in unique(d["items"])[:5])
    pick = lambda label, val: (f'<div class="pk{" pk--on" if val else ""}"><span class="pk__l">{label}</span>'
                               f'<span class="pk__v">{val or "All"}</span>{ic("down", 14, OR if val else INK3, 2.2)}</div>')
    return (f'<div class="screen"><div class="hdr"><div class="status"><span>9:41</span><span style="font-size:12px">●●● ▮</span></div>'
            f'<div class="top"><div class="circ">{ic("back", 20, INK, 2)}</div><div><div class="h ttl">Service centres</div>'
            f'<div class="sub">Authorised brand service centres</div></div></div></div>'
            f'<div class="fs">{pick("Brand", brand)}<div class="vd"></div>{pick("Category", "")}</div>'
            f'<div class="cnt"><span>{total} centre{"s" if total != 1 else ""}{" for " + brand if brand else ""}</span>'
            + ('<span class="clr">Clear</span>' if brand else "") + f'</div><div class="blk">{rows}</div></div>')


CSS = f"""
* {{ margin:0; padding:0; box-sizing:border-box; }}
body {{ background:#E5E7EB; font-family:'Inter',sans-serif; color:{INK2}; -webkit-font-smoothing:antialiased; display:flex; justify-content:center; align-items:flex-start; gap:40px; padding:24px 0; }}
.col {{ display:flex; flex-direction:column; gap:10px; }}
.frame-title {{ font-size:13px; font-weight:700; letter-spacing:.6px; color:{INK3}; }}
.screen {{ width:390px; height:844px; background:{BG2}; display:flex; flex-direction:column; overflow:hidden; }}
.screen > div {{ flex-shrink:0; }}
.h {{ font-family:'Manrope',sans-serif; font-weight:800; color:{INK}; }}
.hdr {{ background:linear-gradient(135deg,{OR} 0%,{OR2} 100%); padding-bottom:20px; display:flex; flex-direction:column; }}
.status {{ height:44px; padding:0 24px; display:flex; align-items:center; justify-content:space-between; font-weight:600; font-size:15px; color:#FFFFFF; }}
.top {{ padding:6px 16px 0; display:flex; align-items:center; gap:12px; }}
.circ {{ width:40px; height:40px; border-radius:20px; background:#FFFFFF; display:flex; align-items:center; justify-content:center; flex-shrink:0; }}
.ttl {{ font-size:22px; line-height:27px; color:#FFFFFF; }}
.sub {{ font-size:12.5px; color:rgba(255,255,255,.88); }}
.fs {{ background:#FFFFFF; border-bottom:1px solid {LINE}; display:flex; align-items:center; height:52px; }}
.vd {{ width:1px; height:24px; background:{LINE}; }}
.pk {{ flex:1; padding:0 16px; display:flex; align-items:center; gap:6px; font-size:13.5px; }}
.pk__l {{ color:{MUTED}; }}
.pk__v {{ flex:1; font-weight:600; color:{INK}; }}
.pk--on .pk__v {{ color:{OR}; }}
.cnt {{ padding:16px 16px 8px; display:flex; justify-content:space-between; font-size:12.5px; color:{MUTED}; }}
.clr {{ font-weight:700; color:{OR}; }}
.blk {{ background:#FFFFFF; border-top:1px solid {LINE}; border-bottom:1px solid {LINE}; display:flex; flex-direction:column; }}
.r {{ margin-left:16px; padding:14px 16px 14px 0; display:flex; flex-direction:column; }}
.r + .r {{ border-top:1px solid {LINE}; }}
.r__n {{ font-size:14.5px; font-weight:700; color:{INK}; }}
.r__m {{ margin-top:2px; font-size:12px; color:{MUTED}; }}
.r__a {{ margin-top:8px; display:flex; gap:6px; font-size:13px; line-height:18px; color:{INK3}; }}
.r__a svg {{ flex-shrink:0; margin-top:2px; }}
.acts {{ margin-top:10px; display:flex; gap:20px; }}
.act {{ display:flex; align-items:center; gap:5px; font-size:13px; font-weight:700; color:{OR}; }}
"""

page = f"""<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=390">
<title>FixPapa App — Service centres</title>
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&family=Manrope:wght@600;700;800&display=swap" rel="stylesheet">
<style>{CSS}</style></head><body>
<div class="col"><div class="frame-title">01 · ALL CENTRES</div>{screen("sc_list.json", "")}</div>
<div class="col"><div class="frame-title">02 · BRAND = HP</div>{screen("sc_hp.json", "HP")}</div>
</body></html>"""
open(OUT, "w").write(page)
print("wrote", OUT, len(page) // 1024, "KB")
