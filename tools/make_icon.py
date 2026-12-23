"""Makes icon.png and the loading picture from raw_gifs/bubu-dudu-hug.gif, with the bears cut out."""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

ROOT, SIZE = Path(__file__).resolve().parent.parent, 1024
hug = Image.open(ROOT / "raw_gifs" / "bubu-dudu-hug.gif").convert("RGB")
white = np.asarray(hug).min(axis=2) > 225
white = np.pad(white, 1, constant_values=True)  # so the outside is one piece, all the way round
areas, _ = ndimage.label(white)
outside = ndimage.binary_dilation(areas == areas[0, 0], iterations=2)[1:-1, 1:-1]  # 2 px takes the pale fringe too
hug.putalpha(Image.fromarray(np.where(outside, 0, 255).astype(np.uint8)))
hug = hug.crop(hug.getbbox())
width = int(SIZE * 0.88)
hug = hug.resize((width, round(hug.height * width / hug.width)), Image.LANCZOS)

icon = Image.new("RGBA", (SIZE, SIZE))
ImageDraw.Draw(icon).rounded_rectangle((0, 0, SIZE - 1, SIZE - 1), int(SIZE * 0.22), fill="#ff9fbe")
icon.alpha_composite(hug, ((SIZE - hug.width) // 2, (SIZE - hug.height) // 2))
icon.resize((256, 256), Image.LANCZOS).save(ROOT / "icon.png")

# The loading picture: the same shape as the screen, see-through so the colour set in project.godot fills any window.
splash = Image.new("RGBA", (1920, 1080))
bears = hug.resize((720, round(hug.height * 720 / hug.width)), Image.LANCZOS)
splash.alpha_composite(bears, ((1920 - bears.width) // 2, (1080 - bears.height) // 2 - 40))
splash.save(ROOT / "assets" / "ui" / "loading.png")
