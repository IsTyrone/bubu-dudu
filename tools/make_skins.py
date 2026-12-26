"""Cuts the outfits out of raw_gifs/ into one strip of 320 px frames each: assets/characters/skin_<name>.png.
Also Dudu on the toilet and Bubu with the toilet paper, for the last level.

    tools\\python\\venv\\Scripts\\python.exe tools\\make_skins.py          (add names to redo only those)

The shop shows these as they are. dress_bears.py takes the clothes from them for the walking bears: run it after this.
"""
import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

from dress_bears import BIG, N, inked
from gifs_to_sprites import FEET_Y, FRAME, ROOT, UP, add_legs, box, cut_out, foot_centre


WHOLE = 0  # instead of a height: keep the place in the picture, so that it fits on another one


def with_legs(image, gif, frame, mirror, below, bottom=1.0, hem=False, wipe=0.0):
    """For a picture that stops at the waist, or has a logo over the feet: cut at `bottom` and add the legs of a standing one."""
    pixels = np.array(image.convert("RGBA"))
    pixels[pixels[..., 3] < 128] = 255
    if pixels[2, 2, :3].max() < 45:  # a black background with a white glow: everything grey, as the bear is only brown, pink and white
        rgb = pixels[..., :3].astype(int)
        pixels[(rgb.max(axis=2) - rgb.min(axis=2) < 14) & (rgb.max(axis=2) < 235)] = 255
    image = Image.fromarray(pixels, "RGBA").crop((0, 0, image.width, round(image.height * bottom)))
    square = Image.new("RGBA", (image.width, image.width), "white")  # add_legs() wants a square, with the waist at the bottom
    square.paste(image, (0, image.width - image.height))
    whole = add_legs(square, gif, frame, mirror, below, wipe)
    if hem:
        row = np.asarray(whole)[197]
        ink = np.nonzero((row[:, 3] > 127) & (row[:, :3].max(axis=1) < 130))[0]
        ImageDraw.Draw(whole).line([(ink[0], 199), (ink[-1], 199)], fill=(74, 32, 28, 255), width=3)
    return whole


def on_white(image):
    """Wukong's thin outline has gaps, so follow the pure white around him instead."""
    big = image.convert("RGB").resize((image.width * UP, image.height * UP), Image.LANCZOS)
    rgb = np.asarray(big)
    regions, _ = ndimage.label(rgb.min(axis=2) > 251)
    edge = np.unique(np.concatenate([regions[0], regions[-1], regions[:, 0], regions[:, -1]]))
    solid = ndimage.binary_opening(~np.isin(regions, edge[edge > 0]), iterations=3)
    parts, count = ndimage.label(solid)
    solid = ndimage.binary_erosion(parts == 1 + np.argmax(ndimage.sum(solid, parts, range(1, count + 1))), iterations=6)
    return Image.fromarray(np.dstack([rgb, ndimage.gaussian_filter(solid * 255.0, 1.0)]).astype(np.uint8), "RGBA")


def empty_paws(frame):
    """Dudu waiting on the toilet: the same picture without the roll of paper."""
    pixels = np.array(frame)
    ys, xs = np.mgrid[0:FRAME, 0:FRAME]
    paws = (((xs - 132) / 22.0) ** 2 + ((ys - 214) / 19.0) ** 2 < 1) & (ys > 203) | ((xs > 180) & (ys > 206) & (ys < 240) & (((xs - 199) / 19.0) ** 2 + ((ys - 220) / 17.0) ** 2 < 1))
    roll = (xs > 131) & (xs < 206) & (ys > 183) & (ys < 249) & ~paws
    roll &= (ys < 241) | (xs < 176) | ((ys < 246) & (xs < 187))  # his knee
    white = (pixels[..., :3].min(axis=2) > 175) & (xs > 120) & (xs < 215) & (ys > 183) & (ys < 249)
    roll |= ndimage.binary_dilation(white, iterations=2) & (pixels[..., :3].min(axis=2) > 125)
    fur = np.median(pixels[160:180, 150:180, :3].reshape(-1, 3), axis=0)
    pixels[roll] = (*fur, 255)
    big = Image.fromarray(pixels, "RGBA").resize((FRAME * 3, FRAME * 3), Image.BICUBIC)
    chin = [(x * 3, (202 + 5 * (1 - ((x - 172) / 46) ** 2)) * 3) for x in range(134, 215, 4)]
    ImageDraw.Draw(big).line(chin, fill=(74, 36, 29, 255), width=11, joint="curve")
    return big.resize((FRAME, FRAME), Image.LANCZOS)


def white_paper(image):
    """Bubu's roll is yellow, but the one Dudu holds is white."""
    pixels = np.array(cut_out(image))
    r, g, b = (pixels[..., i].astype(int) for i in range(3))
    yellow = (g - b > 22) & (g > 0.8 * r)
    pixels[..., :3][yellow] = pixels[..., :3].max(axis=2)[yellow][:, None]
    return Image.fromarray(pixels, "RGBA")


def laid_down(image):
    """Dudu is drawn at a slant. Turned like this, his head, back and legs are all on the ground."""
    return cut_out(image).rotate(15, Image.BICUBIC, expand=True)


def with_wings(image):
    """The bee's own wings have no outline and fall apart, so it gets new ones."""
    flap = image.info["flap"]
    bee = cut_out(image)
    pixels = np.array(bee)
    left, top, right, bottom = box(bee)
    row = lambda share: round(top + (bottom - top) * share)
    body = np.nonzero(pixels[row(0.82), :, 3] > 127)[0][-1]  # his back, measured below the wings
    pixels[row(0.6):row(0.78), body + 6:, 3] = 0
    scraps = pixels[row(0.5):row(0.6), body - 40:, 3]
    scraps[~ndimage.binary_opening(scraps > 127, iterations=14)] = 0
    whole = Image.new("RGBA", bee.size, (74, 32, 28, 0))
    for angle, length in ((-34 + flap, 128), (16 + flap / 2, 100)):  # behind the body
        wing = Image.new("RGBA", bee.size, (74, 32, 28, 0))
        x, y = body - 22, row(0.68)
        ImageDraw.Draw(wing).ellipse((x, y - 34, x + length, y + 34), fill=(178, 238, 255, 255), outline=(74, 32, 28, 255), width=9)
        whole.alpha_composite(wing.rotate(-angle, Image.BICUBIC, center=(x, y)))
    whole.alpha_composite(Image.fromarray(pixels, "RGBA"))
    return whole


def without_caption(image):
    """The caption on Dudu's toilet runs over his foot: leave it out and finish the foot. The toilet is drawn by make_world_art.gd."""
    pixels = np.array(image)
    pixels[pixels[..., 3] < 128] = 255
    fur = tuple(int(v) for v in pixels[50, 100, :3])
    calm = tuple(pixels[174, 100, :3]) == fur or abs(int(pixels[173, 98, 0]) - fur[0]) < 25  # his foot is a bit lower then
    pixels[171:] = 255
    big = Image.fromarray(pixels, "RGBA").resize((image.width * 8, image.height * 8), Image.LANCZOS)
    foot = [(92, 166), (93, 171), (97, 175.5), (101.5, 177), (106, 175.5), (110, 171.5), (113, 169)] if calm else [
        (94, 166), (95.5, 169.5), (99, 172.5), (104, 173.5), (109, 172.5), (112, 169), (113.5, 166)]
    foot = [(x * 8, y * 8) for x, y in foot]
    draw = ImageDraw.Draw(big)
    draw.polygon(foot, fill=fur + (255,))
    draw.line(foot, fill=(74, 32, 28, 255), width=20, joint="curve")
    return big.resize(image.size, Image.LANCZOS)


# name: (gif, frames, height in px, mirror so they face right, how to prepare it, how to cut it out)
SKINS = {
    "skin_office": ("office_dudu", [0, 1, 2, 3], 268, False, None, cut_out),
    "skin_formal": ("formal_dudu", [0, 1, 2, 3], 268, False, None, cut_out),
    "skin_lunar_dudu": ("lunar_new_year_dudu", [0, 1, 3, 5, 6, 8, 10, 12], 268, False,
                        lambda i: with_legs(i, "dudu2.gif", 0, True, 0.86, hem=True), cut_out),
    "skin_bunny": ("bunnie_onesie_dudu", [0, 1], 288, True, None, cut_out),
    "skin_piggy": ("green_piggy_dudu", [0, 1, 2, 3], 275, False, None, cut_out),
    "skin_bee": ("bee_dudu", [4, 8, 16], 288, True, None, with_wings),
    "skin_doll": ("doll_bubu", [0, 1, 2, 3], 245, False, None, cut_out),
    "skin_lunar_bubu": ("lunar_new_year_bubu", [0, 2, 4, 6, 8, 9], 245, False,
                        lambda i: with_legs(i, "bubu3.gif", 27, False, 0.88, 0.8, True), cut_out),
    "skin_bow": ("bow_tie_bubu", list(range(0, 16, 2)), 270, False,
                 lambda i: with_legs(i, "bubu3.gif", 27, False, 0.8, 0.95, wipe=0.885), cut_out),
    "skin_wukong": ("wukong_bubu", [0, 2, 4, 6, 8, 10, 16, 18, 20, 22, 24, 26], 285, True, None, on_white),
    "skin_tiger": ("lion_onesie_bubu", list(range(0, 18, 2)), 235, False, None, cut_out),
    "skin_dino": ("barny_onesie_bubu", [12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 0, 3], 270, False, None, cut_out),
    "dudu_poop": ("dudu_pooping", list(range(16)), WHOLE, False, without_caption, cut_out),
    "bubu_kiss": ("bubu-kiss-dudu-kiss-kiss", [0, 1, 2, 4, 5], 250, False, None, laid_down),
    "bubu_paper": ("bubu_throw_toiletry", [0, 1, 2, 3], 245, False, None, white_paper),
}


def make(name):
    gif, numbers, height, mirror, prepare, cut = SKINS[name]
    image, cuts = Image.open(ROOT / "raw_gifs" / f"{gif}.gif"), []
    for number in numbers:
        image.seek(number)
        frame = image.convert("RGBA")
        frame.info["flap"] = 22 * (-1) ** len(cuts)
        cuts.append(cut(prepare(frame) if prepare else frame))
        if mirror:
            cuts[-1] = cuts[-1].transpose(Image.FLIP_LEFT_RIGHT)
    # One size and one place for the whole strip, so it moves the way the artist drew it.
    boxes = [box(c) for c in cuts]
    scale = height / np.median([b[3] - b[1] for b in boxes])
    foot, bottom = float(np.median([foot_centre(c) for c in cuts])), max(b[3] for b in boxes)
    if height == WHOLE:
        scale, foot, bottom = FRAME / cuts[0].height, cuts[0].width / 2, cuts[0].height * FEET_Y / FRAME
    strip, note = Image.new("RGBA", (FRAME * len(cuts), FRAME)), ""
    for i, c in enumerate(cuts):
        m = (1 / scale / 2, 0, foot - FRAME / 2 / scale, 0, 1 / scale / 2, bottom - FEET_Y / scale)
        frame = c.convert("RGBa").transform((FRAME * 2, FRAME * 2), Image.AFFINE, m, Image.BILINEAR)
        frame = frame.resize((FRAME, FRAME), Image.LANCZOS).convert("RGBA")
        if name == "skin_wukong":  # no white around and between the strings above her head
            pixels = np.array(frame)
            pixels[:66][pixels[:66, :, :3].min(axis=2) > 205] = 0
            frame = Image.fromarray(pixels, "RGBA")
        if name == "bubu_kiss":  # the same lines as the outfits
            ys, xs = np.mgrid[0:N, 0:N] / BIG
            faces = ((xs - 168) / 50) ** 2 + ((ys - 165) / 45) ** 2 < 1
            frame = inked(frame.convert("RGBa").resize((N, N), Image.BICUBIC).convert("RGBA"), faces).resize((FRAME, FRAME), Image.LANCZOS)
        b = box(frame)
        if b[0] < 1 or b[1] < 1 or b[2] > FRAME - 1 or b[3] > FRAME - 1:
            note = f"  touches the edge {b}"
        strip.paste(frame, (i * FRAME, 0))
    if name == "dudu_poop":  # one more picture at the end
        longer = Image.new("RGBA", (strip.width + FRAME, FRAME))
        longer.paste(strip)
        longer.paste(empty_paws(strip.crop((0, 0, FRAME, FRAME))), (strip.width, 0))
        strip = longer
    strip.save(ROOT / "assets" / "characters" / f"{name}.png")
    return f"{name}: {len(cuts)} frames{note}"


if __name__ == "__main__":
    with ProcessPoolExecutor(6) as pool:
        print(*pool.map(make, sys.argv[1:] or SKINS), sep="\n")
