# Draws the Google Play feature graphic (1024 x 500).
# Usage: python tool/make_feature_graphic.py ../store/android/de-DE/images/featureGraphic.png  (needs Pillow)
import sys
from PIL import Image, ImageDraw, ImageFont

OUT = sys.argv[1]
K = 3                     # supersampling factor
W, H = 1024 * K, 500 * K
TOP, BOT = (18, 112, 190), (0, 70, 128)      # same gradient as the app icon
BLUE, WHITE = (0, 90, 159), (255, 255, 255)
PALE = (205, 225, 245)
FONTS = 'assets/fonts/'

im = Image.new('RGB', (W, H))
d = ImageDraw.Draw(im)
for y in range(H):
    t = y / (H - 1)
    d.line([(0, y), (W, y)], fill=tuple(round(a + (b - a) * t) for a, b in zip(TOP, BOT)))

# Faint large house in the background on the right, for depth.
def house(d, cx, cy, w, col_house, col_check):
    def P(x, y): return (cx + (x - 0.5) * w, cy + (y - 0.5) * w)
    r = 0.035 * w
    roof = [P(0.5, 0.06), P(0.98, 0.50), P(0.02, 0.50)]
    d.polygon(roof, fill=col_house)
    d.line(roof + [roof[0]], fill=col_house, width=int(2 * r), joint='curve')
    for p in roof: d.ellipse([p[0] - r, p[1] - r, p[0] + r, p[1] + r], fill=col_house)
    x0, y0 = P(0.15, 0.40); x1, y1 = P(0.85, 0.95)
    d.rounded_rectangle([x0, y0, x1, y1], radius=int(0.06 * w), fill=col_house)
    c0, c1 = P(0.70, 0.12), P(0.80, 0.36)
    d.rectangle([c0, c1], fill=col_house)
    if col_check:
        pts = [P(0.32, 0.70), P(0.45, 0.82), P(0.69, 0.56)]
        lw = int(0.085 * w)
        d.line(pts, fill=col_check, width=lw, joint='curve')
        for p in (pts[0], pts[-1]): d.ellipse([p[0] - lw / 2, p[1] - lw / 2, p[0] + lw / 2, p[1] + lw / 2], fill=col_check)

ghost = Image.new('RGBA', (W, H), (0, 0, 0, 0))
house(ImageDraw.Draw(ghost), W * 0.93, H * 0.62, H * 1.25, (255, 255, 255, 18), None)
im.paste(ghost, (0, 0), ghost)

# The icon: white rounded tile with the blue house, left of centre.
tile = int(260 * K); tx, ty = int(120 * K), (H - tile) // 2
shadow = Image.new('RGBA', (W, H), (0, 0, 0, 0))
ImageDraw.Draw(shadow).rounded_rectangle([tx + 6 * K, ty + 10 * K, tx + tile + 6 * K, ty + tile + 10 * K], radius=int(tile * 0.22), fill=(0, 30, 60, 70))
im.paste(shadow, (0, 0), shadow)
d = ImageDraw.Draw(im)
d.rounded_rectangle([tx, ty, tx + tile, ty + tile], radius=int(tile * 0.22), fill=WHITE)
house(d, tx + tile / 2, ty + tile * 0.52, tile * 0.66, BLUE, WHITE)

# Text block.
bold = lambda s: ImageFont.truetype(FONTS + 'Roboto-Bold.ttf', s * K)
regular = lambda s: ImageFont.truetype(FONTS + 'Roboto-Regular.ttf', s * K)
x = tx + tile + 56 * K
d.text((x, 128 * K), 'Mietspiegel Check', font=bold(58), fill=WHITE)
d.text((x, 196 * K), 'München', font=bold(58), fill=WHITE)
d.line([(x, 284 * K), (x + 72 * K, 284 * K)], fill=PALE, width=5 * K)
d.text((x, 306 * K), 'Ortsübliche Vergleichsmiete', font=regular(30), fill=PALE)
d.text((x, 346 * K), 'nach dem Mietspiegel 2025', font=regular(30), fill=PALE)

im.resize((1024, 500), Image.LANCZOS).save(OUT)
