"""Generate design-html/28-notifications.html — Notification settings (MINIMAL): orange header, then per action type a
grey label + one-line note and a white block of switch rows (Email / WhatsApp / Push / Call) with grey icons, orange switches.
SAMPLE values. Same layout as lib/features/account/notification_settings_screen.dart.

Run: python3 -I gen_notifications.py <generators dir> <out>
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


# same lists as notification_settings_screen.dart
CHANNELS = [("mail", "Email"), ("whatsapp", "WhatsApp"), ("bell", "Push notifications"), ("phone", "Phone call")]
TYPES = [("ORDER UPDATES", "Delivery, repair and payment updates", (1, 1, 1, 0)),
         ("NEW PRODUCT AVAILABLE", "When new or refurbished devices arrive", (1, 0, 1, 0)),
         ("DISCOUNTS OR SALES", "Offers and sale alerts", (0, 0, 1, 0))]


def sw(on):
    return f'<span class="sw{" on" if on else ""}"><span class="sw__k"></span></span>'


def section(t, note, vals):
    rows = "".join(f'<div class="r">{ic(i, 19, INK3, 1.8)}<div class="r__in"><span class="r__t">{l}</span>{sw(v)}</div></div>' for (i, l), v in zip(CHANNELS, vals))
    return f'<div class="lb">{t}</div><div class="note">{note}</div><div class="blk">{rows}</div>'


body = "".join(section(*x) for x in TYPES)
s1 = (f'<div class="hdr"><div class="status"><span>9:41</span><span style="font-size:12px">●●● ▮</span></div>'
      f'<div class="top"><div class="circ">{ic("back", 20, INK, 2)}</div><div class="ttl"><div class="h ttl__h">Notifications</div>'
      f'<div class="ttl__s">Choose how we reach you</div></div></div></div><div class="scroll">{body}</div>')

CSS = f"""
* {{ margin:0; padding:0; box-sizing:border-box; }}
body {{ background:#E5E7EB; font-family:'Inter',sans-serif; color:{INK2}; -webkit-font-smoothing:antialiased; display:flex; justify-content:center; padding:24px 0; }}
.screen {{ width:390px; height:844px; background:{BG2}; display:flex; flex-direction:column; overflow:hidden; }}
.h {{ font-family:'Manrope',sans-serif; font-weight:800; color:{INK}; }}
.hdr {{ flex-shrink:0; background:linear-gradient(135deg,{OR} 0%,{OR2} 100%); padding-bottom:18px; display:flex; flex-direction:column; }}
.status {{ height:44px; padding:0 24px; display:flex; align-items:center; justify-content:space-between; font-weight:600; font-size:15px; color:#FFFFFF; }}
.top {{ padding:6px 16px 0; display:flex; align-items:center; gap:12px; }}
.circ {{ width:40px; height:40px; border-radius:20px; background:#FFFFFF; display:flex; align-items:center; justify-content:center; flex-shrink:0; }}
.ttl {{ display:flex; flex-direction:column; }}
.ttl__h {{ font-size:22px; line-height:27px; color:#FFFFFF; }}
.ttl__s {{ font-size:12.5px; color:rgba(255,255,255,.88); }}
.scroll {{ flex:1; overflow:hidden; padding-bottom:24px; }}
.lb {{ padding:20px 16px 0; font-size:11.5px; font-weight:700; letter-spacing:.6px; color:{MUTED}; }}
.note {{ padding:2px 16px 8px; font-size:12px; color:{MUTED}; }}
.blk {{ background:#FFFFFF; border-top:1px solid {LINE}; border-bottom:1px solid {LINE}; display:flex; flex-direction:column; }}
.r {{ height:50px; padding-left:16px; display:flex; align-items:center; gap:14px; }}
.r__in {{ flex:1; height:100%; padding-right:16px; display:flex; align-items:center; font-size:14px; color:{INK}; }}
.r + .r .r__in {{ border-top:1px solid {LINE}; }}
.r__t {{ flex:1; }}
.sw {{ width:44px; height:26px; border-radius:13px; background:{LINE2}; padding:3px; display:flex; }}
.sw.on {{ background:{OR}; justify-content:flex-end; }}
.sw__k {{ width:20px; height:20px; border-radius:10px; background:#FFFFFF; }}
"""

page = f"""<!doctype html><html><head><meta charset="utf-8">
<meta name="viewport" content="width=390">
<title>FixPapa App — Notifications</title>
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&family=Manrope:wght@600;700;800&display=swap" rel="stylesheet">
<style>{CSS}</style></head><body>
<div class="screen">{s1}</div>
</body></html>"""

open(OUT, "w").write(page)
print("wrote", OUT, len(page) // 1024, "KB")
