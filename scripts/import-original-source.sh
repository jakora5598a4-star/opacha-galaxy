#!/usr/bin/env bash
set -euo pipefail

UPSTREAM_URL="https://github.com/yiotro/Opacha-mda.git"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

git clone --depth 1 "$UPSTREAM_URL" "$TMP_DIR/source"
git -C "$TMP_DIR/source" checkout 7e95e1f81281f693a190dcf663a6822106cf59ce
mkdir -p core/src/main/java android/src/main/assets desktop/assets
cp -R "$TMP_DIR/source/src/." core/src/main/java/
cp -R "$TMP_DIR/source/assets/." android/src/main/assets/
cp -R "$TMP_DIR/source/assets/." desktop/assets/

# First launch defaults: full-resolution graphics and the standard color palette.
python3 - <<'PY'
from pathlib import Path
settings = Path("core/src/main/java/yio/tro/opacha/SettingsManager.java")
source = settings.read_text()
needle = '        thinBezels = prefs.getBoolean("thin_bezels", false);\n'
patch = needle + '''\n        if (!prefs.getBoolean("original_graphics_restored", false)) {
            graphicsQuality = 2;
            colorblindMode = false;
            prefs.putInteger("graphics_quality", graphicsQuality);
            prefs.putBoolean("colorblind", false);
            prefs.putBoolean("original_graphics_restored", true);
            prefs.flush();
        }
'''
if source.count(needle) != 1:
    raise SystemExit("Could not safely locate original graphics settings initialization")
settings.write_text(source.replace(needle, patch))
PY

# Apply the requested visual direction to the original game's own render assets:
# deep-violet starfield, detailed colored planets, brighter colored links, and
# a soft light menu backdrop. Gameplay and menus remain the original LibGDX game.
python3 - <<'PY'
from PIL import Image, ImageDraw, ImageFilter
from pathlib import Path
import math, random, re

assets = Path("android/src/main/assets")
atlas_path = assets / "game/atlas/atlas_texture.png"
structure_path = assets / "game/atlas/atlas_structure.txt"
if not atlas_path.exists() or not structure_path.exists():
    raise SystemExit("Original game atlas was not found")

atlas = Image.open(atlas_path).convert("RGBA")
structure = structure_path.read_text().splitlines()
regions = {}
for line in structure:
    m = re.match(r"([^#]+)#\s*(\d+)\s+(\d+)\s+(\d+)\s+(\d+)", line.strip())
    if m:
        name, x, y, w, h = m.groups()
        regions[name] = (int(x), int(y), int(w), int(h))

planet_colors = {
    "cyan": (40, 185, 255),
    "green": (76, 213, 111),
    "neutral": (184, 190, 211),
    "red": (255, 92, 104),
    "yellow": (255, 202, 67),
}

def make_planet(size, base, seed):
    # Render at 4x for crisp highlights and crater edges.
    s = max(128, size * 4)
    cx = cy = (s - 1) / 2
    radius = s * 0.465
    rng = random.Random(seed)
    im = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    pix = im.load()
    light = (-0.38, 0.42)
    for y in range(s):
        for x in range(s):
            dx, dy = (x-cx)/radius, (y-cy)/radius
            d2 = dx*dx + dy*dy
            if d2 > 1:
                continue
            nz = math.sqrt(max(0, 1-d2))
            diffuse = max(0, (dx*light[0] + dy*light[1] + nz*0.82))
            rim = max(0, 1 - math.sqrt(d2))
            shade = 0.34 + 0.72*diffuse
            # Subtle atmospheric rim and a dark lower-right terminator.
            edge = 0.72 + 0.28*min(1, rim*4)
            noise = 1 + 0.035*math.sin(x*0.11 + y*0.07 + seed)
            col = tuple(max(0, min(255, int(c*shade*edge*noise))) for c in base)
            alpha = 255
            pix[x,y] = (*col, alpha)
    draw = ImageDraw.Draw(im, "RGBA")
    # Organic surface bands and craters, clipped to the planet's circular mask.
    mask = Image.new("L", (s,s), 0)
    md = ImageDraw.Draw(mask)
    md.ellipse((cx-radius,cy-radius,cx+radius,cy+radius), fill=255)
    overlay = Image.new("RGBA",(s,s),(0,0,0,0))
    od = ImageDraw.Draw(overlay,"RGBA")
    for i in range(7):
        yy = int(s*(0.20+i*0.095))
        points=[]
        for xx in range(-s//4, s+s//4, max(4,s//24)):
            points.append((xx, yy + int(12*math.sin(xx*0.018+i*1.7))))
        od.line(points, fill=(255,255,255,24) if i%2==0 else (8,12,35,32), width=max(2,s//35))
    for i in range(9):
        x = rng.uniform(cx-radius*0.72,cx+radius*0.72)
        y = rng.uniform(cy-radius*0.72,cy+radius*0.72)
        rr = rng.uniform(s*0.018,s*0.055)
        od.ellipse((x-rr,y-rr,x+rr,y+rr), fill=(8,16,40,48), outline=(255,255,255,72), width=max(1,s//100))
        od.arc((x-rr*0.8,y-rr*0.8,x+rr*0.8,y+rr*0.8),190,330,fill=(255,255,255,95),width=max(1,s//90))
    overlay.putalpha(ImageChops_multiply(overlay.getchannel("A"), mask))
    im = Image.alpha_composite(im, overlay)
    # Soft specular highlight.
    glow = Image.new("RGBA",(s,s),(0,0,0,0))
    gd=ImageDraw.Draw(glow,"RGBA")
    gd.ellipse((cx-radius*0.70,cy-radius*0.83,cx-radius*0.12,cy-radius*0.43),fill=(255,255,255,95))
    glow=glow.filter(ImageFilter.GaussianBlur(max(2,s*0.035)))
    im=Image.alpha_composite(im,glow)
    # Thin edge rim.
    edge_layer=Image.new("RGBA",(s,s),(0,0,0,0))
    ed=ImageDraw.Draw(edge_layer)
    ed.ellipse((cx-radius,cy-radius,cx+radius,cy+radius),outline=(235,245,255,130),width=max(1,s//90))
    im=Image.alpha_composite(im,edge_layer)
    return im.resize((size,size),Image.Resampling.LANCZOS)

def ImageChops_multiply(a,b):
    from PIL import ImageChops
    return ImageChops.multiply(a,b)

for color_name, rgb in planet_colors.items():
    for suffix in ("", "_low", "_lowest"):
        key = f"planet_{color_name}{suffix}.png"
        if key not in regions:
            continue
        x,y,w,h = regions[key]
        sprite = make_planet(w, rgb, sum(ord(c) for c in color_name))
        atlas.paste(sprite, (x,y), sprite)
# Replace tiny connection textures with crisp luminous colored cores.
for color_name, rgb in {k:v for k,v in planet_colors.items() if k != "neutral"}.items():
    for suffix in ("", "_low", "_lowest"):
        key=f"link_{color_name}{suffix}.png"
        if key not in regions:
            continue
        x,y,w,h=regions[key]
        tile=Image.new("RGBA",(w,h),(0,0,0,0))
        td=ImageDraw.Draw(tile)
        cy=(h-1)/2
        for yy in range(h):
            for xx in range(w):
                dist=abs(yy-cy)
                if dist <= max(0.5,h*0.34):
                    strength=max(0.25,1-dist/max(1,h*0.5))
                    td.point((xx,yy),fill=(*[min(255,int(c*(0.72+0.45*strength))) for c in rgb],255))
        atlas.paste(tile,(x,y),tile)

atlas.save(atlas_path, optimize=True)

# Deep violet gameplay backdrop with tiny, restrained stars.
bg_path = assets / "game/background/main.png"
try:
    w,h=Image.open(bg_path).size
except Exception:
    # Some upstream packed PNG assets carry metadata Pillow does not decode;
    # replacing the full background is intentional, so use a safe canvas size.
    w=h=1024
bg=Image.new("RGB",(w,h))
bp=bg.load()
for y in range(h):
    for x in range(w):
        nx=(x-w*0.48)/(w*0.72); ny=(y-h*0.52)/(h*0.72)
        glow=max(0,1-math.sqrt(nx*nx+ny*ny))
        bp[x,y]=(int(13+13*glow),int(9+8*glow),int(34+31*glow))
d=ImageDraw.Draw(bg)
rng=random.Random(260417)
for _ in range(max(90,int(w*h/9000))):
    x=rng.randrange(w); y=rng.randrange(h)
    r=rng.choice([1,1,1,2])
    a=rng.randrange(90,190)
    c=rng.choice([(180,174,255),(210,202,255),(137,155,230)])
    d.ellipse((x-r,y-r,x+r,y+r),fill=c)
bg.save(bg_path,optimize=True)

# Calm ivory-lavender menu backdrop.
menu_path=assets / "menu/def_background.png"
try:
    mw,mh=Image.open(menu_path).size
except Exception:
    mw=mh=1024
menu=Image.new("RGB",(mw,mh))
mp=menu.load()
for y in range(mh):
    t=y/max(1,mh-1)
    for x in range(mw):
        side=max(0,1-abs(x/mw-0.18)*2.1)
        mp[x,y]=(int(247-5*t-2*side),int(246-6*t-3*side),int(252-1*t))
md=ImageDraw.Draw(menu)
md.ellipse((int(mw*.68),int(mh*.08),int(mw*1.08),int(mh*.48)),fill=(240,235,255))
md.ellipse((int(-mw*.18),int(mh*.62),int(mw*.22),int(mh*1.02)),fill=(236,246,255))
menu=menu.filter(ImageFilter.GaussianBlur(max(2,mw//100)))
menu.save(menu_path,optimize=True)

print("Applied violet starfield, detailed planet spheres, vivid links, and soft light menu backdrop.")
PY

echo "Imported original Opacha-mda source and applied the requested visual theme."
