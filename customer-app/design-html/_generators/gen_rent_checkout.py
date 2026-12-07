"""Generate design-html/15-rent-checkout.html — checkout for a cart with rentals: orange header with steps
(Cart ✓ · Checkout · Payment), 1 Deliver to (address radio cards: name, Default, address, city / pin, phone;
add new), billing same-as checkbox, 2 Rental summary (compact rows + rental period 1 month), bill, Razorpay note,
sticky To pay + Pay securely. Same layout as lib/features/checkout/checkout_screen.dart.

Run: python3 -I gen_rent_checkout.py <generators dir> <out>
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
GREEN = "#16A34A"

P = dict(re.findall(r"^  '(\w+)': '(.*)',$", open(APP + "lib/shared/widgets/app_icons_data.dart").read(), re.M))


def ic(name, size=20, color=INK2, sw=1.8, fill="none"):
    return (f'<svg width="{size}" height="{size}" viewBox="0 0 24 24" fill="{fill}" stroke="{color}" '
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
CART = [(desk, "Intel i7 10th Generation", "Lenovo · Desktop", 1), (prn, "Epson EcoTank L14150", "Epson · Printer", 2)]  # same mock as 14-rent-cart
units = sum(q for *_, q in CART)
total = sum(p["selling_price"] * q for p, _, _, q in CART)

# mock saved addresses (fields of customer/address: full_name, mobile, address, city_name, state_name, pincode, is_default)
ADDR = [("Home", "Rahul Sharma", "17B, Kumawat Colony", "Jaipur, Rajasthan 302012", "98290 00000", True, True),
        ("Office", "Rahul Sharma", "Plot 12, Malviya Nagar", "Jaipur, Rajasthan 302017", "98290 00000", False, False)]


def addr(tag, name, line, city, phone, default, on):
    d = '<div class="ad__def">Default</div>' if default else ""
    dot = f'<div class="rd{" on" if on else ""}">{"<i></i>" if on else ""}</div>'
    return (f'<div class="ad{" on" if on else ""}"><div class="ad__ic">{ic("pin", 18, OR if on else INK3, 2)}</div>'
            f'<div class="ad__b"><div class="ad__n">{e(name)}{d}</div><div class="ad__l">{e(line)}</div><div class="ad__l">{e(city)}</div>'
            f'<div class="ad__p">{ic("phone", 12, MUTED, 2)}{e(phone)}</div></div>{dot}</div>')


addrs = "".join(addr(*a) for a in ADDR)
rows = "".join(
    f'<div class="sr"><div class="sr__ph"><img src="{pimg(p)}" alt=""></div><div class="sr__b"><div class="sr__t">{e(t)}</div>'
    f'<div class="sr__s">{e(s)} · {q} unit{"s" if q > 1 else ""}</div></div>'
    f'<div class="sr__p"><div class="h sr__v">{inr(p["selling_price"] * q)}</div><div class="sr__m">/month</div></div></div>'
    for p, t, s, q in CART)
steps = "".join(
    f'<div class="stp{" done" if i == 0 else (" on" if i == 1 else "")}"><div class="stp__d">{ic("check", 11, OR, 3) if i == 0 else i + 1}</div>{t}</div>'
    + ('<div class="stp__ln"></div>' if i < 2 else "") for i, t in enumerate(("Cart", "Checkout", "Payment")))

page = f"""<!doctype html><html><head><meta charset="utf-8">
<meta name="viewport" content="width=390">
<title>FixPapa App — Checkout (rent)</title>
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&family=Manrope:wght@600;700;800&display=swap" rel="stylesheet">
<style>
* {{ margin:0; padding:0; box-sizing:border-box; }}
body {{ background:#E5E7EB; font-family:'Inter',sans-serif; color:{INK2}; -webkit-font-smoothing:antialiased; display:flex; justify-content:center; padding:24px 0; }}
.screen {{ width:390px; background:#FFFFFF; display:flex; flex-direction:column; overflow:hidden; position:relative; }}
.h {{ font-family:'Manrope',sans-serif; font-weight:800; color:{INK}; }}
.hdr {{ background:linear-gradient(135deg,{OR} 0%,#FF8A1F 100%); display:flex; flex-direction:column; padding-bottom:16px; }}
.status {{ height:44px; padding:0 24px; display:flex; align-items:center; justify-content:space-between; font-weight:600; font-size:15px; color:#FFFFFF; }}
.top {{ padding:6px 16px 0; display:flex; align-items:center; gap:12px; }}
.circ {{ width:40px; height:40px; border-radius:20px; background:#FFFFFF; display:flex; align-items:center; justify-content:center; box-shadow:0 3px 10px rgba(122,46,0,.12); flex-shrink:0; }}
.ttl {{ flex:1; display:flex; flex-direction:column; }}
.ttl__h {{ font-size:22px; line-height:27px; color:#FFFFFF; }}
.ttl__s {{ font-size:12.5px; font-weight:500; color:rgba(255,255,255,.88); }}
.stps {{ margin:16px 16px 0; padding:10px 12px; border-radius:14px; background:rgba(255,255,255,.18); border:1px solid rgba(255,255,255,.35); display:flex; align-items:center; }}
.stp {{ display:flex; align-items:center; gap:6px; font-size:12px; font-weight:600; color:rgba(255,255,255,.8); white-space:nowrap; }}
.stp__d {{ width:20px; height:20px; border-radius:10px; border:1.5px solid rgba(255,255,255,.7); display:flex; align-items:center; justify-content:center; font-size:10.5px; font-weight:800; color:#FFFFFF; }}
.stp.done .stp__d {{ background:#FFFFFF; border-color:#FFFFFF; }}
.stp.on {{ color:#FFFFFF; font-weight:700; }}
.stp.on .stp__d {{ background:#FFFFFF; border-color:#FFFFFF; color:{OR}; }}
.stp__ln {{ flex:1; height:1.5px; margin:0 8px; background:rgba(255,255,255,.5); }}

.sec {{ margin:20px 16px 10px; display:flex; align-items:center; gap:8px; }}
.sec__n {{ width:24px; height:24px; border-radius:12px; background:{INK}; color:#FFFFFF; font-size:12px; font-weight:800; display:flex; align-items:center; justify-content:center; }}
.sec__t {{ flex:1; font-size:16px; }}
.sec__a {{ font-size:12.5px; font-weight:700; color:{OR}; }}
.ads {{ padding:0 16px; display:flex; flex-direction:column; gap:10px; }}
.ad {{ padding:12px; border-radius:16px; border:1.5px solid {LINE}; background:#FFFFFF; display:flex; gap:10px; align-items:flex-start; }}
.ad.on {{ border-color:{OR}; background:{OR_SOFT}; }}
.ad__ic {{ width:34px; height:34px; border-radius:17px; background:#FFFFFF; border:1px solid {LINE}; display:flex; align-items:center; justify-content:center; flex-shrink:0; }}
.ad.on .ad__ic {{ border-color:#FCD9BD; }}
.ad__b {{ flex:1; min-width:0; display:flex; flex-direction:column; gap:1px; }}
.ad__n {{ display:flex; align-items:center; gap:6px; font-size:13.5px; font-weight:700; color:{INK}; }}
.ad__def {{ padding:1px 6px; border-radius:5px; background:{INK}; color:#FFFFFF; font-size:9.5px; font-weight:700; }}
.ad__l {{ font-size:12.5px; line-height:17px; color:{INK2}; }}
.ad__p {{ margin-top:3px; display:flex; align-items:center; gap:4px; font-size:11.5px; color:{INK3}; }}
.rd {{ width:20px; height:20px; border-radius:10px; border:2px solid {LINE}; display:flex; align-items:center; justify-content:center; flex-shrink:0; margin-top:6px; }}
.rd.on {{ border-color:{OR}; }}
.rd i {{ width:10px; height:10px; border-radius:5px; background:{OR}; }}
.add {{ height:42px; border-radius:14px; border:1px dashed #FCD9BD; display:flex; align-items:center; justify-content:center; gap:6px; font-size:13px; font-weight:700; color:{OR}; }}
.chk {{ margin:12px 16px 0; display:flex; align-items:center; gap:10px; font-size:13px; font-weight:500; color:{INK2}; }}
.chk__b {{ width:20px; height:20px; border-radius:6px; background:{OR}; display:flex; align-items:center; justify-content:center; }}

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
.per {{ padding:10px 12px; border-top:1px solid {LINE}; background:{OR_SOFT}; border-radius:0 0 15px 15px; display:flex; align-items:center; gap:8px; font-size:12.5px; color:{INK2}; }}
.per b {{ color:{INK}; }}

.bill {{ margin:14px 16px 0; padding:14px; border-radius:18px; background:{BG2}; display:flex; flex-direction:column; gap:9px; }}
.kv {{ display:flex; justify-content:space-between; font-size:13px; color:{INK3}; }}
.kv b {{ color:{INK}; font-weight:600; }}
.kv--g b {{ color:{GREEN}; }}
.hr {{ height:1px; background:{LINE}; margin:2px 0; }}
.kv--t {{ font-family:'Manrope',sans-serif; font-weight:800; font-size:16px; color:{INK}; }}
.kv--t b {{ font-weight:800; }}
.sec2 {{ margin:12px 16px 0; display:flex; align-items:center; gap:6px; font-size:12px; color:{INK3}; }}
.spacer {{ height:116px; }}
.foot {{ position:absolute; left:0; right:0; bottom:0; padding:12px 16px 26px; background:#FFFFFF; border-top:1px solid {LINE}; display:flex; align-items:center; gap:14px; box-shadow:0 -6px 18px rgba(11,18,32,.06); }}
.foot__p {{ display:flex; flex-direction:column; }}
.foot__l {{ font-size:11.5px; color:{INK3}; }}
.foot__v {{ font-size:19px; line-height:24px; }}
.foot__btn {{ flex:1; height:50px; border-radius:16px; background:{OR}; color:#FFFFFF; font-size:15px; font-weight:700; display:flex; align-items:center; justify-content:center; gap:8px; }}
</style></head><body>
<div class="screen">
  <div class="hdr">
    <div class="status"><span>9:41</span><span style="font-size:12px">●●● ▮</span></div>
    <div class="top"><div class="circ">{ic("back", 20, INK, 2)}</div>
      <div class="ttl"><div class="h ttl__h">Checkout</div><div class="ttl__s">{len(CART)} items · {units} units</div></div></div>
    <div class="stps">{steps}</div>
  </div>

  <div class="sec"><div class="sec__n">1</div><div class="h sec__t">Deliver to</div></div>
  <div class="ads">{addrs}<div class="add">{ic("plus", 16, OR, 2.4)}Add new address</div></div>
  <div class="chk"><div class="chk__b">{ic("check", 13, "#FFFFFF", 3)}</div>Billing address same as delivery</div>

  <div class="sec"><div class="sec__n">2</div><div class="h sec__t">Rental summary</div><div class="sec__a">Edit</div></div>
  <div class="sum">{rows}<div class="per">{ic("calendar", 16, OR, 2)}Rental period <b>1 month</b> per unit</div></div>

  <div class="bill">
    <div class="kv"><span>Rent for 1 month ({units} units)</span><b>{inr(total)}</b></div>
    <div class="kv kv--g"><span>Discount</span><b>- ₹0</b></div>
    <div class="hr"></div>
    <div class="kv kv--t"><span>To pay</span><b>{inr(total)}</b></div>
  </div>
  <div class="sec2">{ic("lock", 14, GREEN, 2)}Secure payment by Razorpay</div>
  <div class="spacer"></div>
  <div class="foot">
    <div class="foot__p"><div class="foot__l">To pay</div><div class="h foot__v">{inr(total)}</div></div>
    <div class="foot__btn">{ic("lock", 17, "#FFFFFF", 2.2)}Pay securely</div>
  </div>
</div>
</body></html>"""

open(OUT, "w").write(page)
print("wrote", OUT, len(page) // 1024, "KB")
