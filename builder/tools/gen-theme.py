#!/usr/bin/env python3
"""Genera il tema Aurorae "ForkOS" (chiaro e scuro) e gli schemi colore KDE.

I file generati sono salvati nel repository sotto builder/rootfs/usr/share/.
Per rigenerarli:  python3 builder/tools/gen-theme.py

Valori dal design system approvato (docs/mockups/forkos-design-system.html):
barra del titolo 38 px, finestre con raggio 14 px, pulsanti a cerchio da 14 px
(giallo · verde · rosso, chiusura all'estrema destra), titolo centrato.
Solo SVG Tiny (niente filtri né rgba): l'ombra è fatta di livelli concentrici.
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1] / "rootfs" / "usr" / "share"

P = 14      # spazio per l'ombra attorno alla finestra
R = 14      # raggio degli angoli superiori
B = 4       # bordo laterale/inferiore (anche area di ridimensionamento)
T = 38      # altezza della barra del titolo
LAYERS = 10

MODES = {
    "light": dict(
        theme="ForkOS", label="ForkOS", side="#f1f3f6", win="#ffffff",
        line="#0f141e", line_op=0.10, shadow_op=0.020, ink=(21, 23, 28),
        ink_inactive=(140, 146, 158), grey="#d5d8de",
    ),
    "dark": dict(
        theme="ForkOS-Dark", label="ForkOS scuro", side="#171a20", win="#1d2027",
        line="#ffffff", line_op=0.09, shadow_op=0.045, ink=(236, 238, 243),
        ink_inactive=(120, 127, 140), grey="#4a4f5a",
    ),
}
RED, YEL, GRN = "#FF5F57", "#FDBC2F", "#29C840"


def f(x):
    return f"{x:.3f}".rstrip("0").rstrip(".")


def shadow_layers(op, piece, w, h):
    """Strati d'ombra per un pezzo della cornice. Ogni strato è la finestra
    allargata di d px con opacità costante: sommati danno una sfumatura.
    L'ombra sta solo FUORI dalla finestra (finisce sotto la linea di bordo da
    1 px): con le finestre trasparenti, sotto, scurirebbe la barra del titolo."""
    out = []
    # interno della finestra, tolto con la regola pari-dispari
    hole = {
        "topleft": f"M{P+R} {P+1} A{R-1} {R-1} 0 0 0 {P+1} {P+R} L{P+1} {h} L{P+R} {h} Z",
        "topright": f"M0 {P+1} A{R-1} {R-1} 0 0 1 {R-1} {P+R} L{R-1} {h} L0 {h} Z",
        "bottomleft": f"M{P+1} 0 A{B-1} {B-1} 0 0 0 {P+B} {B-1} L{P+R} {B-1} L{P+R} 0 Z",
        "bottomright": f"M{R-1} 0 A{B-1} {B-1} 0 0 1 {R-B} {B-1} L0 {B-1} L0 0 Z",
    }.get(piece, "")
    for i in range(1, LAYERS + 1):
        d = P * i / LAYERS
        a = op
        path = lambda p: f'<path fill-rule="evenodd" d="{p} {hole}" fill="#000" fill-opacity="{a}"/>'
        if piece == "top":
            out.append(f'<rect x="0" y="{f(P-d)}" width="{w}" height="{f(d+1)}" fill="#000" fill-opacity="{a}"/>')
        elif piece == "bottom":
            out.append(f'<rect x="0" y="{B-1}" width="{w}" height="{f(d+1)}" fill="#000" fill-opacity="{a}"/>')
        elif piece == "left":
            out.append(f'<rect x="{f(P-d)}" y="0" width="{f(d+1)}" height="{h}" fill="#000" fill-opacity="{a}"/>')
        elif piece == "right":
            out.append(f'<rect x="{R-1}" y="0" width="{f(d+1)}" height="{h}" fill="#000" fill-opacity="{a}"/>')
        elif piece == "topleft":
            r = R + d
            out.append(path(f"M{P+R} {f(P-d)} A{f(r)} {f(r)} 0 0 0 {f(P-d)} {P+R} L{f(P-d)} {h} L{P+R} {h} Z"))
        elif piece == "topright":
            r = R + d
            out.append(path(f"M0 {f(P-d)} A{f(r)} {f(r)} 0 0 1 {f(R+d)} {P+R} L{f(R+d)} {h} L0 {h} Z"))
        elif piece == "bottomleft":
            r = B + d
            out.append(path(f"M{f(P-d)} 0 A{f(r)} {f(r)} 0 0 0 {P+B} {f(B+d)} L{P+R} {f(B+d)} L{P+R} 0 Z"))
        elif piece == "bottomright":
            r = B + d
            out.append(path(f"M{f(R+d)} 0 A{f(r)} {f(r)} 0 0 1 {R-B} {f(B+d)} L0 {f(B+d)} L0 0 Z"))
    return out


def mask_pieces():
    """Forma della finestra: dice a KWin dove sfocare lo sfondo dietro la barra
    del titolo. Nei temi pieni si chiama "vetro-..." e non fa niente;
    forkos-vetro la attiva (la rinomina "mask-...") nei temi trasparenti."""
    W, H, HB = P + R, P + T, P + B
    k = 'fill="#000"'
    rect = lambda x, y, w, h: f'<rect x="{x}" y="{y}" width="{w}" height="{h}" {k}/>'
    return [
        ("vetro-topleft", W, H, [f'<path d="M{W} {P} A{R} {R} 0 0 0 {P} {P+R} L{P} {H} L{W} {H} Z" {k}/>']),
        ("vetro-top", 1, H, [rect(0, P, 1, T)]),
        ("vetro-topright", W, H, [f'<path d="M0 {P} A{R} {R} 0 0 1 {R} {P+R} L{R} {H} L0 {H} Z" {k}/>']),
        ("vetro-left", W, 1, [rect(P, 0, R, 1)]),
        ("vetro-center", 1, 1, [rect(0, 0, 1, 1)]),
        ("vetro-right", W, 1, [rect(0, 0, R, 1)]),
        ("vetro-bottomleft", W, HB, [f'<path d="M{P} 0 A{B} {B} 0 0 0 {P+B} {B} L{W} {B} L{W} 0 Z" {k}/>']),
        ("vetro-bottom", 1, HB, [rect(0, 0, 1, B)]),
        ("vetro-bottomright", W, HB, [f'<path d="M{R} 0 A{B} {B} 0 0 1 {R-B} {B} L0 {B} L0 0 Z" {k}/>']),
    ]


def frame_pieces(m, prefix, shadow_op, maximized=False):
    """Restituisce (id, larghezza, altezza, contenuto) per i 9 pezzi della cornice."""
    side, win, line, lop = m["side"], m["win"], m["line"], m["line_op"]
    pieces = []
    if maximized:
        sep = f'<rect x="0" y="{T-1}" width="1" height="1" fill="{line}" fill-opacity="{lop}"/>'
        for name in ("topleft", "top", "topright"):
            pieces.append((name, 1, T, [f'<rect x="0" y="0" width="1" height="{T}" fill="{side}" fill-opacity="1"/>', sep]))
        for name in ("left", "center", "right", "bottomleft", "bottom", "bottomright"):
            pieces.append((name, 1, 1, [f'<rect x="0" y="0" width="1" height="1" fill="{win}" fill-opacity="1"/>']))
        return [(f"{prefix}-{n}", w, h, c) for n, w, h, c in pieces]

    W, H = P + R, P + T          # colonne laterali e riga superiore
    HB = P + B                   # riga inferiore
    sep_y = P + T - 1
    # angolo in alto a sinistra
    c = shadow_layers(shadow_op, "topleft", W, H)
    c.append(f'<path d="M{W} {P} A{R} {R} 0 0 0 {P} {P+R} L{P} {H} L{W} {H} Z" fill="{side}" fill-opacity="1"/>')
    c.append(f'<path d="M{W} {P} A{R} {R} 0 0 0 {P} {P+R} L{P} {H} L{P+1} {H} L{P+1} {P+R} A{R-1} {R-1} 0 0 1 {W} {P+1} Z" fill="{line}" fill-opacity="{lop}"/>')
    c.append(f'<rect x="{P}" y="{sep_y}" width="{R}" height="1" fill="{line}" fill-opacity="{lop}"/>')
    pieces.append(("topleft", W, H, c))
    # bordo superiore (barra del titolo)
    c = shadow_layers(shadow_op, "top", 1, H)
    c.append(f'<rect x="0" y="{P}" width="1" height="{T}" fill="{side}" fill-opacity="1"/>')
    c.append(f'<rect x="0" y="{P}" width="1" height="1" fill="{line}" fill-opacity="{lop}"/>')
    c.append(f'<rect x="0" y="{sep_y}" width="1" height="1" fill="{line}" fill-opacity="{lop}"/>')
    pieces.append(("top", 1, H, c))
    # angolo in alto a destra
    c = shadow_layers(shadow_op, "topright", W, H)
    c.append(f'<path d="M0 {P} A{R} {R} 0 0 1 {R} {P+R} L{R} {H} L0 {H} Z" fill="{side}" fill-opacity="1"/>')
    c.append(f'<path d="M0 {P} A{R} {R} 0 0 1 {R} {P+R} L{R} {H} L{R-1} {H} L{R-1} {P+R} A{R-1} {R-1} 0 0 0 0 {P+1} Z" fill="{line}" fill-opacity="{lop}"/>')
    c.append(f'<rect x="0" y="{sep_y}" width="{R}" height="1" fill="{line}" fill-opacity="{lop}"/>')
    pieces.append(("topright", W, H, c))
    # lati
    c = shadow_layers(shadow_op, "left", W, 1)
    c.append(f'<rect x="{P}" y="0" width="{R}" height="1" fill="{win}" fill-opacity="1"/>')
    c.append(f'<rect x="{P}" y="0" width="1" height="1" fill="{line}" fill-opacity="{lop}"/>')
    pieces.append(("left", W, 1, c))
    pieces.append(("center", 1, 1, [f'<rect x="0" y="0" width="1" height="1" fill="{win}" fill-opacity="1"/>']))
    c = shadow_layers(shadow_op, "right", W, 1)
    c.append(f'<rect x="0" y="0" width="{R}" height="1" fill="{win}" fill-opacity="1"/>')
    c.append(f'<rect x="{R-1}" y="0" width="1" height="1" fill="{line}" fill-opacity="{lop}"/>')
    pieces.append(("right", W, 1, c))
    # riga inferiore
    c = shadow_layers(shadow_op, "bottomleft", W, HB)
    c.append(f'<path d="M{P} 0 A{B} {B} 0 0 0 {P+B} {B} L{W} {B} L{W} 0 Z" fill="{win}" fill-opacity="1"/>')
    c.append(f'<path d="M{P} 0 A{B} {B} 0 0 0 {P+B} {B} L{W} {B} L{W} {B-1} L{P+B} {B-1} A{B-1} {B-1} 0 0 1 {P+1} 0 Z" fill="{line}" fill-opacity="{lop}"/>')
    pieces.append(("bottomleft", W, HB, c))
    c = shadow_layers(shadow_op, "bottom", 1, HB)
    c.append(f'<rect x="0" y="0" width="1" height="{B}" fill="{win}" fill-opacity="1"/>')
    c.append(f'<rect x="0" y="{B-1}" width="1" height="1" fill="{line}" fill-opacity="{lop}"/>')
    pieces.append(("bottom", 1, HB, c))
    c = shadow_layers(shadow_op, "bottomright", W, HB)
    c.append(f'<path d="M{R} 0 A{B} {B} 0 0 1 {R-B} {B} L0 {B} L0 0 Z" fill="{win}" fill-opacity="1"/>')
    c.append(f'<path d="M{R} 0 A{B} {B} 0 0 1 {R-B} {B} L0 {B} L0 {B-1} L{R-B} {B-1} A{B-1} {B-1} 0 0 0 {R-1} 0 Z" fill="{line}" fill-opacity="{lop}"/>')
    pieces.append(("bottomright", W, HB, c))
    return [(f"{prefix}-{n}", w, h, c) for n, w, h, c in pieces]


def svg_doc(groups):
    """Dispone i pezzi in colonna, ognuno nel proprio gruppo con id."""
    y, body, width = 0, [], 0
    for gid, w, h, content in groups:
        body.append(f'<g id="{gid}" transform="translate(0,{y})">'
                    f'<rect x="0" y="0" width="{w}" height="{h}" fill="none" stroke="none"/>'
                    + "".join(content) + "</g>")
        y += h + 4
        width = max(width, w)
    return ('<?xml version="1.0" encoding="UTF-8"?>\n'
            f'<svg xmlns="http://www.w3.org/2000/svg" version="1.1" width="{width}" height="{y}" viewBox="0 0 {width} {y}">\n'
            + "\n".join(body) + "\n</svg>\n")


GLYPHS = {
    "close": '<path d="M5.5 5.5 L10.5 10.5 M10.5 5.5 L5.5 10.5" fill="none" stroke="#000" stroke-opacity="0.55" stroke-width="1.6" stroke-linecap="round"/>',
    "minimize": '<path d="M5 8 L11 8" fill="none" stroke="#000" stroke-opacity="0.55" stroke-width="1.6" stroke-linecap="round"/>',
    "maximize": '<path d="M5.2 10.8 L5.2 7 L9 10.8 Z M10.8 5.2 L10.8 9 L7 5.2 Z" fill="#000" fill-opacity="0.55"/>',
    "restore": '<path d="M8 8 L8 4.6 L11.4 8 Z M8 8 L8 11.4 L4.6 8 Z" fill="#000" fill-opacity="0.55"/>',
}
BUTTON_COLOR = {"close": RED, "minimize": YEL, "maximize": GRN, "restore": GRN}


def shade(hex_color, k):
    r, g, b = (int(hex_color[i:i + 2], 16) for i in (1, 3, 5))
    return "#%02x%02x%02x" % tuple(max(0, int(v * k)) for v in (r, g, b))


def button_svg(kind, m):
    col = BUTTON_COLOR[kind]
    circle = lambda fill: f'<circle cx="8" cy="8" r="7" fill="{fill}"/>'
    ring = '<circle cx="8" cy="8" r="6.5" fill="none" stroke="#000" stroke-opacity="0.12" stroke-width="1"/>'
    states = {
        "active-center": [circle(col), ring],
        "hover-center": [circle(col), ring, GLYPHS[kind]],
        "pressed-center": [circle(shade(col, 0.82)), ring, GLYPHS[kind]],
        "inactive-center": [circle(m["grey"])],
        "hover-inactive-center": [circle(col), ring, GLYPHS[kind]],
        "pressed-inactive-center": [circle(shade(col, 0.82)), ring, GLYPHS[kind]],
        "deactivated-center": [circle(m["grey"])],
        "deactivated-inactive-center": [circle(m["grey"])],
    }
    return svg_doc([(k, 16, 16, v) for k, v in states.items()])


def write(path, text):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding="utf-8")


for mode, m in MODES.items():
    d = ROOT / "aurorae" / "themes" / m["theme"]
    groups = []
    groups += frame_pieces(m, "decoration", m["shadow_op"])
    groups += frame_pieces(m, "decoration-inactive", m["shadow_op"] * 0.55)
    groups += frame_pieces(m, "decoration-maximized", 0, maximized=True)
    groups += frame_pieces(m, "decoration-maximized-inactive", 0, maximized=True)
    groups += mask_pieces()
    write(d / "decoration.svg", svg_doc(groups))
    for kind in GLYPHS:
        write(d / f"{kind}.svg", button_svg(kind, m))
    ink = ",".join(map(str, m["ink"]))
    inactive = ",".join(map(str, m["ink_inactive"]))
    write(d / f"{m['theme']}rc", f"""[General]
ActiveTextColor={ink}
InactiveTextColor={inactive}
TitleAlignment=Center
TitleVerticalAlignment=Center
Animation=120

[Layout]
BorderLeft={B}
BorderRight={B}
BorderBottom={B}
TitleEdgeTop=11
TitleEdgeBottom=11
TitleEdgeLeft=12
TitleEdgeRight=11
TitleEdgeTopMaximized=11
TitleEdgeBottomMaximized=11
TitleEdgeLeftMaximized=12
TitleEdgeRightMaximized=11
TitleBorderLeft=8
TitleBorderRight=8
TitleHeight=16
ButtonWidth=16
ButtonHeight=16
ButtonSpacing=6
ButtonMarginTop=0
ExplicitButtonSpacer=10
PaddingTop={P}
PaddingBottom={P}
PaddingLeft={P}
PaddingRight={P}
""")
    write(d / "metadata.desktop", f"""[Desktop Entry]
Name={m['label']}
Comment=Decorazione delle finestre di ForkOS: titolo centrato, pulsanti a cerchio a destra
X-KDE-PluginInfo-Author=TheOSDude1
X-KDE-PluginInfo-Name={m['theme']}
X-KDE-PluginInfo-Version=1.0.0
X-KDE-PluginInfo-License=GPL-3.0-or-later
X-KDE-PluginInfo-Category=
""")

# ---------------------------------------------------------------- schemi colore
SCHEMES = {
    "ForkOSLight": dict(
        name="ForkOS chiaro", window=(241, 243, 246), window_alt=(232, 235, 241),
        view=(255, 255, 255), view_alt=(247, 248, 250), button=(232, 235, 241),
        button_alt=(220, 224, 232), ink=(21, 23, 28), ink2=(93, 100, 114),
        accent=(37, 99, 235), accent2=(29, 78, 216), tooltip=(252, 252, 254),
        comp=(29, 32, 39), comp_ink=(236, 238, 243), visited=(124, 58, 237),
        neg=(220, 38, 38), neu=(217, 119, 6), pos=(22, 163, 74),
        wm_inactive_ink=(140, 146, 158),
    ),
    "ForkOSDark": dict(
        name="ForkOS scuro", window=(23, 26, 32), window_alt=(29, 32, 39),
        view=(29, 32, 39), view_alt=(34, 38, 46), button=(42, 46, 55),
        button_alt=(52, 57, 68), ink=(236, 238, 243), ink2=(153, 160, 173),
        accent=(59, 130, 246), accent2=(37, 99, 235), tooltip=(32, 35, 43),
        comp=(15, 17, 21), comp_ink=(236, 238, 243), visited=(167, 139, 250),
        neg=(248, 113, 113), neu=(251, 191, 36), pos=(74, 222, 128),
        wm_inactive_ink=(120, 127, 140),
    ),
}


def c(t):
    return ",".join(map(str, t))


def section(s, bg, bg_alt, fg, fg2):
    return f"""BackgroundAlternate={c(bg_alt)}
BackgroundNormal={c(bg)}
DecorationFocus={c(s['accent'])}
DecorationHover={c(s['accent'])}
ForegroundActive={c(s['accent'])}
ForegroundInactive={c(fg2)}
ForegroundLink={c(s['accent'])}
ForegroundNegative={c(s['neg'])}
ForegroundNeutral={c(s['neu'])}
ForegroundNormal={c(fg)}
ForegroundPositive={c(s['pos'])}
ForegroundVisited={c(s['visited'])}
"""


for sid, s in SCHEMES.items():
    white = (255, 255, 255)
    text = f"""[ColorEffects:Disabled]
Color=56,56,56
ColorAmount=0
ColorEffect=0
ContrastAmount=0.65
ContrastEffect=1
IntensityAmount=0.1
IntensityEffect=2

[ColorEffects:Inactive]
ChangeSelectionColor=true
Color=112,111,110
ColorAmount=0.025
ColorEffect=2
ContrastAmount=0.1
ContrastEffect=2
Enable=false
IntensityAmount=0
IntensityEffect=0

[Colors:Button]
{section(s, s['button'], s['button_alt'], s['ink'], s['ink2'])}
[Colors:Complementary]
{section(s, s['comp'], s['comp'], s['comp_ink'], s['ink2'])}
[Colors:Header]
{section(s, s['window'], s['window_alt'], s['ink'], s['ink2'])}
[Colors:Header][Inactive]
{section(s, s['window'], s['window_alt'], s['ink'], s['ink2'])}
[Colors:Selection]
{section(s, s['accent'], s['accent2'], white, (219, 234, 254))}
[Colors:Tooltip]
{section(s, s['tooltip'], s['window'], s['ink'], s['ink2'])}
[Colors:View]
{section(s, s['view'], s['view_alt'], s['ink'], s['ink2'])}
[Colors:Window]
{section(s, s['window'], s['window_alt'], s['ink'], s['ink2'])}
[General]
ColorScheme={sid}
Name={s['name']}
shadeSortColumn=true

[KDE]
contrast=4

[WM]
activeBackground={c(s['window'])}
activeBlend={c(s['window'])}
activeForeground={c(s['ink'])}
inactiveBackground={c(s['window'])}
inactiveBlend={c(s['window'])}
inactiveForeground={c(s['wm_inactive_ink'])}
"""
    write(ROOT / "color-schemes" / f"{sid}.colors", text)

print("Tema Aurorae e schemi colore generati in", ROOT)

# ------------------------------------------------- stile Plasma: indicatori del dock
# Tema Plasma "ForkOS": sostituisce solo widgets/tasks.svg di Breeze (il resto
# viene dal tema predefinito). Le app aperte hanno un pallino/pillola centrato
# sotto l'icona al posto della linea di Kubuntu/Breeze.
# Limite di Plasma: i bordi di una cornice si ripetono, quindi la forma è fatta
# da due semicerchi negli angoli inferiori + un tratto centrale che si allunga
# quanto serve (su icone strette è un pallino, su icone larghe una pillola corta).
CW, TH, BH, PILL_Y, PILL_H = 22, 6, 9, 2, 5
STYLE = ('<defs><style id="current-color-scheme" type="text/css">'
         '.ColorScheme-Text{color:#15171c;}.ColorScheme-Highlight{color:#2563eb;}'
         '.ColorScheme-NeutralText{color:#f59e0b;}</style></defs>')


def tasks_pieces(prefix, dot_class, dot_op, hover_bg):
    r = PILL_H / 2
    cy = PILL_Y + r
    bg = lambda shape: (f'{shape} class="ColorScheme-Text" fill="currentColor" fill-opacity="0.10"/>'
                        if hover_bg else "")
    dot = lambda shape: f'{shape} class="{dot_class}" fill="currentColor" fill-opacity="{dot_op}"/>'
    R2 = 10
    p = []
    p.append(("topleft", CW, TH, [bg(f'<path d="M{CW} 0 L{R2} 0 A{R2} {R2} 0 0 0 0 {R2} L0 {TH} L{CW} {TH} Z"') if TH >= R2 else bg(f'<path d="M{CW} 0 L{R2} 0 Q0 0 0 {TH} L{CW} {TH} Z"')]))
    p.append(("top", 1, TH, [bg(f'<rect x="0" y="0" width="1" height="{TH}"')]))
    p.append(("topright", CW, TH, [bg(f'<path d="M0 0 L{CW-R2} 0 Q{CW} 0 {CW} {TH} L0 {TH} Z"')]))
    p.append(("left", CW, 1, [bg(f'<rect x="0" y="0" width="{CW}" height="1"')]))
    p.append(("center", 1, 1, [bg('<rect x="0" y="0" width="1" height="1"')]))
    p.append(("right", CW, 1, [bg(f'<rect x="0" y="0" width="{CW}" height="1"')]))
    p.append(("bottomleft", CW, BH, [bg(f'<path d="M0 0 L{CW} 0 L{CW} {BH} L{R2} {BH} Q0 {BH} 0 0 Z"'),
                                      dot(f'<path d="M{CW} {PILL_Y} A{r} {r} 0 0 0 {CW} {PILL_Y+PILL_H} Z"')]))
    p.append(("bottom", 1, BH, [bg(f'<rect x="0" y="0" width="1" height="{BH}"'),
                                dot(f'<rect x="0" y="{PILL_Y}" width="1" height="{PILL_H}"')]))
    p.append(("bottomright", CW, BH, [bg(f'<path d="M0 0 L{CW} 0 Q{CW} {BH} {CW-R2} {BH} L0 {BH} Z"'),
                                       dot(f'<path d="M0 {PILL_Y} A{r} {r} 0 0 1 0 {PILL_Y+PILL_H} Z"')]))
    p.append(("hint-left-margin", 4, 1, []))
    p.append(("hint-right-margin", 4, 1, []))
    p.append(("hint-top-margin", 1, 4, []))
    p.append(("hint-bottom-margin", 1, BH, []))
    return [(f"{prefix}-{n}", w, h, [x for x in c if x]) for n, w, h, c in p]


groups = []
groups += tasks_pieces("normal", "ColorScheme-Text", 0.55, False)
groups += tasks_pieces("focus", "ColorScheme-Highlight", 1, False)
groups += tasks_pieces("hover", "ColorScheme-Text", 0.55, True)
groups += tasks_pieces("minimized", "ColorScheme-Text", 0.28, False)
groups += tasks_pieces("attention", "ColorScheme-NeutralText", 1, False)
doc = svg_doc(groups).replace('viewBox', 'xmlns:xlink="http://www.w3.org/1999/xlink" viewBox', 1)
doc = doc.replace("\n<g ", "\n" + STYLE + "\n<g ", 1)
PT = ROOT / "plasma" / "desktoptheme" / "ForkOS"
write(PT / "widgets" / "tasks.svg", doc)

# Contorno dei menu e dei suggerimenti di Plasma (approvato: docs/mockups/forkos-menu-barra.html):
# angoli arrotondati, vetro (versione "translucent"), bordo sottile, ombra leggera.
# Tutte le forme restano dentro il proprio pezzo (niente bordi a mezzo pixel).
FSTYLE = ('<defs><style id="current-color-scheme" type="text/css">'
          '.ColorScheme-Background{color:#fcfcfe;}.ColorScheme-Text{color:#15171c;}</style></defs>')


def menu_frame(R, HM, bg_op, line_op, S, sh_op, layers=8):
    bg = lambda d: f'<path d="{d}" class="ColorScheme-Background" fill="currentColor" fill-opacity="{bg_op}"/>'
    ln = lambda d: f'<path d="{d}" class="ColorScheme-Text" fill="currentColor" fill-opacity="{line_op}"/>'
    p = []
    p.append(("topleft", R, R, [bg(f"M{R} 0 A{R} {R} 0 0 0 0 {R} L{R} {R} Z"),
                                ln(f"M{R} 0 A{R} {R} 0 0 0 0 {R} L1 {R} A{R-1} {R-1} 0 0 1 {R} 1 Z")]))
    p.append(("topright", R, R, [bg(f"M0 0 A{R} {R} 0 0 1 {R} {R} L0 {R} Z"),
                                 ln(f"M0 0 A{R} {R} 0 0 1 {R} {R} L{R-1} {R} A{R-1} {R-1} 0 0 0 0 1 Z")]))
    p.append(("bottomleft", R, R, [bg(f"M0 0 A{R} {R} 0 0 0 {R} {R} L{R} 0 Z"),
                                   ln(f"M0 0 A{R} {R} 0 0 0 {R} {R} L{R} {R-1} A{R-1} {R-1} 0 0 1 1 0 Z")]))
    p.append(("bottomright", R, R, [bg(f"M{R} 0 A{R} {R} 0 0 1 0 {R} L0 0 Z"),
                                    ln(f"M{R} 0 A{R} {R} 0 0 1 0 {R} L0 {R-1} A{R-1} {R-1} 0 0 0 {R-1} 0 Z")]))
    p.append(("top", 1, R, [bg(f"M0 0 H1 V{R} H0 Z"), ln("M0 0 H1 V1 H0 Z")]))
    p.append(("bottom", 1, R, [bg(f"M0 0 H1 V{R} H0 Z"), ln(f"M0 {R-1} H1 V{R} H0 Z")]))
    p.append(("left", R, 1, [bg(f"M0 0 H{R} V1 H0 Z"), ln("M0 0 H1 V1 H0 Z")]))
    p.append(("right", R, 1, [bg(f"M0 0 H{R} V1 H0 Z"), ln(f"M{R-1} 0 H{R} V1 H{R-1} Z")]))
    p.append(("center", 1, 1, [bg("M0 0 H1 V1 H0 Z")]))
    for n in ("top", "bottom"):
        p.append((f"hint-{n}-margin", 1, HM, []))
    for n in ("left", "right"):
        p.append((f"hint-{n}-margin", HM, 1, []))
    # ombra: strati sempre più larghi attorno alla forma arrotondata, solo all'esterno
    if S:
        T = S + R
        a = round(sh_op / layers, 4)
        corner = []
        for i in range(1, layers + 1):
            d = S * i / layers
            rr = R + d
            corner.append(f'<path d="M{f(T-rr)} {T} A{f(rr)} {f(rr)} 0 0 1 {T} {f(T-rr)} L{T} {S} '
                          f'A{R} {R} 0 0 0 {S} {T} Z" fill="#000" fill-opacity="{a}"/>')
        edge_v = [f'<rect x="0" y="{f(S - S*i/layers)}" width="1" height="{f(S*i/layers)}" fill="#000" fill-opacity="{a}"/>'
                  for i in range(1, layers + 1)]
        edge_h = [f'<rect x="{f(S - S*i/layers)}" y="0" width="{f(S*i/layers)}" height="1" fill="#000" fill-opacity="{a}"/>'
                  for i in range(1, layers + 1)]
        flip = {"topleft": "", "topright": f"matrix(-1 0 0 1 {T} 0)",
                "bottomleft": f"matrix(1 0 0 -1 0 {T})", "bottomright": f"matrix(-1 0 0 -1 {T} {T})"}
        for n, m in flip.items():
            inner = "".join(corner)
            p.append((f"shadow-{n}", T, T, [f'<g transform="{m}">{inner}</g>' if m else inner]))
        p.append(("shadow-top", 1, S, edge_v))
        p.append(("shadow-bottom", 1, S, [f'<g transform="matrix(1 0 0 -1 0 {S})">{"".join(edge_v)}</g>']))
        p.append(("shadow-left", S, 1, edge_h))
        p.append(("shadow-right", S, 1, [f'<g transform="matrix(-1 0 0 1 {S} 0)">{"".join(edge_h)}</g>']))
        for n in ("top", "bottom"):
            p.append((f"shadow-hint-{n}-margin", 1, S, []))
        for n in ("left", "right"):
            p.append((f"shadow-hint-{n}-margin", S, 1, []))
    d = svg_doc(p).replace('viewBox', 'xmlns:xlink="http://www.w3.org/1999/xlink" viewBox', 1)
    return d.replace("\n<g ", "\n" + FSTYLE + "\n<g ", 1)


write(PT / "dialogs" / "background.svg", menu_frame(20, 12, 0.97, 0.10, 14, 0.16))
write(PT / "translucent" / "dialogs" / "background.svg", menu_frame(20, 12, 0.80, 0.10, 14, 0.16))
write(PT / "widgets" / "tooltip.svg", menu_frame(10, 6, 0.97, 0.10, 6, 0.10, 5))
write(PT / "translucent" / "widgets" / "tooltip.svg", menu_frame(10, 6, 0.86, 0.10, 6, 0.10, 5))
# Barra in alto, dock e barra "Windows" (approvato: docs/mockups/forkos-scuro-vetro-claude.html):
# vetro smerigliato. La versione "translucent" (con l'effetto Sfocatura di KWin) è molto
# trasparente; quella piena resta per quando la sfocatura non c'è.
write(PT / "widgets" / "panel-background.svg", menu_frame(18, 4, 0.96, 0.08, 8, 0.14, 6))
write(PT / "translucent" / "widgets" / "panel-background.svg", menu_frame(18, 4, 0.50, 0.10, 8, 0.14, 6))
# Voci del menu delle app nella barra (File, Modifica...; widget "appmenu" di Plasma)
# (approvato: docs/mockups/forkos-ritocchi-barra-menu-snap.html): rettangolo grigio
# semitrasparente arrotondato, staccato di 4 px dal bordo in alto e in basso della
# barra. Grigio fisso: il testo sopra è bianco sia col tema scuro sia con quello chiaro.
def bar_item(R, VI, HI, op):
    """pezzi con margine trasparente VI (sopra/sotto) e HI (ai lati)"""
    fill = lambda d: f'<path d="{d}" fill="#6b7280" fill-opacity="{op}"/>' if op else ""
    W, H = HI + R, VI + R
    p = []
    p.append(("topleft", W, H, [fill(f"M{HI} {H} A{R} {R} 0 0 1 {W} {VI} L{W} {H} Z")]))
    p.append(("topright", W, H, [fill(f"M0 {VI} A{R} {R} 0 0 1 {R} {H} L0 {H} Z")]))
    p.append(("bottomleft", W, H, [fill(f"M{HI} 0 A{R} {R} 0 0 0 {W} {R} L{W} 0 Z")]))
    p.append(("bottomright", W, H, [fill(f"M0 0 L{R} 0 A{R} {R} 0 0 1 0 {R} Z")]))
    p.append(("top", 1, H, [fill(f"M0 {VI} H1 V{H} H0 Z")]))
    p.append(("bottom", 1, H, [fill(f"M0 0 H1 V{R} H0 Z")]))
    p.append(("left", W, 1, [fill(f"M{HI} 0 H{W} V1 H{HI} Z")]))
    p.append(("right", W, 1, [fill(f"M0 0 H{R} V1 H0 Z")]))
    p.append(("center", 1, 1, [fill("M0 0 H1 V1 H0 Z")]))
    return p


def bar_items():
    groups = []
    for prefix, op in (("normal", 0), ("hover", 0.50), ("pressed", 0.66)):
        groups += [(f"{prefix}-{n}", w, h, c) for n, w, h, c in bar_item(7, 4, 1, op)]
        for n in ("top", "bottom"):
            groups.append((f"{prefix}-hint-{n}-margin", 1, 6, []))
        for n in ("left", "right"):
            groups.append((f"{prefix}-hint-{n}-margin", 9, 1, []))
    return svg_doc(groups)


write(PT / "widgets" / "menubaritem.svg", bar_items())
write(PT / "metadata.json", """{
    "KPlugin": {
        "Authors": [ { "Name": "TheOSDude1" } ],
        "Description": "Stile Plasma di ForkOS (basato su Breeze)",
        "Id": "ForkOS",
        "License": "GPL-3.0-or-later",
        "Name": "ForkOS",
        "Version": "1.0.0"
    },
    "X-Plasma-API-Minimum-Version": "6.0"
}
""")
write(PT / "plasmarc", "[Settings]\nFallbackTheme=default\n")
print("Stile Plasma ForkOS generato")
