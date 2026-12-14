"""Generate design-html/18-my-repairs.html (My repairs tab: list + empty) and design-html/19-ticket-detail.html
(repair ticket: engineer assigned + completed). Data: repairs_sample.json — SAMPLE data in the real API shape
(the ticket APIs need a login, so nothing live is captured).
Same layout as lib/features/bookings/bookings_screen.dart and booking_detail_screen.dart.

Run: python3 -I gen_repairs.py <generators dir> <out dir>
Figma-safe: flexbox only, no pseudo elements / sticky / line-clamp.
"""
import copy
import html
import json
import re
import sys
from datetime import datetime, timedelta, timezone

SP, OUTDIR = sys.argv[1], sys.argv[2]
APP = "/home/sharasti/theme/customer-app/"
e = html.escape
IST = timezone(timedelta(hours=5, minutes=30))

INK, INK2, INK3, MUTED = "#0B1220", "#1E293B", "#475569", "#94A3B8"
OR, OR2, OR_SOFT, LINE, LINE2, BG2, NAVY = "#FF6A00", "#FF8A1F", "#FFF4EC", "#EEF0F4", "#D5DBE5", "#F6F7F9", "#1A2540"
GREEN, GREEN_SOFT, RED, RED_SOFT, AMBER, AMBER_SOFT, BLUE, BLUE_SOFT = "#16A34A", "#DCFCE7", "#DC2626", "#FEE2E2", "#B45309", "#FEF3C7", "#2563EB", "#EFF6FF"

P = dict(re.findall(r"^  '(\w+)': '(.*)',$", open(APP + "lib/shared/widgets/app_icons_data.dart").read(), re.M))
LABEL = dict(re.findall(r"^  '(\w+)': '([^']*)',$", open(APP + "lib/core/utils/enums.dart").read().split("enumStatusColor")[0], re.M))


def ic(name, size=20, color=INK2, sw=1.8, fill="none"):
    return (f'<svg width="{size}" height="{size}" viewBox="0 0 24 24" fill="{fill}" stroke="{color}" '
            f'stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round">{P[name]}</svg>')


def inr(v):
    s = f"{int(v)}"
    if len(s) > 3:
        head, tail, parts = s[:-3], s[-3:], []
        while len(head) > 2:
            parts.insert(0, head[-2:])
            head = head[:-2]
        if head:
            parts.insert(0, head)
        s = ",".join(parts) + "," + tail
    return "₹" + s


def when(unix):
    return datetime.fromtimestamp(unix, IST).strftime("%d %b, %I:%M %p").replace(" 0", " ")


def ymd(s):
    return datetime.strptime(s, "%Y-%m-%d").strftime("%a, %-d %b")


def slot(s):  # prettySlot()
    m = re.match(r"(\d{2}):00(AM|PM) - (\d{2}):00(AM|PM)", s or "")
    if not m:
        return s or ""
    a, b = int(m[1]), int(m[3])
    return f"{a} – {b} {m[4]}" if m[2] == m[4] else f"{a} {m[2]} – {b} {m[4]}"


# --- same rules as ticketStep() / ticketTone() / deviceIcon() in bookings_screen.dart
def step(s):
    if s.startswith("cancelled"):
        return -1
    if s in ("pending", "reopen_by_customer"):
        return 0
    if s in ("in_progress", "pickup_requested_by_engineer", "pickup_by_engineer", "escalated_by_engineer"):
        return 2
    if s in ("payment_pending", "completed"):
        return 3
    return 1


def tone(s):
    if s.startswith("cancelled"):
        return RED, RED_SOFT
    if s == "completed":
        return GREEN, GREEN_SOFT
    if s in ("payment_pending", "reopen_by_customer", "escalated_by_engineer", "engineer_not_available"):
        return AMBER, AMBER_SOFT
    if s == "pending":
        return OR, OR_SOFT
    return OR, OR_SOFT  # assigned / in progress — orange (user, 2026-12-08)


def device(text):
    t = (text or "").lower()
    for k in ("laptop", "desktop", "printer", "cctv", "monitor", "server"):
        if k in t:
            return k
    return "wrench"


def pill(s):
    fg, bg = tone(s)
    return f'<div class="pl" style="background:{bg};color:{fg}"><span class="pl__d" style="background:{fg}"></span>{e(LABEL.get(s, s))}</div>'


STEPS = ["Booked", "Assigned", "Repairing", "Done"]


def tracker(s, big=False):
    n = step(s)
    if n < 0:
        return f'<div class="cx">{ic("x", 14, RED, 2.4)}This ticket was cancelled</div>'
    out = []
    for i, lbl in enumerate(STEPS):
        done, cur = i < n or (i == n and s == "completed"), i == n and s != "completed"
        dot = (f'<div class="tk__d tk__d--done">{ic("check", 11, "#FFFFFF", 3)}</div>' if done
               else f'<div class="tk__d tk__d--cur"><span></span></div>' if cur else '<div class="tk__d"></div>')
        line = "" if i == 3 else f'<div class="tk__l{" tk__l--on" if i < n else ""}"></div>'
        out.append(f'<div class="tk__s"><div class="tk__r">{dot}{line}</div><div class="tk__t{" tk__t--on" if done or cur else ""}">{lbl}</div></div>')
    return f'<div class="tk{" tk--big" if big else ""}">{"".join(out)}</div>'


D = json.load(open(f"{SP}/repairs_sample.json"))
STATUS = [("pending", "Pending"), ("in_progress", "In progress"), ("completed", "Completed"), ("reopen_by_customer", "Re-opened"), ("cancelled", "Cancelled")]

BASE_CSS = f"""
* {{ margin:0; padding:0; box-sizing:border-box; }}
body {{ background:#E5E7EB; font-family:'Inter',sans-serif; color:{INK2}; -webkit-font-smoothing:antialiased; display:flex; justify-content:center; align-items:flex-start; gap:40px; padding:24px 0; }}
.col {{ display:flex; flex-direction:column; gap:10px; }}
.frame-title {{ font-size:13px; font-weight:700; letter-spacing:.6px; color:{INK3}; }}
.screen {{ width:390px; background:{BG2}; display:flex; flex-direction:column; overflow:hidden; position:relative; }}
.h {{ font-family:'Manrope',sans-serif; font-weight:800; color:{INK}; }}
.mono {{ font-family:'JetBrains Mono',monospace; }}
.hdr {{ background:linear-gradient(135deg,{OR} 0%,{OR2} 100%); display:flex; flex-direction:column; padding-bottom:16px; }}
.status {{ height:44px; padding:0 24px; display:flex; align-items:center; justify-content:space-between; font-weight:600; font-size:15px; color:#FFFFFF; }}
.top {{ padding:6px 16px 0; display:flex; align-items:center; gap:12px; }}
.circ {{ width:40px; height:40px; border-radius:20px; background:#FFFFFF; display:flex; align-items:center; justify-content:center; box-shadow:0 3px 10px rgba(122,46,0,.12); flex-shrink:0; }}
.ttl {{ flex:1; min-width:0; display:flex; flex-direction:column; }}
.ttl__h {{ font-size:22px; line-height:27px; color:#FFFFFF; }}
.ttl__s {{ font-size:12.5px; font-weight:500; color:rgba(255,255,255,.88); display:flex; align-items:center; gap:5px; }}
.pl {{ height:24px; padding:0 9px; border-radius:12px; font-size:11.5px; font-weight:700; display:flex; align-items:center; gap:5px; white-space:nowrap; flex-shrink:0; }}
.pl__d {{ width:6px; height:6px; border-radius:3px; }}
.tk {{ display:flex; }}
.tk__s {{ flex:1; display:flex; flex-direction:column; }}
.tk__r {{ display:flex; align-items:center; }}
.tk__d {{ width:18px; height:18px; border-radius:9px; background:#FFFFFF; border:2px solid {LINE2}; display:flex; align-items:center; justify-content:center; flex-shrink:0; }}
.tk__d--done {{ background:{GREEN}; border-color:{GREEN}; }}
.tk__d--cur {{ border-color:{OR}; }}
.tk__d--cur span {{ width:8px; height:8px; border-radius:4px; background:{OR}; }}
.tk__l {{ flex:1; height:2px; background:{LINE2}; margin:0 4px; }}
.tk__l--on {{ background:{GREEN}; }}
.tk__t {{ margin-top:5px; font-size:10.5px; font-weight:500; color:{MUTED}; }}
.tk__t--on {{ color:{INK}; font-weight:700; }}
.tk--big .tk__d {{ width:22px; height:22px; border-radius:11px; }}
.tk--big .tk__t {{ font-size:11.5px; }}
.cx {{ height:34px; padding:0 12px; border-radius:10px; background:{RED_SOFT}; color:{RED}; font-size:12.5px; font-weight:600; display:flex; align-items:center; gap:6px; }}
.help {{ margin:16px 16px 0; padding:14px; border-radius:18px; background:{INK}; display:flex; align-items:center; gap:12px; }}
.help__ic {{ width:44px; height:44px; border-radius:22px; background:{NAVY}; display:flex; align-items:center; justify-content:center; flex-shrink:0; }}
.help__t {{ flex:1; display:flex; flex-direction:column; gap:3px; }}
.help__h {{ font-family:'Manrope',sans-serif; font-weight:800; font-size:14px; color:#FFFFFF; }}
.help__s {{ font-size:12px; color:{MUTED}; }}
.help__go {{ width:34px; height:34px; border-radius:17px; background:{OR}; display:flex; align-items:center; justify-content:center; flex-shrink:0; }}
.nav {{ position:absolute; left:0; right:0; bottom:0; height:84px; background:#FFFFFF; border-top:1px solid {LINE}; display:flex; padding:10px 8px 0; }}
.nv {{ flex:1; display:flex; flex-direction:column; align-items:center; gap:4px; font-size:11px; font-weight:500; color:{MUTED}; }}
.nv--on {{ color:{OR}; font-weight:600; }}
"""


def page(title, css, body):
    return f"""<!doctype html><html><head><meta charset="utf-8">
<meta name="viewport" content="width=390">
<title>FixPapa App — {title}</title>
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&family=Manrope:wght@600;700;800&family=JetBrains+Mono:wght@600;700&display=swap" rel="stylesheet">
<style>{BASE_CSS}{css}</style></head><body>
{body}
</body></html>"""


def help_card(h, s):
    return (f'<div class="help"><div class="help__ic">{ic("headset", 22, OR, 1.8)}</div><div class="help__t"><div class="help__h">{h}</div>'
            f'<div class="help__s">{s}</div></div><div class="help__go">{ic("arrow", 16, "#FFFFFF", 2.2)}</div></div>')


# ------------------------------------------------------------------ 18 · My repairs
LIST_CSS = f"""
.book {{ height:38px; padding:0 14px; border-radius:19px; background:#FFFFFF; color:{OR}; font-size:13px; font-weight:700; display:flex; align-items:center; gap:5px; box-shadow:0 3px 10px rgba(122,46,0,.12); flex-shrink:0; }}
.tabs {{ background:#FFFFFF; border-bottom:1px solid {LINE}; padding:0 8px; display:flex; overflow:hidden; flex-shrink:0; }}
.tab {{ height:48px; padding:0 10px; border-bottom:2.5px solid transparent; color:{INK3}; font-size:13px; font-weight:600; display:flex; align-items:center; gap:6px; flex-shrink:0; }}
.tab__n {{ min-width:20px; height:20px; padding:0 6px; border-radius:10px; background:{BG2}; color:{INK3}; font-size:11px; font-weight:700; display:flex; align-items:center; justify-content:center; }}
.tab--on {{ color:{OR}; font-weight:700; border-bottom-color:{OR}; }}
.tab--on .tab__n {{ background:{OR}; color:#FFFFFF; }}
.list {{ padding:12px 16px 0; display:flex; flex-direction:column; gap:10px; }}
.cnt {{ padding:16px 16px 8px; font-size:12.5px; color:{INK3}; }}
.cnt b {{ color:{INK}; }}
.rws {{ background:#FFFFFF; border-top:1px solid {LINE}; border-bottom:1px solid {LINE}; display:flex; flex-direction:column; }}
.rw {{ padding:14px 16px; display:flex; align-items:center; gap:12px; }}
.rw + .rw {{ border-top:1px solid {LINE}; margin-left:68px; padding-left:0; }}
.rw__ic {{ width:40px; height:40px; border-radius:12px; background:{BG2}; display:flex; align-items:center; justify-content:center; flex-shrink:0; }}
.rw + .rw .rw__ic {{ margin-left:-52px; }}
.rw__b {{ flex:1; min-width:0; display:flex; flex-direction:column; gap:2px; }}
.rw__t {{ font-size:14.5px; line-height:19px; font-weight:700; color:{INK}; white-space:nowrap; overflow:hidden; text-overflow:ellipsis; }}
.rw__n {{ font-size:12px; color:{MUTED}; }}
.rw__s {{ margin-top:4px; display:flex; align-items:center; gap:6px; font-size:12.5px; font-weight:600; color:{INK2}; }}
.rw__d {{ width:7px; height:7px; border-radius:4px; }}
.rw__pay {{ margin-left:auto; color:{OR}; font-weight:700; }}
.tc {{ padding:14px; border-radius:16px; background:#FFFFFF; border:1px solid {LINE}; display:flex; flex-direction:column; }}
.tc__top {{ display:flex; gap:12px; align-items:center; }}
.tc__ic {{ width:40px; height:40px; border-radius:12px; background:{BG2}; display:flex; align-items:center; justify-content:center; flex-shrink:0; }}
.tc__b {{ flex:1; min-width:0; display:flex; flex-direction:column; gap:2px; }}
.tc__t {{ font-size:14.5px; line-height:19px; font-weight:700; color:{INK}; white-space:nowrap; overflow:hidden; text-overflow:ellipsis; }}
.tc__n {{ font-size:12px; color:{MUTED}; }}
.tc__ft {{ margin-top:12px; display:flex; align-items:center; justify-content:space-between; gap:10px; }}
.tc__w {{ font-size:12px; font-weight:600; color:{INK3}; white-space:nowrap; overflow:hidden; text-overflow:ellipsis; }}
.tc__w--m {{ color:{MUTED}; font-weight:500; }}
.sgs {{ margin-top:12px; display:flex; gap:4px; }}
.sg {{ flex:1; height:3px; border-radius:2px; }}
.st {{ display:flex; align-items:center; gap:6px; font-size:12.5px; font-weight:600; color:{INK2}; white-space:nowrap; }}
.st__d {{ width:7px; height:7px; border-radius:4px; }}
.hl {{ margin:16px 16px 0; height:52px; padding:0 14px; border-radius:16px; background:#FFFFFF; border:1px solid {LINE}; display:flex; align-items:center; gap:10px; font-size:13px; color:{INK3}; }}
.hl span {{ flex:1; }}
.hl b {{ color:{OR}; font-weight:700; }}
.empty {{ margin:40px 24px 0; display:flex; flex-direction:column; align-items:center; text-align:center; }}
.empty__ic {{ width:96px; height:96px; border-radius:48px; background:{OR_SOFT}; display:flex; align-items:center; justify-content:center; }}
.empty__h {{ margin-top:16px; font-size:18px; }}
.empty__s {{ margin-top:6px; font-size:13px; line-height:19px; color:{INK3}; }}
.empty__b {{ margin-top:18px; height:48px; padding:0 22px; border-radius:16px; background:{OR}; color:#FFFFFF; font-size:14.5px; font-weight:700; display:flex; align-items:center; gap:8px; }}
.spacer {{ height:104px; flex-shrink:0; }}
"""


def bar(s):  # thin 4-part progress bar — same as TicketBar in bookings_screen.dart
    n = step(s)
    if n < 0:
        return ""
    on = n + 1 if s == "completed" else n
    segs = "".join(f'<div class="sg" style="background:{OR if i < max(on, n + 1) else LINE}"></div>' for i in range(4))
    return f'<div class="sgs">{segs}</div>'


def ticket_card(t):  # simple row — same as _TicketRow in bookings_screen.dart
    s = t["status"]
    pay = '<span class="rw__pay">Pay now</span>' if s == "payment_pending" else ""
    return f"""<div class="rw">
  <div class="rw__ic">{ic(device(t["task_title"]), 20, INK3, 1.8)}</div>
  <div class="rw__b"><div class="rw__t">{e(t["task_title"])}</div><div class="rw__n">#{t["service_call_number"]} · {when(t["created_at"]).split(",")[0]}</div>
    <div class="rw__s"><span class="rw__d" style="background:{tone(s)[0]}"></span>{e(LABEL.get(s, s))}{pay}</div></div>
  {ic("right", 18, LINE2, 2)}
</div>"""


def list_header(active):
    tabs = "".join(f'<div class="tab{" tab--on" if k == active else ""}">{l}' + (f'<span class="tab__n">{D["counts"][k]}</span>' if D["counts"].get(k) else "") + "</div>"
                   for k, l in STATUS)
    open_n = D["counts"]["pending"] + D["counts"]["in_progress"]
    return f"""<div class="hdr">
  <div class="status"><span>9:41</span><span style="font-size:12px">●●● ▮</span></div>
  <div class="top"><div class="ttl"><div class="h ttl__h">My repairs</div><div class="ttl__s">{open_n} open · {D["counts"]["completed"]} completed</div></div>
    <div class="book">{ic("plus", 16, OR, 2.4)}Book repair</div></div>
</div>
<div class="tabs">{tabs}</div>"""


NAV = (f'<div class="nav"><div class="nv">{ic("home", 22, MUTED)}Home</div><div class="nv nv--on">{ic("wrench", 22, OR, 2)}Bookings</div>'
       f'<div class="nv">{ic("user", 22, MUTED)}Account</div></div>')

f_list = (f'<div class="screen" style="height:1240px">{list_header("pending")}'
          f'<div class="cnt"><b>{len(D["list"])} tickets</b> · newest first</div>'
          f'<div class="rws">{"".join(ticket_card(t) for t in D["list"])}</div>'
          f'<div class="hl">{ic("headset", 18, INK3, 1.8)}<span>Need help with a repair?</span><b>Chat with support</b>{ic("right", 15, OR, 2.2)}</div><div class="spacer"></div>{NAV}</div>')
f_empty = (f'<div class="screen" style="height:844px">{list_header("reopen_by_customer")}'
           f'<div class="empty"><div class="empty__ic">{ic("wrench", 40, OR, 1.6)}</div><div class="h empty__h">No re-opened repairs</div>'
           f'<div class="empty__s">If a fixed device gives trouble again, you can re-open its ticket and it will show up here.</div>'
           f'<div class="empty__b">{ic("plus", 18, "#FFFFFF", 2.4)}Book a repair</div></div>{NAV}</div>')
open(f"{OUTDIR}/18-my-repairs.html", "w").write(page("My repairs", LIST_CSS,
    f'<div class="col"><div class="frame-title">01 · MY REPAIRS — PENDING</div>{f_list}</div>'
    f'<div class="col"><div class="frame-title">02 · EMPTY TAB</div>{f_empty}</div>'))

# ------------------------------------------------------------------ 19 · Ticket detail
DET_CSS = f"""
.hdr {{ background:linear-gradient(90deg,{OR} 0%,{OR2} 100%); }}
.sum {{ background:#FFFFFF; padding:18px 16px 16px; border-bottom:1px solid {LINE}; display:flex; flex-direction:column; }}
.sum__t {{ font-size:19px; line-height:25px; }}
.sum__d {{ margin-top:4px; font-size:13px; line-height:19px; color:{INK3}; }}
.st {{ margin-top:12px; display:flex; align-items:center; gap:6px; font-size:13px; font-weight:600; color:{INK2}; }}
.st__d {{ width:7px; height:7px; border-radius:4px; }}
.pr {{ margin-top:14px; display:flex; }}
.pr__s {{ flex:1; display:flex; flex-direction:column; gap:6px; }}
.pr__b {{ height:3px; border-radius:2px; margin-right:4px; }}
.pr__t {{ font-size:11px; font-weight:500; color:{MUTED}; }}
.pr__t--on {{ color:{INK}; font-weight:600; }}
.lb {{ padding:20px 16px 8px; font-size:11.5px; font-weight:700; letter-spacing:.6px; color:{MUTED}; }}
.blk {{ background:#FFFFFF; border-top:1px solid {LINE}; border-bottom:1px solid {LINE}; display:flex; flex-direction:column; }}
.r {{ margin-left:16px; padding:13px 16px 13px 0; display:flex; align-items:center; gap:12px; font-size:13.5px; color:{INK3}; }}
.r + .r {{ border-top:1px solid {LINE}; }}
.r__b {{ flex:1; min-width:0; display:flex; flex-direction:column; gap:2px; }}
.r__t {{ font-size:14px; font-weight:600; color:{INK}; }}
.r__s {{ font-size:12.5px; color:{MUTED}; }}
.r__v {{ font-weight:600; color:{INK}; text-align:right; }}
.r__a {{ font-weight:700; color:{OR}; }}
.r__x {{ font-size:12.5px; font-weight:600; color:{RED}; }}
.r--tot {{ color:{INK}; font-weight:700; }}
.r--tot .r__v {{ font-family:'Manrope',sans-serif; font-weight:800; font-size:17px; }}
.otp {{ font-family:'JetBrains Mono',monospace; font-size:18px; font-weight:700; letter-spacing:6px; color:{OR}; }}
.av {{ width:36px; height:36px; border-radius:18px; background:{BG2}; color:{INK3}; font-size:13px; font-weight:700; display:flex; align-items:center; justify-content:center; flex-shrink:0; }}
.lg {{ margin-left:16px; padding:12px 16px 0 0; display:flex; gap:12px; }}
.lg__r {{ width:10px; display:flex; flex-direction:column; align-items:center; flex-shrink:0; }}
.lg__d {{ margin-top:5px; width:8px; height:8px; border-radius:4px; background:{LINE2}; }}
.lg__d--on {{ background:{OR}; }}
.lg__l {{ flex:1; width:1.5px; background:{LINE}; margin:4px 0 0; }}
.lg__b {{ flex:1; padding-bottom:12px; display:flex; flex-direction:column; gap:2px; }}
.lg__t {{ font-size:13px; font-weight:600; color:{INK}; }}
.lg__c {{ font-size:12.5px; color:{INK3}; }}
.lg__m {{ font-size:11.5px; color:{MUTED}; }}
.stars {{ display:flex; gap:4px; }}
.ta {{ margin:0 16px 14px; height:56px; border-radius:12px; border:1px solid {LINE}; padding:10px 12px; font-size:13px; color:{MUTED}; }}
.sub {{ margin:14px 16px 0; height:48px; border-radius:14px; background:{OR}; color:#FFFFFF; font-size:14.5px; font-weight:700; display:flex; align-items:center; justify-content:center; }}
.cxl {{ margin:18px 16px 0; height:44px; display:flex; align-items:center; justify-content:center; font-size:13.5px; font-weight:600; color:{RED}; }}
.foot {{ position:absolute; left:0; right:0; bottom:0; padding:12px 16px 26px; background:#FFFFFF; border-top:1px solid {LINE}; display:flex; align-items:center; gap:14px; }}
.foot__p {{ display:flex; flex-direction:column; }}
.foot__l {{ font-size:11.5px; color:{INK3}; }}
.foot__v {{ font-size:19px; line-height:24px; }}
.foot__btn {{ flex:1; height:50px; border-radius:16px; background:{OR}; color:#FFFFFF; font-size:15px; font-weight:700; display:flex; align-items:center; justify-content:center; }}
.spacer {{ flex-shrink:0; }}
"""


def initials(n):
    return "".join(w[0] for w in n.split()[:2]).upper()


def progress(s):  # same as TicketProgress in booking_detail_screen.dart — orange only
    n = step(s)
    if n < 0:
        return ""
    on = 4 if s == "completed" else n + 1
    return '<div class="pr">' + "".join(
        f'<div class="pr__s"><div class="pr__b" style="background:{OR if i < on else LINE}"></div><div class="pr__t{" pr__t--on" if i < on else ""}">{l}</div></div>'
        for i, l in enumerate(STEPS)) + "</div>"


def rows(*rs):
    return '<div class="blk">' + "".join(rs) + "</div>"


def kv(k, v, cls=""):
    return f'<div class="r {cls}"><span style="flex:1">{k}</span><span class="r__v">{v}</span></div>'


def detail(d):
    s = d["status"]
    payable = d["total_amount"] - d["total_discount"]
    paid = d["payment_status"] == "success"
    done = s == "completed"
    fg = tone(s)[0]
    out = [f"""<div class="hdr">
  <div class="status"><span>9:41</span><span style="font-size:12px">●●● ▮</span></div>
  <div class="top"><div class="circ">{ic("back", 20, INK, 2)}</div>
    <div class="ttl"><div class="h ttl__h">Repair ticket</div><div class="ttl__s"><span class="mono">#{d["service_call_number"]}</span>{ic("doc", 13, "#FFFFFF", 2)}</div></div>
    <div class="circ">{ic("headset", 20, INK, 1.9)}</div></div>
</div>""",
           f"""<div class="sum"><div class="h sum__t">{e(d["task_title"])}</div><div class="sum__d">{e(d["task_description"])}</div>
  <div class="st"><span class="st__d" style="background:{fg}"></span>{e(LABEL.get(s, s))}</div>{progress(s)}</div>"""]
    if not done and d.get("service_otp"):
        out.append(rows(f'<div class="r"><div class="r__b"><div class="r__t">Service OTP</div><div class="r__s">Share with the engineer when they arrive</div></div><div class="otp">{d["service_otp"]}</div></div>'))
    if done:
        stars = lambda n: '<div class="stars">' + "".join(ic("star", 22, OR if k < n else LINE2, 1.4, OR if k < n else "#FFFFFF") for k in range(5)) + "</div>"
        out.append('<div class="lb">RATE YOUR SERVICE</div>' + rows(
            f'<div class="r"><div class="av">{initials(d["engineer_full_name"])}</div><div class="r__b"><div class="r__t">{e(d["engineer_full_name"])}</div><div class="r__s">Engineer</div></div>{stars(4)}</div>'
            '<div class="ta">Tell us how it went (optional)</div>'
            f'<div class="r" style="border-top:1px solid {LINE}"><div class="av">{ic("office", 16, INK3, 1.8)}</div><div class="r__b"><div class="r__t">{e(d["partner_full_name"])}</div><div class="r__s">Service partner</div></div>{stars(0)}</div>')
            + '<div class="sub">Submit review</div>')
    else:
        out.append('<div class="lb">VISIT</div>' + rows(
            kv("Engineer visit", f'{ymd(d["engineer_preferred_date"])} · {slot(d["engineer_preferred_time"])}'),
            kv("You asked for", f'{ymd(d["preferred_date"])} · {slot(d["preferred_time"])}')))
    out.append('<div class="lb">SERVICE TEAM</div>' + rows(
        f'<div class="r"><div class="av">{initials(d["engineer_full_name"])}</div><div class="r__b"><div class="r__t">{e(d["engineer_full_name"])}</div>'
        f'<div class="r__s">Engineer · ★ {d["engineer_average_ratings"]} · {d["engineer_total_experience"]} yrs</div></div></div>',
        f'<div class="r"><div class="av">{ic("office", 16, INK3, 1.8)}</div><div class="r__b"><div class="r__t">{e(d["partner_full_name"])}</div><div class="r__s">Service partner · {d["partner_unique_code"]}</div></div></div>'))
    out.append('<div class="lb">ADDRESS</div>' + rows(
        f'<div class="r"><div class="r__b"><div class="r__t" style="font-weight:500">{e(d["address"])}, {e(d["street"])}</div></div><span class="r__a">Map</span></div>'))
    out.append('<div class="lb">DEVICES</div>' + rows(*[
        f'<div class="r"><div class="r__b"><div class="r__t">{e(it["product_category_name"])} · {e(it["brand_name"])}</div>'
        f'<div class="r__s">{e(it["description"])} · Qty {it["quantity"]}</div>'
        + ('' if done else '<div class="r__x" style="margin-top:4px">Cancel item</div>') +
        f'</div><span class="r__v">{inr(it["total_amount"])}</span></div>' for it in d["service_call_items"]]))
    out.append('<div class="lb">BILL</div>' + rows(
        kv("Service cost", inr(d["total_amount"])), kv("Discount", f'<span style="color:{GREEN}">−{inr(d["total_discount"])}</span>'),
        kv("Paid ✓" if paid else "To pay", inr(payable), "r--tot")))
    logs = d["service_call_logs"]
    out.append('<div class="lb">UPDATES</div><div class="blk">' + "".join(
        f'<div class="lg"><div class="lg__r"><div class="lg__d{" lg__d--on" if i == 0 else ""}"></div>{"<div class=lg__l></div>" if i < len(logs) - 1 else ""}</div>'
        f'<div class="lg__b"><div class="lg__t">{e(l["description"])}</div>{f"<div class=lg__c>{e(l[chr(99)+chr(111)+chr(109)+chr(109)+chr(101)+chr(110)+chr(116)])}</div>" if l["comment"] else ""}'
        f'<div class="lg__m">{when(l["created_at"])} · {e(l["action_by_user_full_name"])}</div></div></div>' for i, l in enumerate(logs)) + "</div>")
    out.append('<div style="height:20px"></div>' + rows(
        f'<div class="r"><span style="flex:1;color:{INK}">Ticket details</span>{ic("right", 16, LINE2, 2)}</div>',
        f'<div class="r">{ic("headset", 18, INK3, 1.8)}<span style="flex:1">Need help?</span><span class="r__a">Chat with support</span></div>'))
    if not done:
        out.append('<div class="cxl">Cancel this ticket</div>')
    foot = "" if paid or payable <= 0 else (
        f'<div class="foot"><div class="foot__p"><div class="foot__l">To pay</div><div class="h foot__v">{inr(payable)}</div></div><div class="foot__btn">Pay now</div></div>')
    out.append(f'<div class="spacer" style="height:{110 if foot else 28}px"></div>' + foot)
    return '<div class="screen">' + "".join(out) + "</div>"


d1 = D["detail"]
d2 = copy.deepcopy(d1)
d2.update(status="completed", payment_status="success", service_otp="")
d2["service_call_items"][0]["status"] = "completed"
d2["service_call_logs"] = [{"description": "Completed", "comment": "Replaced DC-in jack. Laptop charging and booting normally.", "created_at": 1796727600,
                            "action_by_user_full_name": "Amit Kumar", "action_by": "engineer"},
                           {"description": "Payment received", "comment": "", "created_at": 1796727000, "action_by_user_full_name": "You", "action_by": "customer"}] + d1["service_call_logs"]
open(f"{OUTDIR}/19-ticket-detail.html", "w").write(page("Repair ticket", DET_CSS,
    f'<div class="col"><div class="frame-title">01 · TICKET — ENGINEER ASSIGNED</div>{detail(d1)}</div>'
    f'<div class="col"><div class="frame-title">02 · TICKET — COMPLETED (RATE SERVICE)</div>{detail(d2)}</div>'))
print("wrote 18-my-repairs.html + 19-ticket-detail.html")
