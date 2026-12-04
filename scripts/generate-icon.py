from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter
import json
import math

ROOT = Path(__file__).resolve().parent.parent
SIZE = 1024
SCALE = 3
W = SIZE * SCALE


def sc(value):
    if isinstance(value, tuple):
        return tuple(int(v * SCALE) for v in value)
    return int(value * SCALE)


def cubic(points, steps=80):
    p0, p1, p2, p3 = points
    result = []
    for i in range(steps + 1):
        t = i / steps
        u = 1 - t
        result.append((
            u**3 * p0[0] + 3 * u*u*t * p1[0] + 3*u*t*t * p2[0] + t**3 * p3[0],
            u**3 * p0[1] + 3 * u*u*t * p1[1] + 3*u*t*t * p2[1] + t**3 * p3[1],
        ))
    return result


def path(draw, segments, color, width):
    points = []
    for segment in segments:
        points.extend(cubic(segment) if len(points) else cubic(segment))
    draw.line([sc(p) for p in points], fill=color, width=sc(width), joint='curve')
    radius = sc(width / 2)
    for x, y in (points[0], points[-1]):
        cx, cy = sc((x, y))
        draw.ellipse((cx-radius, cy-radius, cx+radius, cy+radius), fill=color)


image = Image.new('RGB', (W, W))
pixels = image.load()
for y in range(W):
    for x in range(W):
        nx, ny = x / W, y / W
        glow = max(0, 1 - math.hypot(nx - .72, ny - .22) / .9)
        lower = max(0, 1 - math.hypot(nx - .1, ny - .95) / .8)
        pixels[x, y] = (
            int(5 + 5 * glow + 2 * lower),
            int(25 + 36 * glow + 22 * lower + 8 * ny),
            int(29 + 27 * glow + 22 * lower + 5 * ny),
        )

halo = Image.new('RGBA', (W, W), (0, 0, 0, 0))
halo_draw = ImageDraw.Draw(halo)
halo_draw.ellipse(sc((272, 272, 752, 752)), outline=(63, 239, 177, 95), width=sc(54))
halo = halo.filter(ImageFilter.GaussianBlur(sc(42)))
image = Image.alpha_composite(image.convert('RGBA'), halo)

ambient = Image.new('RGBA', (W, W), (0, 0, 0, 0))
ad = ImageDraw.Draw(ambient)
ad.ellipse(sc((302, 302, 722, 722)), fill=(8, 38, 39, 185), outline=(116, 255, 205, 55), width=sc(2))
ad.ellipse(sc((326, 326, 698, 698)), outline=(179, 255, 224, 24), width=sc(2))
image = Image.alpha_composite(image, ambient)

particles = Image.new('RGBA', (W, W), (0, 0, 0, 0))
pd = ImageDraw.Draw(particles)
for x, y, r, alpha in [
    (230, 274, 10, 105), (292, 238, 6, 80), (333, 302, 8, 100),
    (192, 710, 8, 80), (268, 764, 11, 95), (336, 714, 6, 90),
    (744, 270, 7, 60), (798, 316, 5, 70), (774, 728, 8, 65),
]:
    pd.ellipse(sc((x-r, y-r, x+r, y+r)), fill=(143, 173, 164, alpha))
for x, y, r in [(250, 332, 7), (318, 262, 5), (246, 686, 6), (316, 748, 5)]:
    pd.rounded_rectangle(sc((x-r, y-r, x+r, y+r)), radius=sc(3), fill=(91, 127, 117, 100))
image = Image.alpha_composite(image, particles)

streams = Image.new('RGBA', (W, W), (0, 0, 0, 0))
sd = ImageDraw.Draw(streams)
path(sd, [((178, 382), (300, 382), (348, 384), (407, 424)), ((407, 424), (478, 476), (548, 476), (619, 424)), ((619, 424), (688, 374), (746, 382), (846, 382))], (139, 237, 197, 205), 25)
path(sd, [((178, 642), (300, 642), (348, 640), (407, 600)), ((407, 600), (478, 548), (548, 548), (619, 600)), ((619, 600), (688, 650), (746, 642), (846, 642))], (99, 213, 169, 190), 25)
path(sd, [((158, 512), (324, 512), (385, 512), (437, 512)), ((437, 512), (486, 512), (538, 512), (587, 512)), ((587, 512), (646, 512), (704, 512), (866, 512))], (222, 255, 239, 255), 34)
image = Image.alpha_composite(image, streams)

ring = Image.new('RGBA', (W, W), (0, 0, 0, 0))
rd = ImageDraw.Draw(ring)
rd.arc(sc((298, 298, 726, 726)), start=112, end=332, fill=(82, 239, 178, 255), width=sc(13))
rd.arc(sc((298, 298, 726, 726)), start=332, end=472, fill=(181, 255, 220, 245), width=sc(13))
rd.arc(sc((311, 311, 713, 713)), start=196, end=292, fill=(228, 255, 241, 110), width=sc(3))
rd.ellipse(sc((646, 346, 674, 374)), fill=(217, 255, 235, 255))
image = Image.alpha_composite(image, ring)

sheen = Image.new('RGBA', (W, W), (0, 0, 0, 0))
shd = ImageDraw.Draw(sheen)
shd.ellipse(sc((-160, -420, 1160, 480)), fill=(255, 255, 255, 9))
image = Image.alpha_composite(image, sheen)
image = image.crop((96 * SCALE, 160 * SCALE, 928 * SCALE, 864 * SCALE))
image = image.convert('RGB').resize((SIZE, SIZE), Image.Resampling.LANCZOS)

app_icon = ROOT / 'KeepXClean/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png'
image.save(app_icon, optimize=True)
mac_icon_dir = ROOT / 'MacApp/Resources/Assets.xcassets/AppIcon.appiconset'
mac_icon_dir.mkdir(parents=True, exist_ok=True)
mac_images = []
for size in (16, 32, 128, 256, 512):
    for scale in (1, 2):
        pixels = size * scale
        filename = f'AppIcon-{pixels}.png'
        image.resize((pixels, pixels), Image.Resampling.LANCZOS).save(mac_icon_dir / filename, optimize=True)
        mac_images.append({'filename': filename, 'idiom': 'mac', 'scale': f'{scale}x', 'size': f'{size}x{size}'})
(mac_icon_dir / 'Contents.json').write_text(json.dumps({'images': mac_images, 'info': {'author': 'xcode', 'version': 1}}, indent=2) + '\n')
(ROOT / 'MacApp/Resources/Assets.xcassets/Contents.json').write_text(json.dumps({'info': {'author': 'xcode', 'version': 1}}, indent=2) + '\n')
for size in (48, 96, 128, 256):
    image.resize((size, size), Image.Resampling.LANCZOS).save(
        ROOT / f'SafariExtension/Resources/icon-{size}.png', optimize=True
    )
image.resize((512, 512), Image.Resampling.LANCZOS).save(ROOT / 'AppStore/Icon-512.png', optimize=True)
print(f'Generated original icon: {app_icon}')
