from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import math

ROOT = Path(__file__).resolve().parent.parent
W, H = 3840, 1646
image = Image.new('RGB', (W, H))
pixels = image.load()
for y in range(H):
    for x in range(W):
        nx, ny = x / W, y / H
        glow = max(0, 1 - math.hypot(nx - .16, ny - .2) / 1.1)
        pixels[x, y] = (
            int(5 + 8 * glow),
            int(25 + 52 * glow + 10 * ny),
            int(29 + 36 * glow + 7 * ny),
        )

icon = Image.open(ROOT / 'AppStore/Icon-512.png').convert('RGBA').resize((930, 930), Image.Resampling.LANCZOS)
mask = Image.new('L', icon.size, 0)
md = ImageDraw.Draw(mask)
md.rounded_rectangle((0, 0, 930, 930), radius=210, fill=255)
glow = Image.new('RGBA', image.size, (0, 0, 0, 0))
gd = ImageDraw.Draw(glow)
gd.rounded_rectangle((260, 300, 1270, 1310), radius=240, fill=(54, 238, 172, 80))
glow = glow.filter(ImageFilter.GaussianBlur(70))
image = Image.alpha_composite(image.convert('RGBA'), glow)
image.paste(icon, (300, 358), mask)

draw = ImageDraw.Draw(image)
font_path = '/System/Library/Fonts/STHeiti Medium.ttc'
title_font = ImageFont.truetype(font_path, 238)
subtitle_font = ImageFont.truetype(font_path, 126)
feature_font = ImageFont.truetype(font_path, 68)
draw.text((1450, 350), '净流 ClearFlow', font=title_font, fill=(225, 255, 239, 255))
draw.text((1460, 720), '让 X 重新清净', font=subtitle_font, fill=(130, 239, 190, 255))
draw.text((1465, 1030), '本地过滤  ·  45 条规则  ·  隐私优先', font=feature_font, fill=(177, 204, 190, 255))
image.convert('RGB').save(ROOT / 'AppStore/Title-3840x1646.png', optimize=True)

search = Image.new('RGB', (1920, 1280), (6, 42, 43))
search_pixels = search.load()
for y in range(1280):
    for x in range(1920):
        glow = max(0, 1 - math.hypot(x / 1920 - .18, y / 1280 - .25) / 1.2)
        search_pixels[x, y] = (int(5 + 8 * glow), int(25 + 52 * glow), int(29 + 36 * glow))
search = search.convert('RGBA')
search_icon = icon.resize((560, 560), Image.Resampling.LANCZOS)
search_mask = Image.new('L', search_icon.size, 0)
ImageDraw.Draw(search_mask).rounded_rectangle((0, 0, 560, 560), radius=126, fill=255)
search.paste(search_icon, (140, 360), search_mask)
sd = ImageDraw.Draw(search)
sd.text((800, 270), '净流 ClearFlow', font=ImageFont.truetype(font_path, 126), fill=(225, 255, 239, 255))
sd.text((805, 505), '让 X 重新清净', font=ImageFont.truetype(font_path, 76), fill=(130, 239, 190, 255))
sd.text((810, 720), '本地过滤 · 45 条规则 · 隐私优先', font=ImageFont.truetype(font_path, 42), fill=(177, 204, 190, 255))
search.convert('RGB').save(ROOT / 'AppStore/Search-1920x1280.png', optimize=True)
print(ROOT / 'AppStore/Title-3840x1646.png')
print(ROOT / 'AppStore/Search-1920x1280.png')
