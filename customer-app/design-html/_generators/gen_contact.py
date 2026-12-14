"""Generate design-html/34-contact-us.html — Contact us (replaces the in-app website page, 2026-12-10): orange header,
CALL OR WRITE rows (customer care, technical support, WhatsApp, email), OFFICE rows (address + Directions, working
hours), SEND US A MESSAGE borderless form. Frames: 01 default · 02 form errors. Numbers / email / address are the live
master/site-settings values. Same layout as lib/features/account/contact_screen.dart.

Run: python3 -I gen_contact.py <generators dir> <out>
Figma-safe: flexbox only.
"""
import re
import sys

SP, OUT = sys.argv[1], sys.argv[2]
APP = "/home/sharasti/theme/customer-app/"
INK, INK2, INK3, MUTED = "#0B1220", "#1E293B", "#475569", "#94A3B8"
OR, OR2, LINE, LINE2, BG2, RED = "#FF6A00", "#FF8A1F", "#EEF0F4", "#D5DBE5", "#F6F7F9", "#DC2626"
P = dict(re.findall(r"^  '(\w+)': '(.*)',$", open(APP + "lib/shared/widgets/app_icons_data.dart").read(), re.M))


def ic(name, size=20, color=INK2, sw=1.8):
    return (f'<svg width="{size}" height="{size}" viewBox="0 0 24 24" fill="none" stroke="{color}" '
            f'stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round">{P[name]}</svg>')


STATUS = '<div class="status"><span>9:41</span><span style="font-size:12px">●●● ▮</span></div>'


def row(icon, label, value, action=""):
    a = f'<span class="c__a">{action}</span>' if action else ""
    return (f'<div class="r"><div class="r__in c">{ic(icon, 19, INK3)}<div class="c__b"><div class="f__l">{label}</div>'
            f'<div class="c__v">{value}</div></div>{a}</div></div>')


def field(label, value, prefix="", hint=False, error="", msg=False):
    v = f'<span class="pre">{prefix}</span>' if prefix else ""
    return (f'<div class="r"><div class="r__in"><div class="f__l">{label}</div>'
            f'<div class="f__v{" hint" if hint else ""}{" msg" if msg else ""}">{v}{value}</div>'
            + (f'<div class="f__e">{error}</div>' if error else "") + '</div></div>')


def block(title, *rows):
    return f'<div class="lb">{title}</div><div class="blk">{"".join(rows)}</div>'


def screen(errors):
    return (f'<div class="hdr">{STATUS}<div class="top"><div class="circ">{ic("back", 20, INK, 2)}</div><div>'
            f'<div class="h ttl">Contact us</div><div class="sub">Call, WhatsApp or send a message</div></div></div></div>'
            + block("CALL OR WRITE", row("phone", "Customer care", "+91 86965 44448", "Call"),
                    row("headset", "Technical support · Hindi &amp; English", "+91 95888 41806", "Call"),
                    row("whatsapp", "WhatsApp", "+91 97990 44449", "Chat"),
                    row("mail", "Email", "support@fixpapa.in", "Email"))
            + block("OFFICE", row("pin", "FixPapa Technologies Pvt Ltd", "E-262, Jyoti Nagar, Near Water Tank, Jaipur, Rajasthan-302005", "Directions"),
                    row("clock", "Working hours", "Mon – Sat, 9:30 AM – 7:30 PM<br>Sunday closed"))
            + block("SEND US A MESSAGE", field("Full name", "Rahul Verma"), field("Mobile number", "98765 43210", "+91"),
                    field("Email", "rahul.verma@" if errors else "rahul.verma@gmail.com", error="Please enter a valid email" if errors else ""),
                    field("Message", "Write your message", hint=True, msg=True, error="Please enter your message" if errors else ""))
            + '<div class="btn send">Send message</div>')


CSS = f"""
* {{ margin:0; padding:0; box-sizing:border-box; }}
body {{ background:#E5E7EB; font-family:'Inter',sans-serif; color:{INK2}; -webkit-font-smoothing:antialiased; display:flex; justify-content:center; align-items:flex-start; gap:40px; padding:24px 0; }}
.col {{ display:flex; flex-direction:column; gap:10px; }}
.frame-title {{ font-size:13px; font-weight:700; letter-spacing:.6px; color:{INK3}; }}
.h {{ font-family:'Manrope',sans-serif; font-weight:800; color:{INK}; }}
.hdr {{ flex-shrink:0; background:linear-gradient(135deg,{OR} 0%,{OR2} 100%); padding-bottom:18px; display:flex; flex-direction:column; }}
.status {{ height:44px; padding:0 24px; display:flex; align-items:center; justify-content:space-between; font-weight:600; font-size:15px; color:#FFFFFF; }}
.top {{ padding:6px 16px 0; display:flex; align-items:center; gap:12px; }}
.circ {{ width:40px; height:40px; border-radius:20px; background:#FFFFFF; display:flex; align-items:center; justify-content:center; flex-shrink:0; }}
.ttl {{ font-size:22px; line-height:27px; color:#FFFFFF; }}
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
.btn {{ height:52px; border-radius:14px; background:{OR}; color:#FFFFFF; font-size:15px; font-weight:700; display:flex; align-items:center; justify-content:center; }}
.screen {{ width:390px; background:{BG2}; display:flex; flex-direction:column; overflow:hidden; padding-bottom:24px; }}
.sub {{ font-size:12.5px; color:rgba(255,255,255,.88); }}
.c {{ flex-direction:row; align-items:center; gap:14px; padding-top:11px; padding-bottom:12px; }}
.c__b {{ flex:1; min-width:0; }}
.c__v {{ margin-top:2px; font-size:14px; line-height:20px; color:{INK}; }}
.c__a {{ font-size:13px; font-weight:700; color:{OR}; }}
.msg {{ min-height:72px; line-height:20px; }}
.send {{ margin:16px 16px 0; }}
"""

page = f"""<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=390">
<title>FixPapa App — Contact us</title>
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&family=Manrope:wght@600;700;800&display=swap" rel="stylesheet">
<style>{CSS}</style></head><body>
<div class="col"><div class="frame-title">01 · CONTACT US</div><div class="screen">{screen(False)}</div></div>
<div class="col"><div class="frame-title">02 · MESSAGE ERRORS</div><div class="screen">{screen(True)}</div></div>
</body></html>"""
open(OUT, "w").write(page)
print("wrote", OUT, len(page) // 1024, "KB")
