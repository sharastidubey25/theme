"""Generate design-html/25-profile.html — Personal details (MINIMAL): orange header, avatar + "Change photo",
grey-label sections of borderless input rows (label above value, inset dividers): YOUR DETAILS (name, mobile, email),
ACCOUNT TYPE (radio rows + firm name row), PARTNER CODE (switch row + code row), sticky "Save changes".
Frames: 01 individual · 02 firm + partner code + an error. SAMPLE profile. Same layout as lib/features/account/profile_screen.dart.

Run: python3 -I gen_profile.py <generators dir> <out>
Figma-safe: flexbox only, no pseudo elements / sticky / line-clamp.
"""
import re
import sys

SP, OUT = sys.argv[1], sys.argv[2]
APP = "/home/sharasti/theme/customer-app/"

INK, INK2, INK3, MUTED = "#0B1220", "#1E293B", "#475569", "#94A3B8"
OR, OR2, LINE, LINE2, BG2, RED = "#FF6A00", "#FF8A1F", "#EEF0F4", "#D5DBE5", "#F6F7F9", "#DC2626"

P = dict(re.findall(r"^  '(\w+)': '(.*)',$", open(APP + "lib/shared/widgets/app_icons_data.dart").read(), re.M))


def ic(name, size=20, color=INK2, sw=1.8, fill="none"):
    return (f'<svg width="{size}" height="{size}" viewBox="0 0 24 24" fill="{fill}" stroke="{color}" '
            f'stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round">{P[name]}</svg>')


def field(label, value, prefix="", hint=False, error=""):
    v = f'<span class="pre">{prefix}</span>' if prefix else ""
    return (f'<div class="r"><div class="r__in"><div class="f__l">{label}</div>'
            f'<div class="f__v{" hint" if hint else ""}">{v}{value}</div>'
            + (f'<div class="f__e">{error}</div>' if error else "") + '</div></div>')


def radio(label, on):
    dot = f'<span class="rd{" on" if on else ""}">' + ('<span class="rd__i"></span>' if on else "") + '</span>'
    return f'<div class="r"><div class="r__in rr"><span class="rr__t">{label}</span>{dot}</div></div>'


def switch(label, sub, on):
    return (f'<div class="r"><div class="r__in rr"><div class="rr__b"><span class="rr__t">{label}</span><span class="rr__s">{sub}</span></div>'
            f'<span class="sw{" on" if on else ""}"><span class="sw__k"></span></span></div></div>')


def lb(t):
    return f'<div class="lb">{t}</div>'


TYPES = [("individual", "Individual"), ("firm", "Firm / business"), ("government", "Government organisation")]


def screen(t, partner, email_err=""):
    s = (f'<div class="hdr"><div class="status"><span>9:41</span><span style="font-size:12px">●●● ▮</span></div>'
         f'<div class="top"><div class="circ">{ic("back", 20, INK, 2)}</div><div class="h ttl">Personal details</div></div></div>'
         f'<div class="scroll"><div class="me"><div class="av">R<span class="av__c">{ic("camera", 14, "#FFFFFF", 2)}</span></div><div class="me__l">Change photo</div></div>'
         + lb("YOUR DETAILS") + '<div class="blk">' + field("Full name", "Rahul Verma") + field("Mobile number", "98765 43210", "+91")
         + field("Email", "rahul.verma@" if email_err else "rahul.verma@gmail.com", error=email_err) + '</div>'
         + lb("ACCOUNT TYPE") + '<div class="blk">' + "".join(radio(l, k == t) for k, l in TYPES)
         + (field("Firm / organisation name", "Verma Traders") if t != "individual" else "") + '</div>'
         + lb("PARTNER CODE") + '<div class="blk">' + switch("I have a partner code", "From a FixPapa partner or dealer", partner)
         + (field("Partner code", "FPPART204") if partner else "") + '</div></div>'
         f'<div class="foot"><div class="btn">Save changes</div></div>')
    return s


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
.ttl {{ font-size:22px; line-height:27px; color:#FFFFFF; }}
.scroll {{ flex:1; overflow:hidden; display:flex; flex-direction:column; }}
.scroll > div {{ flex-shrink:0; }}
.me {{ background:#FFFFFF; border-bottom:1px solid {LINE}; padding:20px 0 16px; display:flex; flex-direction:column; align-items:center; gap:10px; }}
.av {{ width:80px; height:80px; border-radius:40px; background:{BG2}; color:{INK3}; font-family:'Manrope',sans-serif; font-weight:800; font-size:30px; display:flex; align-items:center; justify-content:center; position:relative; }}
.av__c {{ position:absolute; right:-2px; bottom:-2px; width:28px; height:28px; border-radius:14px; background:{INK}; border:2px solid #FFFFFF; display:flex; align-items:center; justify-content:center; }}
.me__l {{ font-size:13px; font-weight:700; color:{OR}; }}
.lb {{ padding:20px 16px 8px; font-size:11.5px; font-weight:700; letter-spacing:.6px; color:{MUTED}; }}
.blk {{ background:#FFFFFF; border-top:1px solid {LINE}; border-bottom:1px solid {LINE}; display:flex; flex-direction:column; }}
.r {{ padding-left:16px; display:flex; }}
.r__in {{ flex:1; min-width:0; padding:10px 16px 11px 0; display:flex; flex-direction:column; }}
.r + .r .r__in {{ border-top:1px solid {LINE}; }}
.f__l {{ font-size:11.5px; color:{MUTED}; }}
.f__v {{ margin-top:3px; font-size:15px; color:{INK}; display:flex; gap:8px; }}
.f__v.hint {{ color:{LINE2}; }}
.pre {{ color:{INK3}; }}
.f__e {{ margin-top:3px; font-size:11.5px; color:{RED}; }}
.rr {{ flex-direction:row; align-items:center; padding-top:14px; padding-bottom:14px; gap:12px; }}
.rr__b {{ flex:1; display:flex; flex-direction:column; gap:2px; }}
.rr__t {{ flex:1; font-size:14px; color:{INK}; }}
.rr__s {{ font-size:12px; color:{MUTED}; }}
.rd {{ width:20px; height:20px; border-radius:10px; border:1.5px solid {LINE2}; display:flex; align-items:center; justify-content:center; }}
.rd.on {{ border-color:{OR}; }}
.rd__i {{ width:10px; height:10px; border-radius:5px; background:{OR}; }}
.sw {{ width:44px; height:26px; border-radius:13px; background:{LINE2}; padding:3px; display:flex; }}
.sw.on {{ background:{OR}; justify-content:flex-end; }}
.sw__k {{ width:20px; height:20px; border-radius:10px; background:#FFFFFF; }}
.foot {{ flex-shrink:0; background:#FFFFFF; border-top:1px solid {LINE}; padding:12px 16px 28px; }}
.btn {{ height:52px; border-radius:14px; background:{OR}; color:#FFFFFF; font-size:15px; font-weight:700; display:flex; align-items:center; justify-content:center; }}
"""

page = f"""<!doctype html><html><head><meta charset="utf-8">
<meta name="viewport" content="width=390">
<title>FixPapa App — Personal details</title>
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&family=Manrope:wght@600;700;800&display=swap" rel="stylesheet">
<style>{CSS}</style></head><body>
<div class="col"><div class="frame-title">01 · INDIVIDUAL</div><div class="screen">{screen("individual", False)}</div></div>
<div class="col"><div class="frame-title">02 · FIRM + PARTNER CODE + ERROR</div><div class="screen">{screen("firm", True, "Please enter a valid email")}</div></div>
</body></html>"""

open(OUT, "w").write(page)
print("wrote", OUT, len(page) // 1024, "KB")
