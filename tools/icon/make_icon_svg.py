"""Generates the PÓTHOS app icon SVG (reproducible template).

Motif: a stylised Greek Π shaped like an antique temple gate (two fluted
columns and a lintel), a rising four-point star, and an open laurel wreath –
gold on dark marble. Usage: python3 make_icon_svg.py [variant] > out.svg
variants: default | tinted
"""
import math, sys

variant = sys.argv[1] if len(sys.argv) > 1 else "default"
S = 1024
cx, cy = 512, 548

def leaf(x, y, angle, length=58, width=20):
    return (f'<ellipse cx="{x:.1f}" cy="{y:.1f}" rx="{length/2:.1f}" ry="{width/2:.1f}" '
            f'transform="rotate({angle:.1f} {x:.1f} {y:.1f})" fill="url(#gold)"/>')

parts = []
r = 352
for side in (-1, 1):
    # branch arc from bottom (100°) up to the side (~210°/330°)
    path = []
    for i in range(0, 61):
        a = math.radians(90 + side * (12 + i * 1.95))
        path.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    d = "M " + " L ".join(f"{x:.1f} {y:.1f}" for x, y in path)
    parts.append(f'<path d="{d}" stroke="url(#gold)" stroke-width="7" fill="none" stroke-linecap="round"/>')
    for k in range(9):
        t = 18 + k * 13.5
        a = math.radians(90 + side * t)
        x, y = cx + r * math.cos(a), cy + r * math.sin(a)
        tangent = math.degrees(a) + 90
        for off in (-1, 1):
            ox = x + off * 22 * math.cos(a)
            oy = y + off * 22 * math.sin(a)
            parts.append(leaf(ox, oy, tangent + side * off * 28 + (side * 20)))

wreath = "\n    ".join(parts)

bg = "#0B0B0B" if variant == "default" else "#000000"
gold_stops = ('<stop offset="0" stop-color="#F0DCA6"/><stop offset="0.45" stop-color="#C9A866"/><stop offset="1" stop-color="#8E6E36"/>'
              if variant == "default" else
              '<stop offset="0" stop-color="#FFFFFF"/><stop offset="1" stop-color="#BDBDBD"/>')

veins = "" if variant != "default" else """
  <g opacity="0.55" fill="none" stroke-linecap="round">
    <path d="M -40 300 C 180 260 260 420 480 380 S 820 250 1080 330" stroke="#2B2823" stroke-width="3"/>
    <path d="M -30 760 C 200 700 340 820 560 760 S 880 640 1060 700" stroke="#26231F" stroke-width="2"/>
    <path d="M 120 -20 C 160 200 90 380 180 560 S 140 900 220 1060" stroke="#221F1B" stroke-width="2"/>
    <path d="M 860 -30 C 820 180 930 330 880 520 S 950 860 900 1060" stroke="#24211D" stroke-width="2"/>
  </g>"""

flutes = []
for x0 in (392, 600):
    for i in range(1, 4):
        fx = x0 + i * 8
        flutes.append(f'<line x1="{fx}" y1="420" x2="{fx}" y2="672" stroke="{bg}" stroke-opacity="0.35" stroke-width="2"/>')
flutes = "\n    ".join(flutes)

svg = f"""<svg xmlns="http://www.w3.org/2000/svg" width="{S}" height="{S}" viewBox="0 0 {S} {S}">
  <defs>
    <radialGradient id="bg" cx="50%" cy="42%" r="70%">
      <stop offset="0" stop-color="{'#24211D' if variant == 'default' else '#000000'}"/>
      <stop offset="1" stop-color="{bg}"/>
    </radialGradient>
    <linearGradient id="gold" x1="0" y1="0" x2="0.35" y2="1">{gold_stops}</linearGradient>
  </defs>
  <rect width="{S}" height="{S}" fill="url(#bg)"/>{veins}
  <g>
    {wreath}
  </g>
  <!-- rising star -->
  <path d="M 512 196 L 524 246 L 574 258 L 524 270 L 512 320 L 500 270 L 450 258 L 500 246 Z" fill="url(#gold)"/>
  <!-- Π as temple gate: lintel with cornice, two fluted columns, bases -->
  <rect x="330" y="356" width="364" height="18" rx="3" fill="url(#gold)"/>
  <rect x="352" y="380" width="320" height="30" rx="3" fill="url(#gold)"/>
  <rect x="376" y="410" width="48" height="8" fill="url(#gold)"/>
  <rect x="600" y="410" width="48" height="8" fill="url(#gold)"/>
  <rect x="384" y="418" width="32" height="258" fill="url(#gold)"/>
  <rect x="608" y="418" width="32" height="258" fill="url(#gold)"/>
  <g>
    {flutes}
  </g>
  <rect x="372" y="676" width="56" height="12" rx="2" fill="url(#gold)"/>
  <rect x="596" y="676" width="56" height="12" rx="2" fill="url(#gold)"/>
  <rect x="360" y="690" width="80" height="12" rx="2" fill="url(#gold)"/>
  <rect x="584" y="690" width="80" height="12" rx="2" fill="url(#gold)"/>
</svg>
"""
print(svg)
