"""Generate design-html/26-addresses.html — Saved addresses / Firm branches (MINIMAL): orange header with count,
plain divider rows in one white block (grey pin/office icon, address, city · pincode, contact for branches,
"Primary" note, orange Edit + grey Remove text links), REMOVED section (muted rows, Restore link), sticky "Add new …".
Frames: 01 addresses · 02 firm branches. SAMPLE data. Same layout as lib/features/account/addresses_screen.dart.

Run: python3 -I gen_addresses.py <generators dir> <out>
Figma-safe: flexbox only, no pseudo elements / sticky / line-clamp.
"""
import re
import sys

SP, OUT = sys.argv[1], sys.argv[2]
APP = "/home/sharasti/theme/customer-app/"

INK, INK2, INK3, MUTED = "#0B1220", "#1E293B", "#475569", "#94A3B8"
OR, OR2, LINE, LINE2, BG2 = "#FF6A00", "#FF8A1F", "#EEF0F4", "#D5DBE5", "#F6F7F9"

P = dict(re.findall(r"^  '(\w+)': '(.*)',$", open(APP + "lib/shared/widgets/app_icons_data.dart").read(), re.M))


def ic(name, size=20, color=INK2, sw=1.8, fill="none"):
    return (f'<svg width="{size}" height="{size}" viewBox="0 0 24 24" fill="{fill}" stroke="{color}" '
            f'stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round">{P[name]}</svg>')


def row(icon, title, lines, primary=False, removed=False):
    meta = "".join(f'<div class="r__s">{l}</div>' for l in lines)
    acts = ('<span class="a a--or">Restore</span>' if removed else
            '<span class="a a--or">Edit</span><span class="a">Remove</span>')
    return (f'<div class="r{" off" if removed else ""}"><div class="r__ic">{ic(icon, 18, INK3, 1.8)}</div><div class="r__in">'
            f'<div class="r__tl"><div class="r__t">{title}</div>' + ('<span class="pri">Primary</span>' if primary else "") + '</div>'
            f'{meta}<div class="acts">{acts}</div></div></div>')


def lb(t):
    return f'<div class="lb">{t}</div>'


def screen(title, sub, rows, removed, btn):
    return (f'<div class="hdr"><div class="status"><span>9:41</span><span style="font-size:12px">●●● ▮</span></div>'
            f'<div class="top"><div class="circ">{ic("back", 20, INK, 2)}</div><div class="ttl"><div class="h ttl__h">{title}</div><div class="ttl__s">{sub}</div></div></div></div>'
            f'<div class="scroll">' + lb("ACTIVE") + '<div class="blk">' + "".join(rows) + '</div>'
            + (lb("REMOVED") + '<div class="blk">' + "".join(removed) + '</div>' if removed else "") + '</div>'
            f'<div class="foot"><div class="btn">{ic("plus", 18, "#FFFFFF", 2.4)}{btn}</div></div>')


addr = screen("Saved addresses", "2 addresses", [
    row("pin", "Flat 204, Sunrise Apartments, MG Road", ["Indore, Madhya Pradesh · 452001", "Added 12 Mar 2026"], primary=True),
    row("pin", "Shop 14, Treasure Island Mall, Tukoganj", ["Indore, Madhya Pradesh · 452003", "Added 02 Aug 2026"]),
], [row("pin", "House 7, Scheme 54, Vijay Nagar", ["Indore, Madhya Pradesh · 452010"], removed=True)], "Add new address")

branch = screen("Firm branches", "2 branches", [
    row("office", "Verma Traders — Head office", ["Plot 22, Sector C, Sanwer Road", "Indore, Madhya Pradesh · 452015", "Rahul Verma · +91 98765 43210"]),
    row("office", "Verma Traders — Bhopal", ["2nd floor, DB City, MP Nagar", "Bhopal, Madhya Pradesh · 462011", "Amit Sharma · +91 91234 56780"]),
], [], "Add new branch")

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
.scroll {{ flex:1; overflow:hidden; }}
.lb {{ padding:20px 16px 8px; font-size:11.5px; font-weight:700; letter-spacing:.6px; color:{MUTED}; }}
.blk {{ background:#FFFFFF; border-top:1px solid {LINE}; border-bottom:1px solid {LINE}; display:flex; flex-direction:column; }}
.r {{ padding-left:16px; display:flex; align-items:flex-start; gap:14px; }}
.r.off {{ opacity:.6; }}
.r__ic {{ margin-top:14px; width:34px; height:34px; border-radius:17px; background:{BG2}; display:flex; align-items:center; justify-content:center; flex-shrink:0; }}
.r__in {{ flex:1; min-width:0; padding:14px 16px 14px 0; display:flex; flex-direction:column; gap:3px; }}
.r + .r .r__in {{ border-top:1px solid {LINE}; }}
.r__tl {{ display:flex; align-items:baseline; gap:8px; }}
.r__t {{ flex:1; font-size:14px; line-height:19px; font-weight:600; color:{INK}; }}
.pri {{ font-size:11.5px; font-weight:600; color:{OR}; flex-shrink:0; }}
.r__s {{ font-size:12.5px; color:{MUTED}; }}
.acts {{ margin-top:6px; display:flex; gap:18px; }}
.a {{ font-size:13px; font-weight:600; color:{INK3}; }}
.a--or {{ color:{OR}; font-weight:700; }}
.foot {{ flex-shrink:0; background:#FFFFFF; border-top:1px solid {LINE}; padding:12px 16px 28px; }}
.btn {{ height:52px; border-radius:14px; background:{OR}; color:#FFFFFF; font-size:15px; font-weight:700; display:flex; align-items:center; justify-content:center; gap:8px; }}
"""

page = f"""<!doctype html><html><head><meta charset="utf-8">
<meta name="viewport" content="width=390">
<title>FixPapa App — Saved addresses</title>
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&family=Manrope:wght@600;700;800&display=swap" rel="stylesheet">
<style>{CSS}</style></head><body>
<div class="col"><div class="frame-title">01 · SAVED ADDRESSES</div><div class="screen">{addr}</div></div>
<div class="col"><div class="frame-title">02 · FIRM BRANCHES</div><div class="screen">{branch}</div></div>
</body></html>"""

open(OUT, "w").write(page)
print("wrote", OUT, len(page) // 1024, "KB")
