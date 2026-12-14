"""Generate design-html/20-account.html — Account tab (minimal): orange header with profile + Edit,
4 shortcuts (My repairs / Orders / Wishlist / Wallet), grey-label sections of plain rows, Log out, account deletion.
Frames: 01 individual · 02 firm admin (adds Firm branches + firm name). SAMPLE profile (the tab needs a login).
Same layout as lib/features/account/account_screen.dart.

Run: python3 -I gen_account.py <generators dir> <out>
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


# same lists as account_screen.dart
SHORTCUTS = [("wrench", "My repairs"), ("bag", "Orders"), ("heart", "Wishlist"), ("wallet", "Wallet")]


def sections(firm):
    return [("MY PROFILE", [("user", "Personal details"), ("pin", "Saved addresses")] + ([("office", "Firm branches")] if firm else []) + [("bell", "Notifications")]),
            ("HELP & LEGAL", [("headset", "Contact us"), ("map", "Service centres"), ("doc", "Terms &amp; conditions"), ("lock", "Privacy policy")])]


CSS = f"""
* {{ margin:0; padding:0; box-sizing:border-box; }}
body {{ background:#E5E7EB; font-family:'Inter',sans-serif; color:{INK2}; -webkit-font-smoothing:antialiased; display:flex; justify-content:center; align-items:flex-start; gap:40px; padding:24px 0; }}
.col {{ display:flex; flex-direction:column; gap:10px; }}
.frame-title {{ font-size:13px; font-weight:700; letter-spacing:.6px; color:{INK3}; }}
.screen {{ width:390px; min-height:844px; padding-bottom:108px; background:{BG2}; display:flex; flex-direction:column; overflow:hidden; position:relative; }}
.h {{ font-family:'Manrope',sans-serif; font-weight:800; color:{INK}; }}
.hdr {{ background:linear-gradient(90deg,{OR} 0%,{OR2} 100%); padding-bottom:20px; display:flex; flex-direction:column; }}
.status {{ height:44px; padding:0 24px; display:flex; align-items:center; justify-content:space-between; font-weight:600; font-size:15px; color:#FFFFFF; }}
.ttl {{ padding:6px 16px 0; font-size:22px; line-height:27px; color:#FFFFFF; }}
.me {{ margin-top:16px; padding:0 16px; display:flex; align-items:center; gap:14px; }}
.av {{ width:52px; height:52px; border-radius:26px; background:#FFFFFF; color:{OR}; font-family:'Manrope',sans-serif; font-weight:800; font-size:20px; display:flex; align-items:center; justify-content:center; flex-shrink:0; }}
.me__b {{ flex:1; min-width:0; display:flex; flex-direction:column; gap:2px; }}
.me__n {{ font-family:'Manrope',sans-serif; font-weight:800; font-size:17px; color:#FFFFFF; }}
.me__s {{ font-size:12.5px; color:rgba(255,255,255,.88); }}
.edit {{ height:32px; padding:0 12px; border-radius:16px; background:rgba(255,255,255,.2); border:1px solid rgba(255,255,255,.4); color:#FFFFFF; font-size:12.5px; font-weight:600; display:flex; align-items:center; flex-shrink:0; }}
.sc {{ background:#FFFFFF; border-bottom:1px solid {LINE}; display:flex; padding:14px 8px; }}
.sc__i {{ flex:1; display:flex; flex-direction:column; align-items:center; gap:6px; font-size:12px; font-weight:600; color:{INK2}; }}
.lb {{ padding:20px 16px 8px; font-size:11.5px; font-weight:700; letter-spacing:.6px; color:{MUTED}; }}
.blk {{ background:#FFFFFF; border-top:1px solid {LINE}; border-bottom:1px solid {LINE}; display:flex; flex-direction:column; }}
.r {{ height:52px; padding-left:16px; display:flex; align-items:center; gap:14px; }}
.r__in {{ flex:1; height:100%; padding-right:16px; display:flex; align-items:center; font-size:14px; color:{INK}; }}
.r + .r .r__in {{ border-top:1px solid {LINE}; }}
.r__in span {{ flex:1; }}
.out {{ margin-top:20px; height:52px; background:#FFFFFF; border-top:1px solid {LINE}; border-bottom:1px solid {LINE}; display:flex; align-items:center; justify-content:center; gap:8px; font-size:14px; font-weight:600; color:{RED}; }}
.del {{ margin-top:14px; text-align:center; font-size:12px; color:{MUTED}; }}
.nav {{ position:absolute; left:0; right:0; bottom:0; height:84px; background:#FFFFFF; border-top:1px solid {LINE}; display:flex; padding:10px 8px 0; }}
.nv {{ flex:1; display:flex; flex-direction:column; align-items:center; gap:4px; font-size:11px; font-weight:500; color:{MUTED}; }}
.nv--on {{ color:{OR}; font-weight:600; }}
"""


def screen(name, sub, firm):
    sc = "".join(f'<div class="sc__i">{ic(i, 22, INK3, 1.8)}{l}</div>' for i, l in SHORTCUTS)
    secs = "".join(f'<div class="lb">{t}</div><div class="blk">' + "".join(
        f'<div class="r">{ic(i, 19, INK3, 1.8)}<div class="r__in"><span>{l}</span>{ic("right", 16, LINE2, 2.2)}</div></div>' for i, l in rows) + "</div>"
                   for t, rows in sections(firm))
    nav = "".join(f'<div class="nv{" nv--on" if l == "Account" else ""}">{ic(i, 22, OR if l == "Account" else MUTED, 2 if l == "Account" else 1.8)}{l}</div>'
                  for i, l in (("home", "Home"), ("wrench", "Bookings"), ("user", "Account")))
    return f"""<div class="screen">
  <div class="hdr">
    <div class="status"><span>9:41</span><span style="font-size:12px">●●● ▮</span></div>
    <div class="h ttl">Account</div>
    <div class="me"><div class="av">{name[0]}</div><div class="me__b"><div class="me__n">{name}</div><div class="me__s">{sub}</div></div><div class="edit">Edit</div></div>
  </div>
  <div class="sc">{sc}</div>
  {secs}
  <div class="out">{ic("logout", 18, RED, 2)}Log out</div>
  <div class="del">Request account deletion</div>
  <div class="nav">{nav}</div>
</div>"""


page = f"""<!doctype html><html><head><meta charset="utf-8">
<meta name="viewport" content="width=390">
<title>FixPapa App — Account</title>
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&family=Manrope:wght@600;700;800&display=swap" rel="stylesheet">
<style>{CSS}</style></head><body>
<div class="col"><div class="frame-title">01 · ACCOUNT — INDIVIDUAL</div>{screen("Rahul Verma", "+91 98765 43210", False)}</div>
<div class="col"><div class="frame-title">02 · ACCOUNT — FIRM ADMIN</div>{screen("Rahul Verma", "+91 98765 43210 · Verma Traders", True)}</div>
</body></html>"""

open(OUT, "w").write(page)
print("wrote", OUT, len(page) // 1024, "KB")
