"""Generate design-html/23-wishlist.html — Wishlist, MYNTRA-STYLE (4th version; grid, soft cards and cart-style were rejected):
orange header (back, "Wishlist" / "N items", cart with badge), 2-col cards: tall photo with ✕ (remove) and rating
badge, brand bold, 1-line name, price / MRP / orange "(N% OFF)", full-width "MOVE TO CART" strip (or grey "IN CART").
Frames: 01 list · 02 empty. SAMPLE (needs a login); products from refurb_list.json.
Same layout as lib/features/account/wishlist_screen.dart.

Run: python3 -I gen_wishlist.py <generators dir> <out>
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
OR_SOFT = "#FFF4EC"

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




def card(i, in_cart):  # same as _WishCard in wishlist_screen.dart
    p = items[i]
    sp, mrp = p["selling_price"], p["cost_price"]
    off = round((1 - sp / mrp) * 100) if mrp and mrp > sp else 0
    rating = float(p.get("average_rating") or 0)
    name = re.sub(r"\(\s*Refurbished\s*\)", "", p["product_name"], flags=re.I).strip().strip('"')
    act = ('<div class="mv mv--in">IN CART</div>' if in_cart else '<div class="mv">MOVE TO CART</div>')
    return (f'<div class="pc"><div class="pc__ph"><img src="{photo(i)}" alt="">'
            f'<div class="pc__x">{ic("x", 13, INK3, 2.4)}</div>'
            + (f'<div class="pc__rt">{rating:.1f} {ic("star", 10, GREEN, 0, GREEN)}</div>' if rating else "") + '</div>'
            f'<div class="pc__b"><div class="pc__br">{e(p.get("brand_name") or "")}</div><div class="pc__n">{e(name)}</div>'
            f'<div class="pc__p"><span class="pc__sp">{inr(sp)}</span>' + (f'<span class="pc__mrp">{inr(mrp)}</span><span class="pc__off">({off}% OFF)</span>' if off else "") + '</div></div>'
            f'{act}</div>')


def hdr(n):
    return (f'<div class="hdr"><div class="status"><span>9:41</span><span style="font-size:12px">●●● ▮</span></div>'
            f'<div class="top"><div class="circ">{ic("back", 20, INK, 2)}</div><div class="ttl"><div class="h ttl__h">Wishlist</div>'
            f'<div class="ttl__s">{f"{n} items" if n else "Nothing saved yet"}</div></div>'
            f'<div class="circ">{ic("cart", 20, INK, 1.9)}<div class="circ__n">2</div></div></div></div>')


SHOW = (15, 16, 17, 4)
full = hdr(4) + '<div class="grid">' + "".join(card(i, i == 16) for i in SHOW) + '</div>'
empty = (hdr(0) + f'<div class="empty"><div class="empty__ic">{ic("heart", 32, OR, 1.7)}</div>'
         '<div class="h empty__t">Your wishlist is empty</div><div class="empty__s">Tap the heart on any product to save it here for later.</div>'
         '<div class="empty__b">Explore products</div></div>')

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
.circ {{ width:40px; height:40px; border-radius:20px; background:#FFFFFF; display:flex; align-items:center; justify-content:center; flex-shrink:0; position:relative; }}
.circ__n {{ position:absolute; right:-2px; top:-2px; min-width:18px; height:18px; padding:0 4px; border-radius:9px; background:{INK}; border:1.5px solid #FFFFFF; color:#FFFFFF; font-size:10px; font-weight:700; display:flex; align-items:center; justify-content:center; }}
.ttl {{ flex:1; display:flex; flex-direction:column; }}
.ttl__h {{ font-size:22px; line-height:27px; color:#FFFFFF; }}
.ttl__s {{ font-size:12.5px; color:rgba(255,255,255,.88); }}
.grid {{ padding:12px 12px 24px; display:flex; flex-wrap:wrap; gap:10px; }}
.pc {{ width:178px; border-radius:12px; background:#FFFFFF; border:1px solid {LINE}; overflow:hidden; display:flex; flex-direction:column; }}
.pc__ph {{ height:190px; background:{BG2}; position:relative; display:flex; align-items:center; justify-content:center; }}
.pc__ph img {{ width:140px; height:140px; object-fit:contain; mix-blend-mode:multiply; }}
.pc__x {{ position:absolute; right:8px; top:8px; width:26px; height:26px; border-radius:13px; background:rgba(255,255,255,.92); display:flex; align-items:center; justify-content:center; }}
.pc__rt {{ position:absolute; left:8px; bottom:8px; height:20px; padding:0 6px; border-radius:4px; background:rgba(255,255,255,.92); font-size:11px; font-weight:700; color:{INK}; display:flex; align-items:center; gap:3px; }}
.pc__b {{ padding:10px 10px 12px; display:flex; flex-direction:column; gap:2px; }}
.pc__br {{ font-size:13.5px; font-weight:700; color:{INK}; }}
.pc__n {{ font-size:12.5px; color:{INK3}; white-space:nowrap; overflow:hidden; text-overflow:ellipsis; }}
.pc__p {{ margin-top:5px; display:flex; align-items:baseline; gap:5px; flex-wrap:wrap; }}
.pc__sp {{ font-size:14px; font-weight:700; color:{INK}; }}
.pc__mrp {{ font-size:11.5px; color:{MUTED}; text-decoration:line-through; }}
.pc__off {{ font-size:11.5px; font-weight:700; color:{OR}; }}
.mv {{ height:42px; border-top:1px solid {LINE}; display:flex; align-items:center; justify-content:center; font-size:12.5px; font-weight:800; letter-spacing:.6px; color:{OR}; }}
.mv--in {{ color:{MUTED}; }}
.empty {{ flex:1; padding:130px 40px 0; display:flex; flex-direction:column; align-items:center; text-align:center; }}
.empty__ic {{ width:80px; height:80px; border-radius:40px; background:{OR_SOFT}; display:flex; align-items:center; justify-content:center; }}
.empty__t {{ margin-top:18px; font-size:18px; }}
.empty__s {{ margin-top:6px; font-size:13px; line-height:19px; color:{MUTED}; }}
.empty__b {{ margin-top:18px; height:44px; padding:0 22px; border-radius:12px; background:{OR}; color:#FFFFFF; font-size:14px; font-weight:700; display:flex; align-items:center; }}
"""

page = f"""<!doctype html><html><head><meta charset="utf-8">
<meta name="viewport" content="width=390">
<title>FixPapa App — Wishlist</title>
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&family=Manrope:wght@600;700;800&display=swap" rel="stylesheet">
<style>{CSS}</style></head><body>
<div class="col"><div class="frame-title">01 · WISHLIST</div><div class="screen">{full}</div></div>
<div class="col"><div class="frame-title">02 · EMPTY</div><div class="screen">{empty}</div></div>
</body></html>"""

open(OUT, "w").write(page)
print("wrote", OUT, len(page) // 1024, "KB")
