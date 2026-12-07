"""Generate design-html/09-support-chat.html — Tech support chat (same layout as lib/features/support/support_chat_screen.dart).

Run: python3 -I gen_support_chat.py <generators dir> <out.html>
Engineer comes from support.json (live technical-support/engineers). Messages are example content.
Frames: 01 new chat (pick device + problem) · 02 active chat · 03 chat completed + review.
"""
import json
import re
import sys
from urllib.parse import quote

sys.path.insert(0, sys.argv[1])
from figma_safe import img  # noqa: E402

SP, OUT = sys.argv[1], sys.argv[2]
APP = "/home/sharasti/theme/customer-app/"

INK, INK2, INK3, MUTED = "#0B1220", "#1E293B", "#475569", "#94A3B8"
OR, OR2, OR_SOFT, LINE, LINE2, BG2 = "#FF6A00", "#FF8A1F", "#FFF4EC", "#EEF0F4", "#D5DBE5", "#F6F7F9"
GREEN, GREEN_SOFT, RED, RED_SOFT = "#16A34A", "#DCFCE7", "#DC2626", "#FEE2E2"
ICONS = dict(re.findall(r"^\s*'([a-z0-9-]+)':\s*'(.*?)',\s*$", open(APP + "lib/shared/widgets/app_icons_data.dart").read(), re.M))


def ic(name, size=20, color=INK2, sw=2.0, fill="none"):
    return (f'<svg width="{size}" height="{size}" viewBox="0 0 24 24" fill="{fill}" stroke="{color}" stroke-width="{sw}" '
            f'stroke-linecap="round" stroke-linejoin="round">{ICONS[name]}</svg>')


ENG = next(e for e in json.load(open(f"{SP}/support.json"))["data"]["items"] if e["full_name"].startswith("Deepak"))
AV = img("https://cdn.fixpapa.com/engineer_avatar/" + quote(ENG["avatar"]), 100)
NAME, CODE, RATE = ENG["full_name"].strip(), ENG["unique_code"], ENG["chat_charges"]
STATUS = '<div class="status"><span>9:41</span><span style="font-size:12px">●●● ▮</span></div>'


def header(state, live=True, timer=None, low=False):
    end = '<div class="end">End</div>' if live else ""
    dot = '<i></i>' if live else ""
    t = ""
    if timer:
        col = RED if low else GREEN
        t = (f'<div class="timer">{ic("clock", 16, col, 2.2)}<b style="color:{col}">Time left {timer}</b><span>₹{RATE}/min</span></div>')
    return (f'<div class="hdr">{STATUS}<div class="bar"><div class="back">{ic("back", 20, INK, 2)}</div>'
            f'<div class="av"><img src="{AV}" alt="">{dot}</div><div class="who"><div class="h who__n">{NAME}</div><div class="who__s">{state} · {CODE}</div></div>{end}</div>{t}</div>')


def sysmsg(t):
    return f'<div class="sys">{t}</div>'


def me(t, time, img_=None):
    pic = f'<img class="pic" src="{img_}" alt="">' if img_ else ""
    return f'<div class="row r"><div class="b me">{pic}<div>{t}</div><div class="tm">{time}</div></div></div>'


def them(t, time):
    return f'<div class="row"><div class="b them"><div class="nm">{NAME} · Engineer</div><div>{t}</div><div class="tm">{time}</div></div></div>'


COMPOSER = (f'<div class="comp"><div class="inp">{ic("camera", 20, INK3, 2)}<span>Type a message…</span></div>'
            f'<div class="send">{ic("send", 20, "#FFFFFF", 2)}</div></div>')

PROBLEMS = ["Won’t turn on", "Slow performance", "OS/Software error", "No display / boot issues", "Wi-Fi or Network problem",
            "Battery not charging", "Overheating", "Others"]
DEVICES = [("laptop", "Laptop"), ("desktop", "Desktop"), ("server", "Server"), ("printer", "Printer"), ("cctv", "CCTV")]


def pill(label, on=False, icon=None):
    i = ic(icon, 16, OR if on else INK3, 2) if icon else ""
    return f'<div class="pl{" on" if on else ""}">{i}{label}</div>'


STARTER = (f'<div class="card"><div class="h card__t">Tell the engineer what’s wrong</div><div class="card__s">It helps them start fixing faster.</div>'
           f'<div class="lab">Device</div><div class="pls">{"".join(pill(n, k == "laptop", k) for k, n in DEVICES)}</div>'
           f'<div class="lab">Problem</div><div class="pls">{"".join(pill(p, p == "Slow performance") for p in PROBLEMS)}</div>'
           f'<div class="two"><div class="ob">{ic("camera", 18, INK2, 2)}Add photo</div><div class="ob ob--or">Send{ic("send", 17, "#FFFFFF", 2)}</div></div></div>')

f1 = header("Waiting for Engineer") + f'<div class="msgs">{sysmsg("Chat requested · Deepak will join shortly")}{STARTER}</div>' + COMPOSER

LAPTOP = img(APP + "assets/images/banners/repair.jpg", 400)
f2 = header("Call Active", timer="12:40") + f"""<div class="msgs">
{sysmsg("Deepak joined the chat · 10:02 AM")}
{me("Your selected device is laptop and your problem is Slow performance", "10:02 AM")}
{them("Hi! I’m Deepak. Is it slow from the moment it starts, or only after some time?", "10:03 AM")}
{me("From startup. Takes almost 5 minutes to open Chrome.", "10:03 AM")}
{me("This is what I see in Task Manager", "10:04 AM", LAPTOP)}
{them("Disk usage is at 100%. Let’s turn off a few startup apps first — open Task Manager → Startup tab.", "10:05 AM")}
</div>""" + COMPOSER

stars = "".join(ic("star", 30, OR if i < 4 else LINE2, 0, OR if i < 4 else LINE2) for i in range(5))
f3 = header("Chat completed", live=False) + f"""<div class="msgs">
{them("Done — it should boot in under a minute now. Restart once and check.", "10:16 AM")}
{me("Yes! Much faster. Thank you 🙏", "10:17 AM")}
{sysmsg("Chat completed · 15 min · ₹150 charged")}
<div class="card card--c"><div class="ok">{ic("check", 24, GREEN, 2.4)}</div><div class="h card__t">Chat completed</div>
  <div class="how">How was {NAME}?</div><div class="stars">{stars}</div>
  <div class="ta">Quick and clear help, laptop is fast again.</div>
  <div class="btn">Submit review</div><div class="btn btn--o">Book a service call{ic("arrow", 17, INK2, 2.2)}</div></div>
</div>"""

CSS = f"""
* {{ margin:0; padding:0; box-sizing:border-box; }}
body {{ background:#E5E7EB; font-family:'Inter',sans-serif; color:{INK2}; -webkit-font-smoothing:antialiased; display:flex; align-items:flex-start; justify-content:center; gap:40px; padding:24px 0; }}
.col {{ display:flex; flex-direction:column; }}
.cap {{ width:390px; font:600 12px/1 'JetBrains Mono',monospace; color:{INK3}; letter-spacing:.06em; margin-bottom:10px; }}
.screen {{ width:390px; height:844px; background:{BG2}; display:flex; flex-direction:column; position:relative; overflow:hidden; }}
.h {{ font-family:'Manrope',sans-serif; font-weight:800; color:{INK}; }}
.status {{ height:44px; padding:0 8px; display:flex; align-items:center; justify-content:space-between; font-weight:600; font-size:15px; color:{INK}; }}
.hdr {{ background:linear-gradient(135deg,#FFF1E6 0%,#FFDDC2 100%); padding:0 16px 14px; flex:none; }}
.bar {{ margin-top:6px; display:flex; align-items:center; gap:10px; }}
.back {{ width:40px; height:40px; border-radius:20px; background:#FFFFFF; border:1px solid #FFD3B0; display:flex; align-items:center; justify-content:center; flex-shrink:0; }}
.av {{ width:42px; height:42px; position:relative; flex-shrink:0; }}
.av img {{ width:42px; height:42px; border-radius:21px; object-fit:cover; }}
.av i {{ position:absolute; right:0; bottom:0; width:12px; height:12px; border-radius:6px; background:{GREEN}; border:2px solid #FFFFFF; }}
.who {{ flex:1; min-width:0; }}
.who__n {{ font-size:15.5px; }}
.who__s {{ font-size:12px; color:{INK3}; white-space:nowrap; }}
.end {{ height:34px; padding:0 14px; border-radius:17px; background:{RED_SOFT}; color:{RED}; font-size:13px; font-weight:700; display:flex; align-items:center; }}
.timer {{ margin-top:12px; height:40px; padding:0 12px; border-radius:14px; background:#FFFFFF; display:flex; align-items:center; gap:8px; font-size:13px; }}
.timer span {{ margin-left:auto; font-size:12.5px; font-weight:600; color:{INK3}; }}
.msgs {{ flex:1; padding:14px 16px; display:flex; flex-direction:column; justify-content:flex-end; overflow:hidden; }}
.sys {{ align-self:center; margin-bottom:12px; padding:6px 12px; border-radius:12px; background:#E9ECF1; font-size:12px; font-weight:500; color:{INK3}; }}
.row {{ display:flex; margin-bottom:10px; }}
.row.r {{ justify-content:flex-end; }}
.b {{ max-width:296px; padding:9px 12px 7px; font-size:13.5px; line-height:19px; }}
.me {{ background:linear-gradient(90deg,{OR},{OR2}); color:#FFFFFF; border-radius:18px 18px 4px 18px; }}
.them {{ background:#FFFFFF; color:{INK}; border-radius:18px 18px 18px 4px; box-shadow:0 2px 8px rgba(11,18,32,.05); }}
.nm {{ margin-bottom:2px; font-size:11px; font-weight:600; color:{OR}; }}
.tm {{ margin-top:2px; text-align:right; font-size:10px; color:{MUTED}; }}
.me .tm {{ color:rgba(255,255,255,.8); }}
.pic {{ width:200px; height:140px; border-radius:12px; object-fit:cover; margin:2px 0 4px; display:block; }}
.comp {{ flex:none; padding:10px 12px 30px; background:#FFFFFF; display:flex; align-items:center; gap:10px; }}
.inp {{ flex:1; height:48px; border-radius:24px; background:{BG2}; display:flex; align-items:center; gap:12px; padding:0 16px; font-size:14.5px; color:{MUTED}; }}
.send {{ width:48px; height:48px; border-radius:24px; background:linear-gradient(90deg,{OR},{OR2}); display:flex; align-items:center; justify-content:center; }}
.card {{ margin-bottom:8px; padding:16px; border-radius:20px; background:#FFFFFF; display:flex; flex-direction:column; }}
.card--c {{ align-items:center; padding:18px; }}
.card__t {{ font-size:16px; }}
.card__s {{ margin-top:2px; font-size:12.5px; color:{INK3}; }}
.lab {{ margin:14px 0 8px; font-size:12.5px; font-weight:600; color:{INK2}; }}
.pls {{ display:flex; flex-wrap:wrap; gap:8px; }}
.pl {{ padding:8px 12px; border-radius:20px; background:#FFFFFF; border:1px solid {LINE2}; display:flex; align-items:center; gap:6px; font-size:12.5px; font-weight:600; color:{INK2}; }}
.pl.on {{ background:{OR_SOFT}; border-color:{OR}; color:{OR}; }}
.two {{ margin-top:16px; display:flex; gap:10px; }}
.ob {{ flex:1; height:44px; border-radius:14px; border:1.5px solid {LINE}; display:flex; align-items:center; justify-content:center; gap:8px; font-size:13.5px; font-weight:600; color:{INK2}; }}
.ob--or {{ background:{OR}; border-color:{OR}; color:#FFFFFF; }}
.ok {{ width:52px; height:52px; border-radius:26px; background:{GREEN_SOFT}; display:flex; align-items:center; justify-content:center; margin-bottom:10px; }}
.how {{ margin-top:14px; font-size:13.5px; font-weight:600; color:{INK2}; }}
.stars {{ margin-top:8px; display:flex; gap:4px; }}
.ta {{ margin-top:10px; width:100%; height:64px; border-radius:14px; border:1.5px solid {LINE}; padding:12px 14px; font-size:13.5px; color:{INK}; }}
.btn {{ margin-top:10px; width:100%; height:46px; border-radius:14px; background:{OR}; color:#FFFFFF; font-size:14.5px; font-weight:600; display:flex; align-items:center; justify-content:center; gap:8px; }}
.btn--o {{ background:#FFFFFF; border:1.5px solid {LINE}; color:{INK2}; }}
.homebar {{ position:absolute; bottom:8px; left:128px; width:134px; height:5px; border-radius:3px; background:{INK}; }}
"""

frames = [("01 · NEW CHAT — PICK DEVICE & PROBLEM", f1), ("02 · CHAT ACTIVE", f2), ("03 · CHAT COMPLETED + REVIEW", f3)]
page = (f'<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=390"><title>FixPapa App — Tech support chat</title>'
        f'<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&family=Manrope:wght@600;700;800&family=JetBrains+Mono:wght@600&display=swap" rel="stylesheet">'
        f'<style>{CSS}</style></head><body>'
        + "".join(f'<div class="col"><div class="cap">{c}</div><div class="screen">{b}<div class="homebar"></div></div></div>' for c, b in frames) + "</body></html>")
open(OUT, "w").write(page)
print("wrote", OUT, len(page) // 1024, "KB")
