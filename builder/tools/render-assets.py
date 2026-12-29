#!/usr/bin/env python3
"""Genera le immagini PNG di ForkOS durante la build (servono rsvg-convert e python3).

Uso:  python3 render-assets.py <repo> <radice del chroot>

Produce:
  - schermata di avvio Plymouth: logo con scritta + barra di caricamento continua
  - schermate di spegnimento e riavvio: stessa barra, con la scritta al posto del logo
  - sfondo sfocato del caricamento dopo la password (primo accesso)
  - immagini dell'installer Calamares (logo, icona, immagine di benvenuto)
  - sfondi "Biforcazione" 3840x2160 chiaro e scuro (pacchetto sfondi di Plasma)
Tutte le grafiche sono originali di ForkOS (vedi TRADEMARKS.md).
"""
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

REPO = Path(sys.argv[1])
ROOT = Path(sys.argv[2])
LOGOS = REPO / "branding" / "logos"
TMP = Path(tempfile.mkdtemp(prefix="forkos-assets-"))


def render(svg_text, out, width=None, height=None):
    out.parent.mkdir(parents=True, exist_ok=True)
    src = TMP / (out.stem + ".svg")
    src.write_text(svg_text, encoding="utf-8")
    cmd = ["rsvg-convert", "-o", str(out)]
    if width:
        cmd += ["-w", str(width)]
    if height:
        cmd += ["-h", str(height)]
    subprocess.run(cmd + [str(src)], check=True)


def render_file(svg_path, out, width):
    out.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(["rsvg-convert", "-w", str(width), "-o", str(out), str(svg_path)], check=True)


# ------------------------------------------------------------ Plymouth (avvio)
PLY = ROOT / "usr/share/plymouth/themes/forkos"
render_file(LOGOS / "forkos-logo.svg", PLY / "watermark.png", 150)

# Barra "indeterminata" (come un download che sta finendo): due segmenti che
# scorrono di continuo, curve uguali a quelle dell'anteprima approvata.
BAR_W, BAR_H, FRAMES, CYCLE = 220, 4, 63, 2.1   # 63 fotogrammi a 30 fps = 2,1 s


def bezier(p1x, p1y, p2x, p2y):
    def f(x):
        lo, hi = 0.0, 1.0
        for _ in range(40):
            t = (lo + hi) / 2
            bx = 3 * (1 - t) ** 2 * t * p1x + 3 * (1 - t) * t ** 2 * p2x + t ** 3
            if bx < x:
                lo = t
            else:
                hi = t
        t = (lo + hi) / 2
        return 3 * (1 - t) ** 2 * t * p1y + 3 * (1 - t) * t ** 2 * p2y + t ** 3
    return f


ease_a = bezier(.65, .815, .735, .395)
ease_b = bezier(.165, .84, .44, 1)


def segment(t, ease, l0, r0, l1, r1):
    """Posizione (left, right in % della barra) come nei keyframes CSS: 0%→60%, poi fermo."""
    p = min(t / 0.6, 1.0)
    e = ease(p)
    return l0 + (l1 - l0) * e, r0 + (r1 - r0) * e


for i in range(FRAMES):
    t = i / FRAMES
    segs = [segment(t, ease_a, -35, 100, 100, -90)]
    tb = (t * CYCLE - 1.15) / CYCLE % 1.0
    segs.append(segment(tb, ease_b, -200, 100, 107, -8))
    shapes = []
    for left, right in segs:
        x0 = max(0.0, left) * BAR_W / 100
        x1 = min(100.0, 100 - right) * BAR_W / 100
        if x1 - x0 > 0.5:
            shapes.append(f'<rect x="{x0:.2f}" y="0" width="{x1 - x0:.2f}" height="{BAR_H}" rx="{BAR_H / 2}" fill="#ffffff"/>')
    svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{BAR_W}" height="{BAR_H}">'
           f'<defs><clipPath id="c"><rect width="{BAR_W}" height="{BAR_H}" rx="{BAR_H / 2}"/></clipPath></defs>'
           f'<rect width="{BAR_W}" height="{BAR_H}" rx="{BAR_H / 2}" fill="#ffffff" fill-opacity="0.16"/>'
           f'<g clip-path="url(#c)">{"".join(shapes)}</g></svg>')
    render(svg, PLY / f"throbber-{i + 1:04d}.png")

# ------------------------------------------------ Plymouth (spegnimento e riavvio)
# Temi a parte: Plymouth mostra il logo in tutte le fasi, quindi al posto del logo
# ("watermark") c'è la scritta, già disegnata in Inter.
if "Inter" not in subprocess.run(["fc-match", "Inter"], capture_output=True, text=True, check=True).stdout:
    sys.exit("render-assets: manca il font Inter (pacchetto fonts-inter)")
theme = (REPO / "builder/rootfs/usr/share/plymouth/themes/forkos/forkos.plymouth").read_text(encoding="utf-8")
for name, text in (("forkos-spegnimento", "Spegnimento in corso"), ("forkos-riavvio", "Riavvio in corso")):
    out = PLY.parent / name
    render(f'<svg xmlns="http://www.w3.org/2000/svg" width="460" height="54"><text x="230" y="38" text-anchor="middle" '
           f'font-family="Inter" font-size="32" font-weight="500" fill="#ffffff">{text}</text></svg>', out / "watermark.png")
    for frame in PLY.glob("throbber-*.png"):
        shutil.copy(frame, out)
    (out / f"{name}.plymouth").write_text(
        theme.replace("Name=ForkOS", f"Name=ForkOS: {text}").replace("themes/forkos\n", f"themes/{name}\n"), encoding="utf-8")

# ------------------------------------------------------------ Calamares (installer)
CAL = ROOT / "usr/share/calamares/branding/forkos"
render_file(LOGOS / "forkos-logo.svg", CAL / "logo.png", 140)
render_file(LOGOS / "forkos-icon.svg", CAL / "icon.png", 128)
import base64
icon_b64 = base64.b64encode((LOGOS / "forkos-icon.svg").read_bytes()).decode()
welcome = f'''<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="1200" height="640" viewBox="0 0 1200 640">
<defs>
 <radialGradient id="g1" cx="0" cy="1" r="1.2"><stop offset="0" stop-color="#22D3EE"/><stop offset="0.55" stop-color="#22D3EE" stop-opacity="0"/></radialGradient>
 <radialGradient id="g2" cx="1" cy="0" r="1.2"><stop offset="0" stop-color="#2563EB"/><stop offset="0.6" stop-color="#2563EB" stop-opacity="0"/></radialGradient>
 <clipPath id="r"><rect width="1200" height="640" rx="40"/></clipPath>
</defs>
<g clip-path="url(#r)"><rect width="1200" height="640" fill="#0f1115"/><rect width="1200" height="640" fill="url(#g1)"/><rect width="1200" height="640" fill="url(#g2)"/></g>
<image x="440" y="160" width="320" height="320" xlink:href="data:image/svg+xml;base64,{icon_b64}"/>
</svg>'''
render(welcome, CAL / "welcome.png")

# ------------------------------------------------------------ Sfondi "Biforcazione"
WP = ROOT / "usr/share/wallpapers/ForkOS/contents"
WALL = {
    "images": ("#eef3ff", "#d9e6ff", "#2563EB", "#22D3EE", 0.85, 0.45),
    "images_dark": ("#0b0f1a", "#101a33", "#1d4ed8", "#22D3EE", 0.80, 0.35),
}
for folder, (bg0, bg1, c0, c1, o1, o2) in WALL.items():
    svg = f'''<svg xmlns="http://www.w3.org/2000/svg" width="3840" height="2160" viewBox="0 0 1600 900" preserveAspectRatio="xMidYMid slice">
<defs><linearGradient id="a" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="{bg0}"/><stop offset="1" stop-color="{bg1}"/></linearGradient>
<linearGradient id="b" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="{c0}"/><stop offset="1" stop-color="{c1}"/></linearGradient></defs>
<rect width="1600" height="900" fill="url(#a)"/>
<path d="M-100 760 C 400 760 560 640 820 560 C 1080 480 1200 300 1700 240" stroke="url(#b)" stroke-width="150" fill="none" stroke-linecap="round" opacity="{o1}"/>
<path d="M-100 760 C 400 760 640 720 900 740 C 1160 760 1300 820 1700 860" stroke="url(#b)" stroke-width="110" fill="none" stroke-linecap="round" opacity="{o2}"/>
</svg>'''
    render(svg, WP / folder / "3840x2160.png", 3840, 2160)
    render(svg, WP / folder / "1920x1080.png", 1920, 1080)
    if folder == "images_dark":    # il tema di serie è scuro
        # lo stesso, sfocato: caricamento al primo accesso (poi lo prepara forkos-lockscreen-sync)
        soft = svg.replace("<defs>", '<defs><filter id="f" x="-20%" y="-20%" width="140%" height="140%"><feGaussianBlur stdDeviation="42"/></filter>') \
                  .replace('<path d', '<g filter="url(#f)"><path d', 1).replace("</svg>", "</g></svg>")
        render(soft, ROOT / "usr/share/plasma/look-and-feel/org.forkos.desktop/contents/splash/images/sfondo.png", 1280, 720)
render(svg.replace('width="3840" height="2160"', 'width="800" height="450"'), WP / "screenshot.png", 800, 450)

print("Immagini ForkOS generate:")
for p in sorted(list(PLY.glob("*.png"))[:3] + list(CAL.glob("*.png")) + list(WP.rglob("*.png"))):
    print("  ", p.relative_to(ROOT))
