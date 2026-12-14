"""Generate design-html/35-legal-page.html — Terms & conditions / Privacy policy (2026-12-10): orange header + the policy
text on white in the app's type. Text = live fixpapa.com pages, saved as legal_terms.html / legal_privacy.html (first
part only is visible in the frame). In the app the live page is loaded and reduced to this look by _css / _clean in
lib/features/account/web_page_screen.dart — keep the two in sync.

Run: python3 -I gen_legal_page.py <generators dir> <out>
"""
import re
import sys

SP, OUT = sys.argv[1], sys.argv[2]
APP = "/home/sharasti/theme/customer-app/"
INK, INK2, INK3, MUTED = "#0B1220", "#1E293B", "#475569", "#94A3B8"
OR, OR2, LINE, LINE2, BG2, RED = "#FF6A00", "#FF8A1F", "#EEF0F4", "#D5DBE5", "#F6F7F9", "#DC2626"
P = dict(re.findall(r"^  '(\w+)': '(.*)',$", open(APP + "lib/shared/widgets/app_icons_data.dart").read(), re.M))


def ic(name, size=20, color=INK2, sw=1.8):
    return (f'<svg width="{size}" height="{size}" viewBox="0 0 24 24" fill="none" stroke="{color}" '
            f'stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round">{P[name]}</svg>')


STATUS = '<div class="status"><span>9:41</span><span style="font-size:12px">●●● ▮</span></div>'


def doc(name):
    t = open(f"{SP}/{name}").read()
    # bold-only paragraphs are headings on the old pages (same rule as _clean in the Dart screen)
    return re.sub(r"<p><strong>([^<]{1,90})</strong></p>", r'<p class="hd">\1</p>', t)


def screen(title, name):
    return (f'<div class="hdr">{STATUS}<div class="top"><div class="circ">{ic("back", 20, INK, 2)}</div>'
            f'<div class="h ttl">{title}</div></div></div><div class="doc">{doc(name)}</div>')


CSS = f"""
* {{ margin:0; padding:0; box-sizing:border-box; }}
body {{ background:#E5E7EB; font-family:'Inter',sans-serif; color:{INK2}; -webkit-font-smoothing:antialiased; display:flex; justify-content:center; align-items:flex-start; gap:40px; padding:24px 0; }}
.col {{ display:flex; flex-direction:column; gap:10px; }}
.frame-title {{ font-size:13px; font-weight:700; letter-spacing:.6px; color:{INK3}; }}
.h {{ font-family:'Manrope',sans-serif; font-weight:800; color:{INK}; }}
.hdr {{ flex-shrink:0; background:linear-gradient(135deg,{OR} 0%,{OR2} 100%); padding-bottom:18px; display:flex; flex-direction:column; }}
.status {{ height:44px; padding:0 24px; display:flex; align-items:center; justify-content:space-between; font-weight:600; font-size:15px; color:#FFFFFF; }}
.top {{ padding:6px 16px 0; display:flex; align-items:center; gap:12px; }}
.circ {{ width:40px; height:40px; border-radius:20px; background:#FFFFFF; display:flex; align-items:center; justify-content:center; flex-shrink:0; }}
.ttl {{ font-size:22px; line-height:27px; color:#FFFFFF; }}
.screen {{ width:390px; height:844px; background:#FFFFFF; display:flex; flex-direction:column; overflow:hidden; }}
.doc {{ flex:1; overflow:hidden; padding:20px 16px 0; font-size:14px; line-height:22px; color:{INK3}; overflow-wrap:anywhere; }}
.doc p {{ margin-bottom:12px; }}
.doc h3, .doc p.hd {{ font-family:'Manrope',sans-serif; font-size:16px; line-height:22px; font-weight:800; color:{INK}; margin:24px 0 8px; }}
.doc h4 {{ font-size:14px; line-height:20px; font-weight:600; color:{INK}; margin:16px 0 6px; }}
.doc ul {{ padding-left:20px; margin-bottom:12px; }}
.doc li {{ margin-bottom:6px; }}
"""

page = f"""<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=390">
<title>FixPapa App — Terms &amp; Privacy</title>
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&family=Manrope:wght@600;700;800&display=swap" rel="stylesheet">
<style>{CSS}</style></head><body>
<div class="col"><div class="frame-title">01 · TERMS &amp; CONDITIONS</div><div class="screen">{screen("Terms &amp; conditions", "legal_terms.html")}</div></div>
<div class="col"><div class="frame-title">02 · PRIVACY POLICY</div><div class="screen">{screen("Privacy policy", "legal_privacy.html")}</div></div>
</body></html>"""
open(OUT, "w").write(page)
print("wrote", OUT, len(page) // 1024, "KB")
