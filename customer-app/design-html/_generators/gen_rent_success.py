"""Generate design-html/16-rent-order-success.html — after paying for a rental order: green success hero (check,
"Order placed!", amount paid), order card (order number + copy, placed at, payment, transaction id), "On rent"
compact rows /month, Deliver to card, "What happens next" (Order placed ✓ → Order accepted → Delivered & set up),
View order + Back to home, help line. Frame 2 = payment pending. Same layout as
lib/features/checkout/payment_status_screen.dart.

Run: python3 -I gen_rent_success.py <generators dir> <out>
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
OR, OR_SOFT, LINE, BG2 = "#FF6A00", "#FFF4EC", "#EEF0F4", "#F6F7F9"
GREEN, GREEN_SOFT, AMBER, AMBER_SOFT = "#16A34A", "#E8F7EE", "#D97706", "#FEF3C7"

P = dict(re.findall(r"^  '(\w+)': '(.*)',$", open(APP + "lib/shared/widgets/app_icons_data.dart").read(), re.M))


def ic(name, size=20, color=INK2, sw=1.8):
    return (f'<svg width="{size}" height="{size}" viewBox="0 0 24 24" fill="none" stroke="{color}" '
            f'stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round">{P[name]}</svg>')


def inr(v):
    whole, frac = f"{v:.2f}".split(".")
    s = whole
    if len(s) > 3:
        head, tail, parts = s[:-3], s[-3:], []
        while len(head) > 2:
            parts.insert(0, head[-2:])
            head = head[:-2]
        if head:
            parts.insert(0, head)
        s = ",".join(parts) + "," + tail
    return "₹" + s + ("" if frac == "00" else "." + frac)


def pimg(p):
    g = [x for x in p.get("product_gallery") or [] if not x.lower().endswith(".avif")]
    return img(CDN + "product_gallery/" + quote(g[0] if g else "default_image.png"), 140)


desk = json.load(open(f"{SP}/rent_desktop.json"))["data"]["items"][0]
prn = json.load(open(f"{SP}/rent_printer.json"))["data"]["items"][0]
CART = [(desk, "Intel i7 10th Generation", "Lenovo · Desktop", 1), (prn, "Epson EcoTank L14150", "Epson · Printer", 2)]  # same mock as 15
total = sum(p["selling_price"] * q for p, _, _, q in CART)
ORDER_NO, TXN, AT = "ORD240512", "order_Pq8Xk2LmN0aB7c", "07 Dec 2026, 11:42 AM"  # mock

rows = "".join(
    f'<div class="sr"><div class="sr__ph"><img src="{pimg(p)}" alt=""></div><div class="sr__b"><div class="sr__t">{e(t)}</div>'
    f'<div class="sr__s">{e(s)} · {q} unit{"s" if q > 1 else ""}</div></div>'
    f'<div class="sr__p"><div class="h sr__v">{inr(p["selling_price"] * q)}</div><div class="sr__m">/month</div></div></div>'
    for p, t, s, q in CART)


def kv(k, v, extra=""):
    return f'<div class="kv"><span>{k}</span><b>{v}{extra}</b></div>'


def steps(done):
    out = []
    for i, (t, s) in enumerate([("Order placed", "Today, 11:42 AM"), ("Order accepted", "We confirm stock & your address"), ("Delivered & set up", "At your delivery address")]):
        d = i < done
        dot = f'<div class="st__d{" on" if d else ""}">{ic("check", 12, "#FFFFFF", 3) if d else ""}</div>'
        ln = f'<div class="st__ln{" on" if i + 1 < done else ""}"></div>' if i < 2 else ""
        out.append(f'<div class="st"><div class="st__rail">{dot}{ln}</div><div class="st__b"><div class="st__t{" on" if d else ""}">{t}</div><div class="st__s">{s}</div></div></div>')
    return "".join(out)


CSS = f"""
* {{ margin:0; padding:0; box-sizing:border-box; }}
body {{ background:#E5E7EB; font-family:'Inter',sans-serif; color:{INK2}; -webkit-font-smoothing:antialiased; display:flex; justify-content:center; align-items:flex-start; gap:40px; padding:24px 0; }}
.screen {{ width:390px; background:#FFFFFF; display:flex; flex-direction:column; overflow:hidden; }}
.h {{ font-family:'Manrope',sans-serif; font-weight:800; color:{INK}; }}
.hero {{ padding-bottom:26px; display:flex; flex-direction:column; align-items:center; text-align:center; }}
.hero--ok {{ background:linear-gradient(180deg,{GREEN_SOFT} 0%,#FFFFFF 100%); }}
.hero--wait {{ background:linear-gradient(180deg,{AMBER_SOFT} 0%,#FFFFFF 100%); }}
.status {{ width:100%; height:44px; padding:0 24px; display:flex; align-items:center; justify-content:space-between; font-weight:600; font-size:15px; color:{INK}; }}
.ring {{ margin-top:18px; width:112px; height:112px; border-radius:56px; display:flex; align-items:center; justify-content:center; }}
.ring__in {{ width:72px; height:72px; border-radius:36px; display:flex; align-items:center; justify-content:center; }}
.hero__t {{ margin-top:16px; font-size:24px; line-height:30px; }}
.hero__s {{ margin-top:6px; padding:0 34px; font-size:13.5px; line-height:19px; color:{INK3}; }}
.paid {{ margin-top:14px; padding:6px 14px; border-radius:20px; background:#FFFFFF; border:1px solid {LINE}; display:flex; align-items:center; gap:6px; font-size:13px; color:{INK3}; }}
.paid b {{ font-family:'Manrope',sans-serif; font-weight:800; font-size:15px; color:{INK}; }}
.card {{ margin:0 16px; padding:6px 14px; border-radius:16px; border:1px solid {LINE}; display:flex; flex-direction:column; }}
.kv {{ padding:9px 0; display:flex; justify-content:space-between; align-items:center; gap:10px; font-size:13px; color:{INK3}; }}
.kv + .kv {{ border-top:1px solid {LINE}; }}
.kv b {{ display:flex; align-items:center; gap:6px; color:{INK}; font-weight:600; text-align:right; }}
.copy {{ width:24px; height:24px; border-radius:7px; background:{OR_SOFT}; display:flex; align-items:center; justify-content:center; }}
.sec {{ margin:22px 16px 10px; display:flex; align-items:center; gap:8px; }}
.sec__t {{ flex:1; font-size:16px; }}
.sec__n {{ font-size:12px; color:{INK3}; }}
.sum {{ margin:0 16px; border:1px solid {LINE}; border-radius:16px; display:flex; flex-direction:column; }}
.sr {{ padding:10px 12px; display:flex; align-items:center; gap:10px; }}
.sr + .sr {{ border-top:1px solid {LINE}; }}
.sr__ph {{ width:52px; height:52px; border-radius:12px; background:{BG2}; display:flex; align-items:center; justify-content:center; flex-shrink:0; }}
.sr__ph img {{ width:42px; height:42px; object-fit:contain; mix-blend-mode:multiply; }}
.sr__b {{ flex:1; min-width:0; display:flex; flex-direction:column; gap:2px; }}
.sr__t {{ font-size:13px; font-weight:700; color:{INK}; white-space:nowrap; overflow:hidden; text-overflow:ellipsis; }}
.sr__s {{ font-size:11.5px; color:{INK3}; }}
.sr__p {{ display:flex; flex-direction:column; align-items:flex-end; }}
.sr__v {{ font-size:14px; }}
.sr__m {{ font-size:10.5px; color:{INK3}; }}
.ad {{ margin:12px 16px 0; padding:12px; border-radius:16px; background:{BG2}; display:flex; gap:10px; }}
.ad__ic {{ width:34px; height:34px; border-radius:17px; background:#FFFFFF; display:flex; align-items:center; justify-content:center; flex-shrink:0; }}
.ad__k {{ font-size:11px; font-weight:600; color:{MUTED}; }}
.ad__n {{ margin-top:1px; font-size:13.5px; font-weight:700; color:{INK}; }}
.ad__l {{ font-size:12.5px; line-height:17px; color:{INK2}; }}
.steps {{ margin:0 16px; padding:14px; border-radius:16px; border:1px solid {LINE}; display:flex; flex-direction:column; }}
.st {{ display:flex; gap:12px; }}
.st__rail {{ width:22px; display:flex; flex-direction:column; align-items:center; }}
.st__d {{ width:22px; height:22px; border-radius:11px; border:2px solid {LINE}; background:#FFFFFF; display:flex; align-items:center; justify-content:center; flex-shrink:0; }}
.st__d.on {{ background:{GREEN}; border-color:{GREEN}; }}
.st__ln {{ width:2px; flex:1; min-height:22px; background:{LINE}; }}
.st__ln.on {{ background:{GREEN}; }}
.st__b {{ padding-bottom:14px; display:flex; flex-direction:column; gap:2px; }}
.st:last-child .st__b {{ padding-bottom:0; }}
.st__t {{ font-size:13.5px; font-weight:600; color:{INK3}; }}
.st__t.on {{ font-weight:700; color:{INK}; }}
.st__s {{ font-size:12px; color:{MUTED}; }}
.btns {{ margin:22px 16px 0; display:flex; flex-direction:column; gap:10px; }}
.btn {{ height:50px; border-radius:16px; display:flex; align-items:center; justify-content:center; gap:8px; font-size:15px; font-weight:700; }}
.btn--p {{ background:{OR}; color:#FFFFFF; }}
.btn--g {{ color:{INK2}; background:{BG2}; }}
.help {{ margin:16px 16px 30px; display:flex; align-items:center; justify-content:center; gap:6px; font-size:12.5px; color:{INK3}; }}
.help b {{ color:{OR}; }}
.note {{ margin:16px 16px 0; padding:12px 14px; border-radius:14px; background:{AMBER_SOFT}; display:flex; gap:10px; font-size:12.5px; line-height:18px; color:{INK2}; }}
"""

ok_screen = f"""<div class="screen">
  <div class="hero hero--ok">
    <div class="status"><span>9:41</span><span style="font-size:12px">●●● ▮</span></div>
    <div class="ring" style="background:{GREEN_SOFT};border:8px solid #FFFFFF"><div class="ring__in" style="background:{GREEN}">{ic("check", 36, "#FFFFFF", 3)}</div></div>
    <div class="h hero__t">Order placed!</div>
    <div class="hero__s">Your rental order is confirmed. Track it any time from My orders.</div>
    <div class="paid">{ic("lock", 14, GREEN, 2)}Paid <b>{inr(total)}</b></div>
  </div>
  <div class="card">
    {kv("Order number", ORDER_NO, f'<span class="copy">{ic("doc", 13, OR, 2)}</span>')}
    {kv("Placed at", AT)}
    {kv("Payment", '<span style="color:' + GREEN + '">Payment completed</span>')}
    {kv("Transaction ID", TXN)}
  </div>
  <div class="sec"><div class="h sec__t">On rent</div><div class="sec__n">Rental period 1 month</div></div>
  <div class="sum">{rows}</div>
  <div class="ad"><div class="ad__ic">{ic("pin", 18, OR, 2)}</div><div><div class="ad__k">DELIVER TO</div><div class="ad__n">Rahul Sharma</div><div class="ad__l">17B, Kumawat Colony, Jaipur, Rajasthan 302012</div></div></div>
  <div class="sec"><div class="h sec__t">What happens next</div></div>
  <div class="steps">{steps(1)}</div>
  <div class="btns"><div class="btn btn--p">View order {ic("arrow", 18, "#FFFFFF", 2.2)}</div><div class="btn btn--g">Back to home</div></div>
  <div class="help">{ic("headset", 15, INK3, 2)}Questions about your rental? <b>Get help</b></div>
</div>"""

wait_screen = f"""<div class="screen">
  <div class="hero hero--wait">
    <div class="status"><span>9:41</span><span style="font-size:12px">●●● ▮</span></div>
    <div class="ring" style="background:{AMBER_SOFT};border:8px solid #FFFFFF"><div class="ring__in" style="background:{AMBER}">{ic("clock", 36, "#FFFFFF", 3)}</div></div>
    <div class="h hero__t">Payment pending</div>
    <div class="hero__s">We haven't received the payment yet. Your order is saved — check its status in My orders.</div>
  </div>
  <div class="card">
    {kv("Order number", ORDER_NO, f'<span class="copy">{ic("doc", 13, OR, 2)}</span>')}
    {kv("Placed at", AT)}
    {kv("Amount", inr(total))}
    {kv("Payment", '<span style="color:' + AMBER + '">Payment pending</span>')}
  </div>
  <div class="note">{ic("info", 18, AMBER, 2)}<div>If money was deducted from your account, it will show up on the order once the bank confirms it.</div></div>
  <div class="btns"><div class="btn btn--p">View order {ic("arrow", 18, "#FFFFFF", 2.2)}</div><div class="btn btn--g">Back to home</div></div>
  <div class="help">{ic("headset", 15, INK3, 2)}Need help with a payment? <b>Get help</b></div>
</div>"""

page = f"""<!doctype html><html><head><meta charset="utf-8">
<meta name="viewport" content="width=390">
<title>FixPapa App — Rent order placed</title>
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&family=Manrope:wght@600;700;800&display=swap" rel="stylesheet">
<style>{CSS}</style></head><body>
{ok_screen}
{wait_screen}
</body></html>"""
open(OUT, "w").write(page)
print("wrote", OUT, len(page) // 1024, "KB")
