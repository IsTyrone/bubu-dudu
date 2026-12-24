"""Cuts the Christmas art out of raw_gifs/both_xmas_v.gif: the piggyback picture for the main menu, and the Santa hat.
Also finds the ears in every frame of Bubu and Dudu, so the game can put the hat on them (assets/characters/hat_spots.json).

    tools\\python\\venv\\Scripts\\python.exe tools\\make_christmas.py

Run it again after changing the sprites of either bear.
"""
import json

import numpy as np
from PIL import Image, ImageSequence
from scipy import ndimage

from gifs_to_sprites import FRAME, ROOT, UP, box, cut_out

ART = ROOT / "assets" / "characters"
EARS = np.array([[198, 111], [356, 125]])  # Bubu's ears in the GIF
HAT_PARTS = [(323, 85), (283, 94), (396, 78)]  # a point in the red, the white band and the bobble


def find_ears(frame):
    """The two highest dark blobs, left one first. Outlines are too thin to survive the erosion."""
    rgb = np.asarray(frame).astype(float)
    dark = (rgb[..., 3] > 127) & (rgb[..., :3].max(axis=2) < 125)
    core = ndimage.binary_erosion(dark, iterations=3)
    parts, count = ndimage.label(ndimage.binary_dilation(core, iterations=3))
    blobs = []
    for i, where in enumerate(ndimage.find_objects(parts), 1):
        if (parts[where] == i).sum() > 90:
            y, x = ndimage.center_of_mass(parts == i)
            blobs.append((x, y))
    return sorted(sorted(blobs, key=lambda b: b[1])[:2])


def main():
    gif = Image.open(ROOT / "raw_gifs" / "both_xmas_v.gif")
    cuts = [cut_out(f.convert("RGBA")) for f in ImageSequence.Iterator(gif)]

    boxes = np.array([box(c) for c in cuts])
    left, top, right, bottom = *(boxes[:, :2].min(axis=0) - 8), *(boxes[:, 2:].max(axis=0) + 8)
    size = 640, round(640 * (bottom - top) / (right - left))
    ride = Image.new("RGBA", (size[0] * len(cuts), size[1]))
    for i, cut in enumerate(cuts):
        small = cut.convert("RGBa").crop((left, top, right, bottom)).resize(size, Image.LANCZOS).convert("RGBA")
        ride.paste(small.transpose(Image.FLIP_LEFT_RIGHT), (i * size[0], 0))
    ride.save(ART / "christmas_ride.png")

    # The hat is its three light parts plus the outline around them. The ear in front of it leaves a gap for the bear's own ear.
    pixels = np.asarray(cuts[0]).copy()
    light = pixels[..., :3] @ np.array([0.299, 0.587, 0.114])
    parts, _ = ndimage.label((light > 100) & (pixels[..., 3] > 127))
    seeds = [parts[y * UP, x * UP] for x, y in HAT_PARTS]
    assert all(seeds), "a point in HAT_PARTS is on an outline"
    hat = np.isin(parts, seeds)
    hat = ndimage.binary_dilation(hat, iterations=4 * UP) & ((light <= 100) | hat)
    pixels[..., 3] = np.minimum(pixels[..., 3], ndimage.gaussian_filter(hat * 255.0, 1.5))
    middle = EARS.mean(axis=0) * UP
    # Centred between the ears, facing right like the bears, and drawn so that the ears are 100 px apart at half size.
    span = np.linalg.norm(EARS[1] - EARS[0]) * UP
    reach = span * 0.8
    square = Image.fromarray(pixels, "RGBA").convert("RGBa").rotate(
        np.degrees(np.arctan2(*(EARS[1] - EARS[0])[::-1])), Image.BICUBIC, center=tuple(middle))
    square = square.crop([round(v) for v in (middle[0] - reach, middle[1] - reach, middle[0] + reach, middle[1] + reach)])
    square.resize((320, 320), Image.LANCZOS).convert("RGBA").transpose(Image.FLIP_LEFT_RIGHT).save(ART / "christmas_hat.png")

    # For every frame: x and y between the ears from the middle of the frame, tilt in degrees, and size of the hat.
    spots = {}
    for who in ("bubu", "dudu"):
        spots[who] = {}
        for path in sorted(ART.glob(f"{who}_*.png")):
            strip, found = Image.open(path).convert("RGBA"), []
            for x in range(0, strip.width, FRAME):
                (ax, ay), (bx, by) = find_ears(strip.crop((x, 0, x + FRAME, FRAME)))
                size = np.hypot(bx - ax, by - ay) / 200  # the ears are 200 px apart in the hat's picture
                found.append([round(float(v), 3) for v in ((ax + bx - FRAME) / 2, (ay + by - FRAME) / 2, np.degrees(np.arctan2(by - ay, bx - ax)), size)])
            spots[who][path.stem.split("_")[1]] = found
            print(path.stem, len(found), "frames")
    (ART / "hat_spots.json").write_text(json.dumps(spots))


main()
