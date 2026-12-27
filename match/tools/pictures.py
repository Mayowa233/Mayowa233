"""Makes the small test pictures from the app's own item photos: a listing photo of each on white, and a still of a video where it lies tilted on a table in another light."""
import os, random
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__)); PHOTOS, OUT = HERE + '/../../assets/img/', HERE + '/../tests/pictures/'
random.seed(4)
def fit(im, most): s = most / max(im.size); return im.resize((round(im.width * s), round(im.height * s)), Image.LANCZOS)
def table(w, h, wood):
    im = Image.new('RGB', (w, h), wood); d = ImageDraw.Draw(im)
    for y in range(0, h, 3):
        k = random.randint(-9, 9); d.line([(0, y), (w, y + random.randint(-12, 12))], fill=tuple(max(0, min(255, c + k)) for c in wood), width=4)
    d.rectangle([0, 0, w, h // 5], fill=(196, 190, 178)); return im.filter(ImageFilter.GaussianBlur(1.2))
for n, (name, wood) in enumerate({'runner': (150, 112, 78), 'backpack': (118, 122, 128), 'brown-purse': (176, 160, 140), 'pink-purse': (120, 92, 70), 'headphones': (188, 176, 160), 'game-controller': (140, 104, 74), 'sunglasses': (170, 172, 166), 'hood-k': (182, 150, 120)}.items()):
    it = Image.open(f'{PHOTOS}{name}.webp').convert('RGBA')
    a = fit(it, 400); im = Image.new('RGB', (480, 480), 'white'); im.paste(a, ((480 - a.width) // 2, (480 - a.height) // 2), a); im.save(f'{OUT}{name}.jpg', quality=82)
    b = fit(it, 330).rotate(random.choice([-1, 1]) * random.randint(9, 18), expand=True, resample=Image.BICUBIC)
    im = table(432, 768, wood); shade = Image.new('RGBA', b.size, (0, 0, 0, 0)); shade.putalpha(b.getchannel('A').point(lambda x: x * 90 // 255))
    x, y = (432 - b.width) // 2 + random.randint(-20, 20), 380 - b.height // 2 + random.randint(-30, 30)
    im.paste(shade, (x + 8, y + 12), shade); im.paste(b, (x, y), b)
    im = ImageEnhance.Brightness(im).enhance([.82, 1.08][n % 2]); im = ImageEnhance.Color(im).enhance([.85, 1.1][n % 2]); im.filter(ImageFilter.GaussianBlur(.6)).save(f'{OUT}{name}-video.jpg', quality=70)
# Photos that are cropped tight around the item: a wide one and a tall one.
for name in ('runner', 'backpack'):
    it = fit(Image.open(f'{PHOTOS}{name}.webp').convert('RGBA').rotate(0 if name == 'runner' else 24, expand=True), 440); it = it.crop(it.getbbox())
    if name == 'backpack': it = it.crop((it.width // 5, 0, it.width - it.width // 5, it.height))
    im = Image.new('RGB', it.size, 'white'); im.paste(it, (0, 0), it); im.save(f'{OUT}{name}-tight.jpg', quality=82)
