"""Generate design-html/08-support.html — Tech support (same layout as lib/features/support/support_screen.dart).

Run: python3 -I gen_support.py <generators dir> <out.html>
Live data: support.json (technical-support/engineers). Figma-safe: images inlined, flexbox only.
Frames: 01 all engineers (logged in, wallet ₹250) · 02 "Online now" filter · 03 scrolled (fixed bar).
"""
import json
import re
import sys
from urllib.parse import quote

sys.path.insert(0, sys.argv[1])
from figma_safe import img  # noqa: E402

SP, OUT = sys.argv[1], sys.argv[2]
APP = "/home/sharasti/theme/customer-app/"
CDN = "https://cdn.fixpapa.com/engineer_avatar/"

INK, INK2, INK3, MUTED = "#0B1220", "#1E293B", "#475569", "#94A3B8"
OR, OR_SOFT, LINE, LINE2, BG2, GREEN = "#FF6A00", "#FFF4EC", "#EEF0F4", "#D5DBE5", "#F6F7F9", "#16A34A"
ICONS = dict(re.findall(r"^\s*'([a-z0-9-]+)':\s*'(.*?)',\s*$", open(APP + "lib/shared/widgets/app_icons_data.dart").read(), re.M))


def ic(name, size=20, color=INK2, sw=2.0, fill="none"):
    return (f'<svg width="{size}" height="{size}" viewBox="0 0 24 24" fill="{fill}" stroke="{color}" stroke-width="{sw}" '
            f'stroke-linecap="round" stroke-linejoin="round">{ICONS[name]}</svg>')


D = json.load(open(f"{SP}/support.json"))["data"]
ENG, FILTERS = D["items"], D["filters"]
YEARS = sorted(int(x["item"]) for x in FILTERS.get("experience", []))


def online(e):
    return str(e.get("is_available_for_chat")) == "1"


def avatar(e):
    try:
        return img(CDN + quote(e["avatar"]), 112)
    except Exception:  # some avatars are missing on the CDN
        return img(CDN + "default_image.png", 112)


AV = {e["id"]: avatar(e) for e in ENG}


def card(e):
    skills = [(s.get("skill_name") or s.get("name") or "").strip() for s in e.get("engineer_skills") or []]
    level = next((x for x in skills if x.lower().startswith("level")), None)
    rest = [x for x in skills if x != level]
    chips = "".join(f'<span class="sk">{x}</span>' for x in rest[:3]) + (f'<span class="sk sk--n">+{len(rest) - 3}</span>' if len(rest) > 3 else "")
    about = re.sub(r"\s+", " ", e.get("about") or "").strip()
    about = about if len(about) < 92 else about[:90].rstrip() + "…"
    btn = (f'<div class="btn">{ic("chat", 16, "#FFFFFF", 2)}Chat now</div>' if online(e) else '<div class="chip">Offline</div>')
    name = " ".join(w[:1].upper() + w[1:] for w in e["full_name"].strip().split())
    return f"""<div class="ec">
  <div class="ec__top"><div class="av"><img src="{AV[e['id']]}" alt=""><i class="{'on' if online(e) else ''}"></i></div>
    <div class="ec__m"><div class="h ec__n">{name}</div>{f'<div class="ec__l">{level}</div>' if level else ''}
      <div class="ec__r">{ic("star", 12, OR, 0, OR)}{float(e['average_ratings']):.1f} · {e.get('total_experience') or 0} yrs exp · {e.get('city_name') or ''}</div></div></div>
  {f'<div class="sks">{chips}</div>' if rest else ''}
  {f'<div class="ec__a">{about}</div>' if about else ''}
  <div class="ec__hr"></div>
  <div class="ec__f"><div class="ec__p"><b class="h">₹{e['chat_charges']}</b> /min</div>{btn}</div>
</div>"""


STATUS = '<div class="status"><span>9:41</span><span style="font-size:12px">●●● ▮</span></div>'
HEADER = f"""<div class="hdr">{STATUS}
  <div class="bar"><div class="back">{ic("back", 20, INK, 2)}</div><div class="h bar__t">Tech support</div></div>
  <div class="h hero__h">Fix it on a chat with a<br>certified engineer</div>
  <div class="hero__s">From ₹5/min · paid from your FixPapa wallet</div>
  <div class="wal"><div class="wal__ic">{ic("wallet", 18, OR, 2)}</div><div class="wal__t">Wallet balance&nbsp;&nbsp;<b class="h">₹250</b></div>
    <div class="wal__a">Add money{ic("right", 15, OR, 2.4)}</div></div>
</div>"""


# Scrolled: status bar + back + title stay fixed (TopBar in lib/shared/widgets/kit.dart), the rest moves under it.
BAR = f'''<div class="hdr hdr--bar">{STATUS}<div class="bar"><div class="back">{ic("back", 20, INK, 2)}</div><div class="h bar__t">Tech support</div></div></div>'''


def scrolled():
    lst = sorted(ENG, key=lambda e: not online(e))
    return f'{BAR}<div class="cut"><div class="list list--up">{"".join(card(e) for e in lst[1:6])}</div></div>'


def chips(online_only):
    out = f'<div class="fc{" on" if not online_only else ""}">All</div><div class="fc{" on" if online_only else ""}">Online now</div>'
    return out + "".join(f'<div class="fc">{y}+ yrs</div>' for y in YEARS)


def body(online_only=False):
    lst = [e for e in ENG if online(e) or not online_only]
    lst.sort(key=lambda e: not online(e))
    return f'{HEADER}<div class="fcs">{chips(online_only)}</div><div class="list">{"".join(card(e) for e in lst)}</div>'


CSS = f"""
* {{ margin:0; padding:0; box-sizing:border-box; }}
body {{ background:#E5E7EB; font-family:'Inter',sans-serif; color:{INK2}; -webkit-font-smoothing:antialiased; display:flex; align-items:flex-start; justify-content:center; gap:40px; padding:24px 0; }}
.col {{ display:flex; flex-direction:column; }}
.cap {{ width:390px; font:600 12px/1 'JetBrains Mono',monospace; color:{INK3}; letter-spacing:.06em; margin-bottom:10px; }}
.screen {{ width:390px; background:#FFFFFF; display:flex; flex-direction:column; overflow:hidden; padding-bottom:16px; }}
.h {{ font-family:'Manrope',sans-serif; font-weight:800; color:{INK}; }}
.status {{ height:44px; padding:0 8px; display:flex; align-items:center; justify-content:space-between; font-weight:600; font-size:15px; color:#FFFFFF; }}
.hdr {{ background:linear-gradient(90deg,{OR} 0%,#FF8A1F 100%); padding:0 16px 20px; display:flex; flex-direction:column; }}
.hdr--bar {{ padding-bottom:8px; }}
.cut {{ height:746px; overflow:hidden; display:flex; flex-direction:column; }}
.list--up {{ margin-top:-60px; flex-shrink:0; }}
.bar {{ margin-top:6px; display:flex; align-items:center; gap:12px; }}
.back {{ width:40px; height:40px; border-radius:20px; background:#FFFFFF; display:flex; align-items:center; justify-content:center; }}
.bar__t {{ font-size:22px; line-height:27px; color:#FFFFFF; }}
.hero__h {{ margin-top:20px; font-size:20px; line-height:26px; color:#FFFFFF; }}
.hero__s {{ margin-top:6px; font-size:13px; font-weight:500; color:rgba(255,255,255,.88); }}
.wal {{ margin-top:14px; padding:10px 14px 10px 12px; border-radius:16px; background:#FFFFFF; display:flex; align-items:center; gap:10px; }}
.wal__ic {{ width:34px; height:34px; border-radius:17px; background:{OR_SOFT}; display:flex; align-items:center; justify-content:center; }}
.wal__t {{ flex:1; font-size:13px; color:{INK3}; }}
.wal__t b {{ font-size:15px; }}
.wal__a {{ display:flex; align-items:center; font-size:13px; font-weight:700; color:{OR}; }}
.fcs {{ margin-top:16px; display:flex; gap:8px; padding:0 16px; overflow:hidden; }}
.fc {{ height:36px; padding:0 14px; flex-shrink:0; border-radius:18px; border:1px solid {LINE2}; background:#FFFFFF; display:flex; align-items:center; font-size:13px; font-weight:600; color:{INK2}; }}
.fc.on {{ background:{INK}; border-color:{INK}; color:#FFFFFF; }}
.list {{ margin-top:14px; display:flex; flex-direction:column; gap:12px; padding:0 16px; }}
.ec {{ padding:14px; border-radius:20px; border:1px solid {LINE}; background:#FFFFFF; box-shadow:0 6px 14px rgba(11,18,32,.05); display:flex; flex-direction:column; }}
.ec__top {{ display:flex; align-items:center; gap:12px; }}
.av {{ width:56px; height:56px; position:relative; flex-shrink:0; }}
.av img {{ width:56px; height:56px; border-radius:28px; object-fit:cover; background:{BG2}; }}
.av i {{ position:absolute; right:1px; bottom:1px; width:14px; height:14px; border-radius:7px; background:{MUTED}; border:2px solid #FFFFFF; }}
.av i.on {{ background:{GREEN}; }}
.ec__m {{ flex:1; min-width:0; }}
.ec__n {{ font-size:15.5px; white-space:nowrap; overflow:hidden; text-overflow:ellipsis; }}
.ec__l {{ font-size:12px; font-weight:600; color:{OR}; }}
.ec__r {{ margin-top:3px; display:flex; align-items:center; gap:3px; font-size:12px; color:{INK3}; white-space:nowrap; }}
.sks {{ margin-top:12px; display:flex; flex-wrap:wrap; gap:6px; }}
.sk {{ padding:4px 9px; border-radius:8px; background:{BG2}; font-size:11.5px; font-weight:500; color:{INK2}; }}
.sk--n {{ color:{INK3}; font-weight:600; }}
.ec__a {{ margin-top:10px; font-size:12.5px; line-height:18px; color:{INK3}; }}
.ec__hr {{ height:1px; background:{LINE}; margin:12px 0; }}
.ec__f {{ display:flex; align-items:center; }}
.ec__p {{ flex:1; font-size:12.5px; color:{INK3}; }}
.ec__p b {{ font-size:17px; }}
.btn {{ height:38px; padding:0 16px; border-radius:14px; background:{OR}; color:#FFFFFF; font-size:13.5px; font-weight:600; display:flex; align-items:center; gap:8px; }}
.chip {{ height:38px; padding:0 14px; border-radius:19px; background:{BG2}; display:flex; align-items:center; font-size:13px; font-weight:600; color:{MUTED}; }}
"""

frames = [("01 · TECH SUPPORT — ALL ENGINEERS", body()), ("02 · ONLINE NOW", body(True)), ("03 · SCROLLED — BAR STAYS FIXED", scrolled())]
page = (f'<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=390"><title>FixPapa App — Tech support</title>'
        f'<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&family=Manrope:wght@600;700;800&family=JetBrains+Mono:wght@600&display=swap" rel="stylesheet">'
        f'<style>{CSS}</style></head><body>'
        + "".join(f'<div class="col"><div class="cap">{c}</div><div class="screen">{b}</div></div>' for c, b in frames) + "</body></html>")
open(OUT, "w").write(page)
print("wrote", OUT, len(page) // 1024, "KB")
