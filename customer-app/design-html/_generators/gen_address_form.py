"""Generate design-html/27-address-form.html — Add / edit address & firm branch (MINIMAL): orange header, white
"Use my current location" row, ADDRESS block of borderless input rows (label above value, inset dividers, counter,
red errors), State / City picker rows (chevron → search sheet), Pincode, default-address switch, sticky save button.
Frames: 01 new address (location filled) · 02 edit with errors · 03 firm branch. SAMPLE data.
Same layout as lib/features/account/address_form_screen.dart (also used by booking "Add new address" and checkout).

Run: python3 -I gen_address_form.py <generators dir> <out>
Figma-safe: flexbox only, no pseudo elements / sticky / line-clamp.
"""
import re
import sys

SP, OUT = sys.argv[1], sys.argv[2]
APP = "/home/sharasti/theme/customer-app/"

INK, INK2, INK3, MUTED = "#0B1220", "#1E293B", "#475569", "#94A3B8"
OR, OR2, OR_SOFT, LINE, LINE2, BG2, RED = "#FF6A00", "#FF8A1F", "#FFF4EC", "#EEF0F4", "#D5DBE5", "#F6F7F9", "#DC2626"

P = dict(re.findall(r"^  '(\w+)': '(.*)',$", open(APP + "lib/shared/widgets/app_icons_data.dart").read(), re.M))


def ic(name, size=20, color=INK2, sw=1.8, fill="none"):
    return (f'<svg width="{size}" height="{size}" viewBox="0 0 24 24" fill="{fill}" stroke="{color}" '
            f'stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round">{P[name]}</svg>')


def field(label, value="", hint="", counter="", error="", optional=False, pick=False):
    lab = f'{label}' + (' <span class="opt">· optional</span>' if optional else "")
    v = value or hint
    return (f'<div class="r"><div class="r__in"><div class="f__top"><span class="f__l">{lab}</span>'
            + (f'<span class="f__c">{counter}</span>' if counter else "") + '</div>'
            f'<div class="f__row"><div class="f__v{"" if value else " hint"}">{v}</div>'
            + (ic("down", 16, MUTED, 2.2) if pick else "") + '</div>'
            + (f'<div class="f__e">{error}</div>' if error else "") + '</div></div>')


def screen(title, sub, rows, btn, loc_sub, default=None):
    return (f'<div class="hdr"><div class="status"><span>9:41</span><span style="font-size:12px">●●● ▮</span></div>'
            f'<div class="top"><div class="circ">{ic("back", 20, INK, 2)}</div><div class="ttl"><div class="h ttl__h">{title}</div><div class="ttl__s">{sub}</div></div></div></div>'
            f'<div class="scroll"><div class="loc"><div class="loc__ic">{ic("locate", 18, OR, 2)}</div><div class="loc__b"><div class="loc__t">Use my current location</div>'
            f'<div class="loc__s">{loc_sub}</div></div>{ic("right", 16, LINE2, 2.2)}</div>'
            '<div class="lb">ADDRESS</div><div class="blk">' + "".join(rows) + '</div>'
            + (f'<div class="blk mt"><div class="r"><div class="r__in sw__row"><div class="sw__b"><span class="sw__t">Set as default address</span>'
               f'<span class="sw__s">Picked first next time you book or buy</span></div><span class="sw{" on" if default else ""}"><span class="sw__k"></span></span></div></div></div>'
               if default is not None else "") + '</div>'
            f'<div class="foot"><div class="btn">{ic("check", 18, "#FFFFFF", 2.4)}{btn}</div></div>')


s1 = screen("Add address", "Saved for faster bookings", [
    field("Full address", "Flat 204, Sunrise Apartments", counter="28/36"),
    field("Landmark / street", "Near Treasure Island Mall", optional=True),
    field("State", "Madhya Pradesh", pick=True),
    field("City", "Indore", pick=True),
    field("Pincode", "452001"),
], "Add address", "Location found · MG Road, Indore", default=True)

s2 = screen("Update address", "Saved addresses", [
    field("Full address", "Shop 14, Treasure Island", counter="24/36"),
    field("Landmark / street", hint="e.g. Near City Mall", optional=True),
    field("State", "Madhya Pradesh", pick=True),
    field("City", hint="Select city", pick=True, error="Please select the city"),
    field("Pincode", hint="6-digit pincode", error="Please enter pincode"),
], "Save changes", "Fills the address for you", default=False)

s3 = screen("Add firm branch", "Firm branches", [
    field("Firm name", "Verma Traders — Bhopal"),
    field("Full address", "2nd floor, DB City, MP Nagar", counter="28/36"),
    field("Landmark / street", hint="e.g. Near City Mall", optional=True),
    field("State", "Madhya Pradesh", pick=True),
    field("City", "Bhopal", pick=True),
    field("Pincode", "462011"),
], "Add branch", "Fills the address for you")

CSS = f"""
* {{ margin:0; padding:0; box-sizing:border-box; }}
body {{ background:#E5E7EB; font-family:'Inter',sans-serif; color:{INK2}; -webkit-font-smoothing:antialiased; display:flex; justify-content:center; align-items:flex-start; gap:40px; padding:24px 0; }}
.col {{ display:flex; flex-direction:column; gap:10px; }}
.frame-title {{ font-size:13px; font-weight:700; letter-spacing:.6px; color:{INK3}; }}
.screen {{ width:390px; height:844px; background:{BG2}; display:flex; flex-direction:column; overflow:hidden; }}
.h {{ font-family:'Manrope',sans-serif; font-weight:800; color:{INK}; }}
.hdr {{ flex-shrink:0; background:linear-gradient(135deg,{OR} 0%,{OR2} 100%); padding-bottom:18px; display:flex; flex-direction:column; }}
.status {{ height:44px; padding:0 24px; display:flex; align-items:center; justify-content:space-between; font-weight:600; font-size:15px; color:#FFFFFF; }}
.top {{ padding:6px 16px 0; display:flex; align-items:center; gap:12px; }}
.circ {{ width:40px; height:40px; border-radius:20px; background:#FFFFFF; display:flex; align-items:center; justify-content:center; flex-shrink:0; }}
.ttl {{ display:flex; flex-direction:column; }}
.ttl__h {{ font-size:22px; line-height:27px; color:#FFFFFF; }}
.ttl__s {{ font-size:12.5px; color:rgba(255,255,255,.88); }}
.scroll {{ flex:1; overflow:hidden; display:flex; flex-direction:column; }}
.scroll > div {{ flex-shrink:0; }}
.loc {{ margin-top:12px; background:#FFFFFF; border-top:1px solid {LINE}; border-bottom:1px solid {LINE}; padding:12px 16px; display:flex; align-items:center; gap:12px; }}
.loc__ic {{ width:36px; height:36px; border-radius:18px; background:{OR_SOFT}; display:flex; align-items:center; justify-content:center; flex-shrink:0; }}
.loc__b {{ flex:1; min-width:0; display:flex; flex-direction:column; gap:1px; }}
.loc__t {{ font-size:14px; font-weight:700; color:{OR}; }}
.loc__s {{ font-size:12px; color:{MUTED}; white-space:nowrap; overflow:hidden; text-overflow:ellipsis; }}
.lb {{ padding:20px 16px 8px; font-size:11.5px; font-weight:700; letter-spacing:.6px; color:{MUTED}; }}
.blk {{ background:#FFFFFF; border-top:1px solid {LINE}; border-bottom:1px solid {LINE}; display:flex; flex-direction:column; }}
.blk.mt {{ margin-top:16px; }}
.r {{ padding-left:16px; display:flex; }}
.r__in {{ flex:1; min-width:0; padding:10px 16px 11px 0; display:flex; flex-direction:column; }}
.r + .r .r__in {{ border-top:1px solid {LINE}; }}
.f__top {{ display:flex; justify-content:space-between; }}
.f__l {{ font-size:11.5px; color:{MUTED}; }}
.opt {{ color:{LINE2}; }}
.f__c {{ font-size:11px; color:{MUTED}; }}
.f__row {{ margin-top:3px; display:flex; align-items:center; gap:8px; }}
.f__v {{ flex:1; font-size:15px; color:{INK}; }}
.f__v.hint {{ color:{LINE2}; }}
.f__e {{ margin-top:3px; font-size:11.5px; color:{RED}; }}
.sw__row {{ flex-direction:row; align-items:center; gap:12px; }}
.sw__b {{ flex:1; display:flex; flex-direction:column; gap:2px; }}
.sw__t {{ font-size:14px; color:{INK}; }}
.sw__s {{ font-size:12px; color:{MUTED}; }}
.sw {{ width:44px; height:26px; border-radius:13px; background:{LINE2}; padding:3px; display:flex; }}
.sw.on {{ background:{OR}; justify-content:flex-end; }}
.sw__k {{ width:20px; height:20px; border-radius:10px; background:#FFFFFF; }}
.foot {{ flex-shrink:0; background:#FFFFFF; border-top:1px solid {LINE}; padding:12px 16px 28px; }}
.btn {{ height:52px; border-radius:14px; background:{OR}; color:#FFFFFF; font-size:15px; font-weight:700; display:flex; align-items:center; justify-content:center; gap:8px; }}
"""

page = f"""<!doctype html><html><head><meta charset="utf-8">
<meta name="viewport" content="width=390">
<title>FixPapa App — Address form</title>
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&family=Manrope:wght@600;700;800&display=swap" rel="stylesheet">
<style>{CSS}</style></head><body>
<div class="col"><div class="frame-title">01 · ADD ADDRESS</div><div class="screen">{s1}</div></div>
<div class="col"><div class="frame-title">02 · EDIT · ERRORS</div><div class="screen">{s2}</div></div>
<div class="col"><div class="frame-title">03 · FIRM BRANCH</div><div class="screen">{s3}</div></div>
</body></html>"""

open(OUT, "w").write(page)
print("wrote", OUT, len(page) // 1024, "KB")
