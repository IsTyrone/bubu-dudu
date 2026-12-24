"""Cuts Bubu, Dudu, Kuku and Febri out of raw_gifs/ and writes 320x320-per-frame strips to assets/characters/.

    tools\\python\\venv\\Scripts\\python.exe tools\\gifs_to_sprites.py

Add a name to redo only that character, for example: tools\\gifs_to_sprites.py kuku
Then run tools/update_frames.gd (see the top of that file) to load the strips into Godot.
To use a new GIF, add or change a line in ANIMATIONS.
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageSequence
from scipy import ndimage

ROOT = Path(__file__).resolve().parent.parent
FRAME, FEET_Y = 320, 302  # feet stand 18 px above the bottom edge
UP = 4  # cut out at 4x size so the edges come out smooth
HEIGHT = {"bubu": 245, "dudu": 268, "kuku": 240, "febri": 236}  # standing height in px; Dudu is the bigger bear

# gif: (character's standing height in the gif is measured on this frame, mirror so they face right)
SOURCES = {
    "bubu3.gif": (27, False), "bubu.gif": (0, True), "dudu2.gif": (0, True),
    "bubu_walk.gif": (0, False), "bubu_run.gif": (2, False), "bubu_cry.gif": (0, False), "bubu_fight.gif": (10, False),
    "dudu_walk.gif": (14, False), "dudu_run.gif": (5, False), "dudu_cry.gif": (0, True), "dudu fight.gif": (10, False),
    "kuku.gif": (32, False), "kuku_walk.gif": (25, False), "febri.gif": (80, True), "febri_fart.gif": (5, True),
}
SITTING = {"febri_fart.gif": 185, "bubu_cry.gif": 228, "dudu_cry.gif": 272}  # height in px when it isn't a plain standing pose
# These already move correctly inside their own picture, so keep every frame where the artist put it.
STEADY = {"bubu_walk.gif", "bubu_run.gif", "bubu_cry.gif", "dudu_run.gif", "dudu_cry.gif"}
GLIDING = {"dudu_walk.gif", "febri.gif", "febri_fart.gif", "kuku_walk.gif"}  # drifts across the picture: centre every frame on the body



def pose(gif, frame, tilt=0.0, lift=0.0, sx=1.0, sy=1.0):
    return dict(gif=gif, frame=frame, tilt=tilt, lift=lift, sx=sx, sy=sy)


def waddle(gif, frames):
    """No running GIF yet: rock side to side and hop, twice per loop, using the real frames."""
    out = []
    for i, f in enumerate(frames):
        t = 2 * np.pi * i / len(frames)
        hop = abs(np.sin(t))
        out.append(pose(gif, f, tilt=5 + 7 * np.cos(t), lift=16 * hop, sx=1.02 - 0.04 * hop, sy=0.97 + 0.05 * hop))
    return out


ANIMATIONS = {
    "bubu_idle": [pose("bubu3.gif", f) for f in range(19, 39, 2)],
    "bubu_walk": [pose("bubu_walk.gif", f) for f in range(8)],
    "bubu_run": [pose("bubu_run.gif", f) for f in range(9)],
    "bubu_jump": [pose("bubu.gif", 0, tilt=4, sx=0.97, sy=1.03)],
    "bubu_fall": [pose("bubu.gif", 2), pose("bubu.gif", 8)],
    "bubu_fight": [pose("bubu_fight.gif", f) for f in range(11, 17)],  # the two punches
    "bubu_hurt": [pose("bubu_cry.gif", f) for f in range(4)],  # shown when Bubu falls in a pit
    "dudu_idle": [pose("dudu2.gif", f) for f in range(10)],
    # Dudu moonwalks in this part of the GIF, so it runs in reverse. Frames 12 and 13 are cropped by the artist.
    "dudu_walk": [pose("dudu_walk.gif", f) for f in (16, 18, 14, 16, 15, 14)],
    "dudu_run": [pose("dudu_run.gif", f) for f in range(12)],
    "dudu_jump": [pose("dudu2.gif", 0, tilt=4, sx=0.96, sy=1.04)],
    "dudu_fall": [pose("dudu2.gif", 3, sx=0.98, sy=1.02), pose("dudu2.gif", 3, tilt=2)],
    # Two step cycles, blinking (27, 28) only in the second. He is partly off screen outside frames 24-29.
    "kuku_walk": [pose("kuku_walk.gif", f) for f in (25, 25, 26, 25, 25, 29, 25, 25, 26, 27, 28, 29)],
    "febri_walk": [pose("febri.gif", f) for f in range(80, 90)],
    # The body never moves in this GIF, so squeeze and release it. The gas is particles, in scenes/febri.tscn.
    "febri_fart": [pose("febri_fart.gif", 5, sx=x, sy=y) for x, y in ((1.05, 0.94), (1.08, 0.9), (0.95, 1.07), (0.98, 1.03), (1.02, 0.98), (1, 1))],
    "kuku_punch": [pose("kuku.gif", f) for f in (16, 17, 18)],
    "dudu_fight": [pose("dudu fight.gif", f) for f in range(11, 17)],  # the two punches
    "dudu_hurt": [pose("dudu_cry.gif", f, lift=-10) for f in range(3)],  # lowered so the puddle lies on the ground
}

# Double-size pictures for the main menu, in two rows of five so they stay small enough for phones.
BIG = {"menu_bubu": ANIMATIONS["bubu_idle"], "menu_dudu": ANIMATIONS["dudu_idle"]}


def remove_scenery(image):
    """Finds Kuku by his colours, then draws a fresh outline around them, because the room is as dark as his own outline."""
    pad = 12  # his fist touches the edge of the picture
    rgb = np.pad(np.asarray(image.convert("RGB")).astype(float), ((pad, pad), (pad, pad), (0, 0)))
    red, green, blue = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    hair_or_skin = (green > 85) & (np.minimum(red, green) - blue > 40)
    belt = (green - red > 15) & (green > 60)
    suit = rgb.min(axis=2) > 222
    cheek = (red > 215) & (red - blue > 90)
    parts, count = ndimage.label(hair_or_skin | belt | suit | cheek)
    sizes = ndimage.sum(parts > 0, parts, range(count + 1))
    colours = (sizes >= 25)[parts]
    # Grow until parts split by an inner outline join up, keep the biggest group, then shrink back to the outline's width.
    groups, count = ndimage.label(ndimage.binary_dilation(colours, ndimage.generate_binary_structure(2, 2), iterations=5))
    body = groups == 1 + np.argmax(ndimage.sum(groups > 0, groups, range(1, count + 1)))
    body = ndimage.binary_erosion(ndimage.binary_fill_holes(body), ndimage.generate_binary_structure(2, 2), iterations=2)
    rim = body & ~ndimage.binary_erosion(body, iterations=3) & ~colours
    rgb[rim] = (48, 26, 20)
    return Image.fromarray(np.dstack([rgb, body * 255]).astype(np.uint8), "RGBA")


def remove_street(image, black=100, pigtails=()):
    """Febri's black outline is unbroken and a white sticker border keeps it apart from the street: follow it from the body."""
    rgb = np.asarray(image.convert("RGB")).astype(float)
    parts, count = ndimage.label(rgb.min(axis=2) > 205)
    body = parts == 1 + np.argmax(ndimage.sum(parts > 0, parts, range(1, count + 1)))
    ink = rgb.max(axis=2) < black
    ribbon = (rgb[..., 0] > 100) & (rgb[..., 0] - rgb[..., 1:].max(axis=2) > 30)
    groups, _ = ndimage.label(ink | ribbon | ndimage.binary_dilation(body, iterations=2))
    solid = ndimage.binary_fill_holes(groups == groups[body][0])
    solid = ndimage.binary_opening(solid, iterations=1)
    if pigtails:  # the scenery shines through the outline and ribbons: paint the edge again and add the pigtails by position
        solid = ndimage.binary_dilation(solid)
        for left, top, right, bottom in pigtails:
            spot = np.zeros_like(solid)
            spot[top:bottom, left:right] = True
            hair = spot & ((rgb.max(axis=2) < 75) | ribbon)
            solid |= hair | (spot & ndimage.binary_closing(solid | hair, iterations=3))
        rgb[solid & ~ndimage.binary_erosion(solid, iterations=3) & ~ribbon] = (38, 26, 24)
    dark = rgb.max(axis=2) < 150
    rgb[dark, 0] = np.maximum(rgb[dark, 0], rgb[dark, 2] + 12)  # cut_out() looks for a brownish outline
    return Image.fromarray(np.dstack([rgb, solid * 255]).astype(np.uint8), "RGBA")


def crop_to_path(image):
    """Leaves out the black bars and the fence, at half size because this GIF is very large."""
    return image.crop((0, 312, 500, 964)).resize((250, 326), Image.LANCZOS)


def add_legs(image, gif, frame, mirror, below, wipe=0.0):
    """The fight GIFs stop at the waist: continue them with the legs of a standing picture, scaled to the same body width.
    `below` is where to cut that picture, as a share of its height. Paws reaching down to `wipe` are painted over."""
    image = image.resize((200, 200), Image.LANCZOS)
    standing = Image.open(ROOT / "raw_gifs" / gif)
    standing.seek(frame)
    legs = cut_out(standing.convert("RGBA"))
    if mirror:
        legs = legs.transpose(Image.FLIP_LEFT_RIGHT)
    legs = legs.crop(box(legs))
    if wipe:
        pixels = np.array(legs)
        solid = pixels[..., 3] > 127
        belly = ndimage.binary_erosion(solid, iterations=round(legs.width * 0.028))
        belly[round(legs.height * wipe):] = False
        pixels[belly, :3] = np.median(pixels[solid & (pixels[..., :3].min(axis=2) > 200), :3], axis=0)
        legs = Image.fromarray(pixels, "RGBA")
    legs = legs.crop((0, round(legs.height * below), legs.width, legs.height))
    pixels = np.asarray(image)
    ink = np.nonzero((pixels[-2, :, 3] > 127) & (pixels[-2, :, :3].max(axis=1) < 130))[0]
    waist = np.nonzero(np.asarray(legs)[2, :, 3] > 127)[0]
    scale = (ink[-1] - ink[0] + 1) / (waist[-1] - waist[0] + 1)
    legs = legs.resize((round(legs.width * scale), round(legs.height * scale)), Image.LANCZOS)
    whole = Image.new("RGBA", (image.width, image.height + legs.height + 8))
    whole.paste(image, (0, 0))
    whole.alpha_composite(legs, (round(ink[0] - waist[0] * scale), image.height - 1))
    return whole


SCENERY = {"dudu fight.gif": lambda image: add_legs(image, "dudu2.gif", 0, True, 0.77),
           "bubu_fight.gif": lambda image: add_legs(image, "bubu3.gif", 27, False, 0.8, wipe=0.885),
           "kuku.gif": remove_scenery, "kuku_walk.gif": crop_to_path, "febri.gif": remove_street,
           "febri_fart.gif": lambda image: remove_street(image, 60, [(176, 14, 203, 40), (240, 96, 270, 130)])}  # these need preparing first


def cut_out(image, tears=False):
    """Everything reachable from the border without crossing the brown outline is background."""
    white = Image.new("RGBA", image.size, "white")
    white.alpha_composite(image)
    big = white.convert("RGB").resize((image.width * UP, image.height * UP), Image.LANCZOS)
    rgb = np.asarray(big).astype(float)
    light = rgb @ [0.299, 0.587, 0.114]
    line = (light < 135) & (rgb[..., 0] > rgb[..., 2] + 6)
    if tears:  # blue counts as part of the character
        blue = rgb[..., 2] - rgb[..., 0] > 30
        line |= blue
    line = ndimage.binary_closing(np.pad(line, 8), iterations=2)[8:-8, 8:-8]
    regions, _ = ndimage.label(~line)
    edge = np.unique(np.concatenate([regions[0], regions[-1], regions[:, 0], regions[:, -1]]))
    solid = ~np.isin(regions, edge[edge > 0])
    solid = ndimage.binary_opening(solid, iterations=3)
    parts, count = ndimage.label(solid)
    if not count:
        raise ValueError("no closed outline found")
    # Keep the character: the biggest part that reaches up above the middle of the picture.
    tops = [s[0].start for s in ndimage.find_objects(parts)]
    sizes = ndimage.sum(solid, parts, range(1, count + 1))
    best = max(range(count), key=lambda i: sizes[i] if tops[i] < big.height / 2 else 0)
    solid = np.isin(parts, [i + 1 for i in range(count) if i == best or (tears and blue[parts == i + 1].mean() > 0.5)])

    # Recolour the outermost rim as outline so no background colour bleeds in.
    brown = np.median(rgb[line & solid & (rgb[..., 0] > rgb[..., 2])], axis=0)
    rim = solid & ~ndimage.binary_erosion(solid, iterations=UP)
    recolour = rim & (light > 90)
    if tears:
        recolour &= ~ndimage.binary_dilation(blue, iterations=UP)
    rgb[recolour] = brown
    # Even out the whites: each GIF has its own tint.
    fur = rgb[solid & (light > 215)]
    if len(fur) > 0.3 * solid.sum() and np.median(fur, axis=0).min() > 200:  # not for yellow hair
        inside = solid & ~rim
        rgb[inside] = np.clip(rgb[inside] * (np.array([255, 253, 250]) / np.median(fur, axis=0)), 0, 255)
    alpha = ndimage.gaussian_filter(solid.astype(float), 1.0) * 255
    rgb[~solid] = brown
    return Image.fromarray(np.dstack([rgb, alpha]).round().astype(np.uint8), "RGBA")


def box(image):
    return image.getchannel("A").point(lambda a: 255 * (a > 127)).getbbox()


def foot_centre(cut):
    """Centre on the feet, not the head, so the body does not jitter."""
    _, top, _, bottom = box(cut)
    feet = box(cut.crop((0, bottom - int((bottom - top) * 0.12), cut.width, bottom)))
    return (feet[0] + feet[2]) / 2


def main():
    frames, scale, cache, steady = {}, {}, {}, {}
    only = tuple(sys.argv[1:]) or ("",)
    for gif, (ref, _) in SOURCES.items():
        if not gif.startswith(only):
            continue
        frames[gif] = [f.convert("RGBA") for f in ImageSequence.Iterator(Image.open(ROOT / "raw_gifs" / gif))]
        if gif in SCENERY:
            frames[gif] = [SCENERY[gif](f) for f in frames[gif]]
        tears = "cry" in gif
        _, top, _, bottom = box(cut_out(frames[gif][ref], tears))
        scale[gif] = SITTING.get(gif, next(h for who, h in HEIGHT.items() if gif.startswith(who))) / (bottom - top)
        if gif in STEADY:
            cuts = [cut_out(f, tears) for f in frames[gif]]
            cache.update({(gif, i): c for i, c in enumerate(cuts)})
            steady[gif] = float(np.median([foot_centre(c) for c in cuts])), max(box(c)[3] for c in cuts)

    for name, poses in (ANIMATIONS | BIG).items():
        if not name.startswith(only):
            continue
        size, columns = (FRAME * 2, 5) if name in BIG else (FRAME, len(poses))
        strip = Image.new("RGBA", (size * columns, size * (len(poses) // columns)))
        for i, p in enumerate(poses):
            key = p["gif"], p["frame"]
            if key not in cache:
                cut = cut_out(frames[key[0]][key[1]])
                cache[key] = cut.transpose(Image.FLIP_LEFT_RIGHT) if SOURCES[key[0]][1] else cut
            cut = cache[key]
            if key[0] in GLIDING:
                steady[key[0]] = float(np.nonzero(np.asarray(cut)[..., 3] > 127)[1].mean()), box(cut)[3]
            foot_x, bottom = steady.get(key[0]) or (foot_centre(cut), box(cut)[3])
            sx, sy = scale[key[0]] * p["sx"], scale[key[0]] * p["sy"]
            a = np.radians(p["tilt"])
            c, s = np.cos(a), np.sin(a)
            # Maps each pixel of a 2x-size frame back to the cut-out: undo the shift, tilt, then scale.
            ox, oy = FRAME / 2, FEET_Y - p["lift"]
            m = [c / sx, s / sx, 0, -s / sy, c / sy, 0]
            m[2] = foot_x - m[0] * ox - m[1] * oy
            m[5] = bottom - m[3] * ox - m[4] * oy
            m2 = (m[0] / 2, m[1] / 2, m[2], m[3] / 2, m[4] / 2, m[5])
            # Premultiplied alpha keeps edges clean while resizing.
            frame = cut.convert("RGBa").transform((FRAME * 2, FRAME * 2), Image.AFFINE, m2, Image.BILINEAR)
            frame = frame.resize((size, size), Image.LANCZOS).convert("RGBA")
            b = box(frame)
            if b[0] < 1 or b[1] < 1 or b[2] > size - 1 or b[3] > size - 1:
                print(f"  warning: {name} frame {i} touches the edge {b}")
            strip.paste(frame, (i % columns * size, i // columns * size))
        strip.save(ROOT / "assets" / "characters" / f"{name}.png")
        print(name, len(poses), "frames, first frame box", box(strip.crop((0, 0, size, size))))


if __name__ == "__main__":
    main()
