"""Generate design-html/22-order-detail.html — Order details (MINIMAL): orange header (back, title, copyable #number, support),
white summary (dot + status, total, placed date · N items), ITEMS divider rows (photo, name, price · qty, dot + status, Track →
small orange timeline), PAYMENT key/value rows, "Problem with this order?" help row.
Frames: 01 product order (updates open) · 02 repair payment + AMC plan. SAMPLE data, photos from refurb_list.json.
Same layout as lib/features/account/order_detail_screen.dart.

Run: python3 -I gen_order_detail.py <generators dir> <out>
Figma-safe: inlined images, flexbox only, no pseudo elements / sticky / line-clamp.
"""
import html
import json
import re
import sys
from urllib.parse import quote

sys.path.insert(0, sys.argv[1])
from figma_safe import img  # noqa: E402

SP, OUT = sys.argv[1], sys.argv[2]
APP = "/home/sharasti/theme/customer-app/"
CDN = "https://cdn.fixpapa.com/"
e = html.escape

INK, INK2, INK3, MUTED = "#0B1220", "#1E293B", "#475569", "#94A3B8"
OR, OR2, LINE, LINE2, BG2 = "#FF6A00", "#FF8A1F", "#EEF0F4", "#D5DBE5", "#F6F7F9"
GREEN, RED, AMBER = "#16A34A", "#DC2626", "#D97706"

P = dict(re.findall(r"^  '(\w+)': '(.*)',$", open(APP + "lib/shared/widgets/app_icons_data.dart").read(), re.M))


def ic(name, size=20, color=INK2, sw=1.8, fill="none"):
    return (f'<svg width="{size}" height="{size}" viewBox="0 0 24 24" fill="{fill}" stroke="{color}" '
            f'stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round">{P[name]}</svg>')


def inr(v):
    s = str(int(round(v)))
    if len(s) > 3:
        head, tail, parts = s[:-3], s[-3:], []
        while len(head) > 2:
            parts.insert(0, head[-2:])
            head = head[:-2]
        if head:
            parts.insert(0, head)
        s = ",".join(parts) + "," + tail
    return "₹" + s


items = json.load(open(f"{SP}/refurb_list.json"))["data"]["items"]


def photo(i):
    g = [x for x in items[i].get("product_gallery") or [] if not x.lower().endswith(".avif")]
    return img(CDN + "product_gallery/" + quote(g[0] if g else "default_image.png"), 120)


def short(i):
    n = re.sub(r"\(\s*Refurbished\s*\)", "", items[i]["product_name"], flags=re.I).strip().strip('"')
    return re.split(r"\s*\|\s*|\s+/\s*|\s*/\s+", n)[0]



def tone(s):  # orderTone() in orders_screen.dart
    if s == "cancelled":
        return RED
    if s in ("delivered", "refunded", "completed", "exchanged"):
        return GREEN
    if "requested" in s or "initiated" in s or s == "returned":
        return AMBER
    return OR


def lbl(t):
    return f'<div class="lb">{t}</div>'


def dot(st, text):
    return f'<div class="st"><span class="dot" style="background:{tone(st)}"></span>{text}</div>'


def kv(k, v, cls=""):
    return f'<div class="r"><div class="r__in kv"><span class="k">{k}</span><span class="v {cls}">{v}</span></div></div>'


TL = [("Order pending", "06 Dec 2026", True), ("Order accepted", "06 Dec 2026", True)]


def timeline():
    out = ""
    for i, (t, d, done) in enumerate(TL):
        last = i == len(TL) - 1
        out += (f'<div class="tl"><div class="tl__rail"><span class="tl__dot{" on" if done else ""}"></span>'
                + ("" if last else f'<span class="tl__ln{" on" if done and TL[i + 1][2] else ""}"></span>') + '</div>'
                f'<div class="tl__b"><div class="tl__t{" off" if not done else ""}">{t}</div>' + (f'<div class="tl__d">{d}</div>' if d else "") + '</div></div>')
    return out


def item(i, price, mrp, st, stl, track):
    return (f'<div class="r"><div class="r__in it"><div class="ph"><img src="{photo(i)}" alt=""></div><div class="it__b">'
            f'<div class="it__t">{e(short(i))}</div><div class="it__p"><b>{inr(price)}</b>' + (f'<s>{inr(mrp)}</s>' if mrp else "") + '<span>· Qty 1</span></div>'
            f'<div class="it__row">{dot(st, stl)}<span class="lnk">{"Hide updates" if track else "Track"}</span></div>'
            + (f'<div class="tls">{timeline()}</div>' if track else "") + '</div></div></div>')


def hdr(num):
    return (f'<div class="hdr"><div class="status"><span>9:41</span><span style="font-size:12px">●●● ▮</span></div>'
            f'<div class="top"><div class="circ">{ic("back", 20, INK, 2)}</div><div class="ttl"><div class="h ttl__h">Order details</div>'
            f'<div class="ttl__s">#{num} {ic("doc", 13, "rgba(255,255,255,.88)", 2)}</div></div><div class="circ">{ic("headset", 19, INK, 1.9)}</div></div></div>')


def summary(st, stl, total, sub):
    return f'<div class="sum">{dot(st, stl)}<div class="h sum__p">{inr(total)}</div><div class="sum__s">{sub}</div></div>'


HELP = '<div class="help"><div class="help__b"><div class="help__t">Problem with this order?</div><div class="help__s">Returns, refunds or delivery</div></div><div class="help__l">Chat with support ›</div></div>'

s1 = (hdr("FPO-2612-0418") + summary("accepted", "Order accepted", 62480, "Placed 06 Dec 2026, 10:42 AM · 2 items")
      + lbl("ITEMS") + '<div class="blk">' + item(15, 47300, 69999, "accepted", "Order accepted", True) + item(17, 15180, 0, "pending", "Order pending", False) + '</div>'
      + lbl("PAYMENT") + '<div class="blk">' + kv("Order type", "eCommerce order") + kv("Payment mode", "Online") + kv("Transaction ID", "order_PQ7x2KfA91", "mono") + kv("Total paid", inr(62480), "b") + '</div>' + HELP)

svc = (f'<div class="r"><div class="r__in it"><div class="ph">{ic("wrench", 24, INK3, 1.8)}</div><div class="it__b">'
       f'<div class="it__t">Laptop not turning on</div><div class="it__s">Repair ticket #SC-2611-0912</div>'
       f'<div class="it__row"><span class="it__p"><b>{inr(1850)}</b></span><span class="lnk">View ticket ›</span></div></div></div></div>')
amc = (f'<div class="r"><div class="r__in it"><div class="ph">{ic("shield", 24, INK3, 1.8)}</div><div class="it__b">'
       f'<div class="it__t">Gold AMC plan</div><div class="it__s">12 months · 4 free visits · 2 devices</div>'
       f'<div class="it__p"><b>{inr(4999)}</b></div></div></div></div>')
s2 = (hdr("FPO-2611-0377") + summary("completed", "Completed", 6849, "Placed 28 Nov 2026, 06:10 PM · 2 items")
      + lbl("ITEMS") + '<div class="blk">' + svc + amc + '</div>'
      + lbl("PAYMENT") + '<div class="blk">' + kv("Order type", "Service call request") + kv("Payment mode", "Cash / Cheque") + kv("Total paid", inr(6849), "b") + '</div>' + HELP)

CSS = f"""
* {{ margin:0; padding:0; box-sizing:border-box; }}
body {{ background:#E5E7EB; font-family:'Inter',sans-serif; color:{INK2}; -webkit-font-smoothing:antialiased; display:flex; justify-content:center; align-items:flex-start; gap:40px; padding:24px 0; }}
.col {{ display:flex; flex-direction:column; gap:10px; }}
.frame-title {{ font-size:13px; font-weight:700; letter-spacing:.6px; color:{INK3}; }}
.screen {{ width:390px; height:844px; background:{BG2}; display:flex; flex-direction:column; overflow:hidden; }}
.screen > div {{ flex-shrink:0; }}
.h {{ font-family:'Manrope',sans-serif; font-weight:800; color:{INK}; }}
.hdr {{ background:linear-gradient(135deg,{OR} 0%,{OR2} 100%); padding-bottom:18px; display:flex; flex-direction:column; }}
.status {{ height:44px; padding:0 24px; display:flex; align-items:center; justify-content:space-between; font-weight:600; font-size:15px; color:#FFFFFF; }}
.top {{ padding:6px 16px 0; display:flex; align-items:center; gap:12px; }}
.circ {{ width:40px; height:40px; border-radius:20px; background:#FFFFFF; display:flex; align-items:center; justify-content:center; flex-shrink:0; }}
.ttl {{ flex:1; display:flex; flex-direction:column; }}
.ttl__h {{ font-size:22px; line-height:27px; color:#FFFFFF; }}
.ttl__s {{ font-size:12.5px; color:rgba(255,255,255,.88); display:flex; align-items:center; gap:5px; }}
.sum {{ background:#FFFFFF; border-bottom:1px solid {LINE}; padding:16px; display:flex; flex-direction:column; gap:4px; }}
.sum__p {{ margin-top:4px; font-size:26px; line-height:32px; }}
.sum__s {{ font-size:12.5px; color:{MUTED}; }}
.st {{ display:flex; align-items:center; gap:6px; font-size:12.5px; font-weight:600; color:{INK2}; }}
.dot {{ width:7px; height:7px; border-radius:4px; flex-shrink:0; }}
.lb {{ padding:20px 16px 8px; font-size:11.5px; font-weight:700; letter-spacing:.6px; color:{MUTED}; }}
.blk {{ background:#FFFFFF; border-top:1px solid {LINE}; border-bottom:1px solid {LINE}; display:flex; flex-direction:column; }}
.r {{ padding-left:16px; display:flex; }}
.r__in {{ flex:1; min-width:0; padding:13px 16px 13px 0; }}
.r + .r .r__in {{ border-top:1px solid {LINE}; }}
.kv {{ display:flex; justify-content:space-between; align-items:center; font-size:13.5px; }}
.k {{ color:{INK3}; }}
.v {{ color:{INK}; font-weight:500; }}
.v.mono {{ font-family:'JetBrains Mono',monospace; font-size:12.5px; }}
.v.b {{ font-family:'Manrope',sans-serif; font-weight:800; font-size:15px; }}
.it {{ display:flex; gap:14px; align-items:flex-start; padding-top:14px; padding-bottom:14px; }}
.ph {{ width:56px; height:56px; border-radius:12px; background:{BG2}; display:flex; align-items:center; justify-content:center; flex-shrink:0; }}
.ph img {{ width:46px; height:46px; object-fit:contain; mix-blend-mode:multiply; }}
.it__b {{ flex:1; min-width:0; display:flex; flex-direction:column; gap:4px; }}
.it__t {{ font-size:14px; font-weight:600; color:{INK}; }}
.it__s {{ font-size:12px; color:{MUTED}; }}
.it__p {{ display:flex; align-items:baseline; gap:6px; font-size:12px; color:{MUTED}; }}
.it__p b {{ font-family:'Manrope',sans-serif; font-weight:800; font-size:14px; color:{INK}; }}
.it__row {{ margin-top:2px; display:flex; align-items:center; justify-content:space-between; }}
.lnk {{ font-size:12.5px; font-weight:700; color:{OR}; }}
.tls {{ margin-top:10px; display:flex; flex-direction:column; }}
.tl {{ display:flex; gap:10px; }}
.tl__rail {{ width:9px; display:flex; flex-direction:column; align-items:center; }}
.tl__dot {{ width:9px; height:9px; border-radius:5px; border:1.5px solid {LINE2}; background:#FFFFFF; margin-top:3px; }}
.tl__dot.on {{ background:{OR}; border-color:{OR}; }}
.tl__ln {{ flex:1; width:1.5px; background:{LINE}; min-height:18px; }}
.tl__ln.on {{ background:{OR}; }}
.tl__b {{ padding-bottom:10px; display:flex; flex-direction:column; }}
.tl__t {{ font-size:12.5px; font-weight:600; color:{INK}; }}
.tl__t.off {{ color:{MUTED}; font-weight:500; }}
.tl__d {{ font-size:11px; color:{MUTED}; }}
.help {{ margin-top:16px; padding:14px 16px; background:#FFFFFF; border-top:1px solid {LINE}; border-bottom:1px solid {LINE}; display:flex; align-items:center; gap:10px; }}
.help__b {{ flex:1; display:flex; flex-direction:column; }}
.help__t {{ font-size:14px; font-weight:600; color:{INK}; }}
.help__s {{ font-size:12.5px; color:{MUTED}; }}
.help__l {{ font-size:13px; font-weight:700; color:{OR}; }}
"""

page = f"""<!doctype html><html><head><meta charset="utf-8">
<meta name="viewport" content="width=390">
<title>FixPapa App — Order details</title>
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&family=Manrope:wght@600;700;800&family=JetBrains+Mono:wght@500&display=swap" rel="stylesheet">
<style>{CSS}</style></head><body>
<div class="col"><div class="frame-title">01 · PRODUCT ORDER — UPDATES OPEN</div><div class="screen">{s1}</div></div>
<div class="col"><div class="frame-title">02 · REPAIR PAYMENT + AMC PLAN</div><div class="screen">{s2}</div></div>
</body></html>"""

open(OUT, "w").write(page)
print("wrote", OUT, len(page) // 1024, "KB")
