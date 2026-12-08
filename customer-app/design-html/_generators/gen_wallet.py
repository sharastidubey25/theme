"""Generate design-html/24-wallet.html — Wallet (MINIMAL): orange header with balance + 3 plain benefit words,
TRANSACTIONS grouped by date (grey date labels, white divider rows: grey +/− circle, description, balance · time,
amount green for credit / ink for debit), sticky "Add money" button. Frames: 01 wallet · 02 Add money sheet.
SAMPLE data (needs a login). Same layout as lib/features/account/wallet_screen.dart.

Run: python3 -I gen_wallet.py <generators dir> <out>
Figma-safe: flexbox only, no pseudo elements / sticky / line-clamp.
"""
import re
import sys

SP, OUT = sys.argv[1], sys.argv[2]
APP = "/home/sharasti/theme/customer-app/"

INK, INK2, INK3, MUTED = "#0B1220", "#1E293B", "#475569", "#94A3B8"
OR, OR2, LINE, LINE2, BG2, GREEN = "#FF6A00", "#FF8A1F", "#EEF0F4", "#D5DBE5", "#F6F7F9", "#16A34A"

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


# (date label, [(description, delta, balance after, time)])
TX = [("06 DEC 2026", [("Added to wallet", 2000, 3250, "10:42 AM"), ("Paid for order #FPO-2612-0418", -1500, 1250, "09:15 AM")]),
      ("28 NOV 2026", [("Refund for order #FPO-2611-0351", 2750, 2750, "06:10 PM")]),
      ("21 NOV 2026", [("Paid for repair #SC-2611-0912", -1850, 0, "11:30 AM"), ("Added to wallet", 1850, 1850, "11:28 AM")])]


def row(d, delta, bal, t):
    up = delta > 0
    return (f'<div class="r"><div class="r__ic">{ic("plus" if up else "minus", 16, INK3, 2.2)}</div><div class="r__in"><div class="r__b">'
            f'<div class="r__t">{d}</div><div class="r__s">Balance {inr(bal)} · {t}</div></div>'
            f'<div class="r__a{" up" if up else ""}">{"+" if up else "−"}{inr(abs(delta))}</div></div></div>')


hdr = (f'<div class="hdr"><div class="status"><span>9:41</span><span style="font-size:12px">●●● ▮</span></div>'
       f'<div class="top"><div class="circ">{ic("back", 20, INK, 2)}</div><div class="h ttl">Wallet</div></div>'
       f'<div class="bal"><div class="bal__l">Available credit</div><div class="h bal__v">{inr(3250)}</div>'
       '<div class="bal__s">Instant checkout · Faster refunds · Extra benefits</div></div></div>')
txs = '<div class="lb">TRANSACTIONS</div>' + "".join(f'<div class="dl">{d}</div><div class="blk">' + "".join(row(*r) for r in rows) + "</div>" for d, rows in TX)
foot = f'<div class="foot"><div class="btn">{ic("plus", 18, "#FFFFFF", 2.4)}Add money</div></div>'
s1 = hdr + f'<div class="scroll">{txs}</div>' + foot

quick = "".join(f'<div class="q{" on" if v == 500 else ""}">{inr(v)}</div>' for v in (100, 500, 1000, 2000))
sheet = (f'<div class="dim"></div><div class="sheet"><div class="hd"></div><div class="h sh__t">Add money</div>'
         f'<div class="sh__s">Money is added instantly and can be used at checkout.</div>'
         f'<div class="amt"><span class="amt__r">₹</span><span class="h amt__v">500</span></div>'
         f'<div class="qs">{quick}</div><div class="btn">Add {inr(500)}</div></div>')
s2 = hdr + f'<div class="scroll">{txs}</div>' + sheet

CSS = f"""
* {{ margin:0; padding:0; box-sizing:border-box; }}
body {{ background:#E5E7EB; font-family:'Inter',sans-serif; color:{INK2}; -webkit-font-smoothing:antialiased; display:flex; justify-content:center; align-items:flex-start; gap:40px; padding:24px 0; }}
.col {{ display:flex; flex-direction:column; gap:10px; }}
.frame-title {{ font-size:13px; font-weight:700; letter-spacing:.6px; color:{INK3}; }}
.screen {{ width:390px; height:844px; background:{BG2}; display:flex; flex-direction:column; overflow:hidden; position:relative; }}
.h {{ font-family:'Manrope',sans-serif; font-weight:800; color:{INK}; }}
.hdr {{ flex-shrink:0; background:linear-gradient(135deg,{OR} 0%,{OR2} 100%); padding-bottom:22px; display:flex; flex-direction:column; }}
.status {{ height:44px; padding:0 24px; display:flex; align-items:center; justify-content:space-between; font-weight:600; font-size:15px; color:#FFFFFF; }}
.top {{ padding:6px 16px 0; display:flex; align-items:center; gap:12px; }}
.circ {{ width:40px; height:40px; border-radius:20px; background:#FFFFFF; display:flex; align-items:center; justify-content:center; flex-shrink:0; }}
.ttl {{ font-size:22px; line-height:27px; color:#FFFFFF; }}
.bal {{ padding:20px 16px 0; display:flex; flex-direction:column; }}
.bal__l {{ font-size:12.5px; color:rgba(255,255,255,.88); }}
.bal__v {{ margin-top:2px; font-size:34px; line-height:42px; color:#FFFFFF; }}
.bal__s {{ margin-top:4px; font-size:12px; color:rgba(255,255,255,.88); }}
.scroll {{ flex:1; overflow:hidden; }}
.lb {{ padding:20px 16px 0; font-size:11.5px; font-weight:700; letter-spacing:.6px; color:{MUTED}; }}
.dl {{ padding:14px 16px 8px; font-size:11.5px; font-weight:600; color:{INK3}; }}
.blk {{ background:#FFFFFF; border-top:1px solid {LINE}; border-bottom:1px solid {LINE}; display:flex; flex-direction:column; }}
.r {{ padding-left:16px; display:flex; align-items:center; gap:14px; }}
.r__ic {{ width:34px; height:34px; border-radius:17px; background:{BG2}; display:flex; align-items:center; justify-content:center; flex-shrink:0; }}
.r__in {{ flex:1; min-width:0; padding:13px 16px 13px 0; display:flex; align-items:center; gap:10px; }}
.r + .r .r__in {{ border-top:1px solid {LINE}; }}
.r__b {{ flex:1; min-width:0; display:flex; flex-direction:column; gap:2px; }}
.r__t {{ font-size:13.5px; font-weight:600; color:{INK}; white-space:nowrap; overflow:hidden; text-overflow:ellipsis; }}
.r__s {{ font-size:12px; color:{MUTED}; }}
.r__a {{ font-size:14px; font-weight:700; color:{INK}; }}
.r__a.up {{ color:{GREEN}; }}
.foot {{ flex-shrink:0; background:#FFFFFF; border-top:1px solid {LINE}; padding:12px 16px 28px; }}
.btn {{ height:52px; border-radius:14px; background:{OR}; color:#FFFFFF; font-size:15px; font-weight:700; display:flex; align-items:center; justify-content:center; gap:8px; }}
.dim {{ position:absolute; inset:0; background:rgba(11,18,32,.45); }}
.sheet {{ position:absolute; left:0; right:0; bottom:0; background:#FFFFFF; border-radius:26px 26px 0 0; padding:10px 20px 30px; display:flex; flex-direction:column; }}
.hd {{ width:40px; height:4px; border-radius:2px; background:{LINE2}; align-self:center; margin-bottom:16px; }}
.sh__t {{ font-size:19px; }}
.sh__s {{ margin-top:4px; font-size:13px; color:{MUTED}; }}
.amt {{ margin-top:20px; padding-bottom:10px; border-bottom:2px solid {OR}; display:flex; align-items:baseline; gap:6px; }}
.amt__r {{ font-size:22px; font-weight:600; color:{INK3}; }}
.amt__v {{ font-size:34px; line-height:42px; }}
.qs {{ margin:16px 0 20px; display:flex; gap:8px; }}
.q {{ flex:1; height:38px; border-radius:10px; border:1px solid {LINE}; display:flex; align-items:center; justify-content:center; font-size:13px; font-weight:600; color:{INK2}; }}
.q.on {{ border-color:{OR}; color:{OR}; }}
"""

page = f"""<!doctype html><html><head><meta charset="utf-8">
<meta name="viewport" content="width=390">
<title>FixPapa App — Wallet</title>
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&family=Manrope:wght@600;700;800&display=swap" rel="stylesheet">
<style>{CSS}</style></head><body>
<div class="col"><div class="frame-title">01 · WALLET</div><div class="screen">{s1}</div></div>
<div class="col"><div class="frame-title">02 · ADD MONEY</div><div class="screen">{s2}</div></div>
</body></html>"""

open(OUT, "w").write(page)
print("wrote", OUT, len(page) // 1024, "KB")
