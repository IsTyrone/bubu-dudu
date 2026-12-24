"""Draws Bubu riding on Dudu: "duo" for most of the year and "duoxmas" for Christmas, 440x440 per frame.

    tools\\python\\venv\\Scripts\\python.exe tools\\make_duo.py

It also draws menu_ride.png, for the main menu. Then run tools/update_frames.gd. The two GIFs only show the pair running and are smaller and duller than the others, so
every frame is cleaned first: each area gets one flat colour, the same as in the pictures of the bears on their own.
The angry brows and tears are the ones from dudu_fight, bubu_fight and dudu_hurt, moved onto the faces of the pair.
"""
from multiprocessing import Pool

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

from gifs_to_sprites import ROOT, UP, box, cut_out, foot_centre

INK = (74, 37, 31)
PAD = 200  # room around every cut-out for tears, gloves and the puddle
# for each GIF: its own colours, and what they become
COLOURS = {
    "bubu_ride_dudu.gif": {(221, 165, 138): (221, 165, 139), (254, 254, 252): (255, 253, 250), (250, 198, 138): (252, 198, 140),
                           (254, 196, 190): (254, 198, 194), (240, 130, 130): (246, 132, 136)},
    "xmas_bubu_ride_dudu.gif": {(212, 150, 118): (221, 165, 139), (254, 252, 254): (255, 253, 250), (248, 188, 126): (252, 198, 140),
                                (232, 188, 186): (254, 198, 194), (234, 80, 84): (254, 103, 104), (240, 212, 92): (252, 212, 92), (214, 118, 112): (246, 132, 136)},
}


def smooth(mask, sigma):
    return ndimage.gaussian_filter(mask.astype(float), sigma) > 0.5


def middle_line(mask):
    """Thins a mask to a line one pixel wide (Zhang and Suen's method), then drops the short side twigs."""
    line = np.pad(mask, 1)

    def neighbours(m):  # clockwise from the top
        return [np.roll(m, shift, (0, 1)) for shift in ((1, 0), (1, -1), (0, -1), (-1, -1), (-1, 0), (-1, 1), (0, 1), (1, 1))]

    changed = True
    while changed:
        changed = False
        for first in (True, False):
            n = neighbours(line)
            count = sum(m.astype(int) for m in n)
            turns = sum((~n[i] & n[(i + 1) % 8]).astype(int) for i in range(8))
            up, right, down, left = n[0], n[2], n[4], n[6]
            keep = (up & right & down) | (right & down & left) if first else (up & right & left) | (up & down & left)
            gone = line & (count >= 2) & (count <= 6) & (turns == 1) & ~keep
            changed |= bool(gone.any())
            line = line & ~gone
    whole, around = line, np.ones((3, 3))
    for _ in range(10):
        line = line & (ndimage.convolve(line.astype(int), around, mode="constant") != 2)
    ends = line & (ndimage.convolve(line.astype(int), around, mode="constant") == 2)
    for _ in range(10):  # let the real ends grow back
        ends = ndimage.binary_dilation(ends, around) & whole
        line = line | ends
    return line[1:-1, 1:-1]


def redraw(ink, solid, width, spot, bell):
    """The same drawing with even, smooth lines. Solid spots thicker than `spot`, such as ears and paws, and
    small details, such as faces and the bell, stay as they were."""
    solid = smooth(solid, 5)
    inside = ndimage.distance_transform_edt(solid)
    thick = ndimage.distance_transform_edt(ink)
    spots = ndimage.distance_transform_edt(thick <= spot) <= spot if (thick > spot).any() else np.zeros_like(ink)
    line = middle_line(ink) & (inside > width * 1.2)
    drawn = spots | (solid & (inside <= width))
    half = np.clip(thick, width * 0.33, width * 0.5)  # small details, like the mouth, keep their finer lines
    for low, high in ((0, 0.4), (0.4, 0.46), (0.46, 1)):
        part = line & (half > width * low) & (half <= width * high)
        if part.any():
            drawn |= ndimage.distance_transform_edt(~part) <= width * min(high, 0.5)
    drawn = smooth(drawn & solid, 2.5) | (solid & (inside <= width * 0.9))

    keep = ndimage.binary_dilation(bell, iterations=6)
    parts, count = ndimage.label(ink)
    sizes = ndimage.sum(ink, parts, range(count + 1))
    faces = [i for i in range(1, count + 1) if 150 < sizes[i] < 2600]  # eyes and mouths touch no other line
    for i in faces:
        keep |= ndimage.binary_dilation(parts == i, iterations=4)
    eyes = sorted((ndimage.center_of_mass(parts == i) for i in faces if sizes[i] < 1900))[:2]
    if len(eyes) == 2 and abs(eyes[0][0] - eyes[1][0]) < 45:  # Bubu's mouth can touch Dudu's head
        (ay, ax), (by, bx) = sorted(eyes, key=lambda e: e[1])
        keep[int(min(ay, by)) - 5:int(max(ay, by)) + 60, int(ax) + 40:int(bx) - 40] = True
    areas, count = ndimage.label(solid & ~ink)
    for i, where in enumerate(ndimage.find_objects(areas), 1):  # small areas that the new lines would fill
        area = areas == i
        if 120 < area[where].sum() < 4000 and (area & ~drawn)[where].sum() < 0.45 * area[where].sum():
            keep |= ndimage.binary_dilation(area, iterations=7)
    return np.where(keep, smooth(ink, 1.5) & solid, drawn), solid


def one_colour(label, colours):
    """The cape, the hat and the bell are each one colour from line to line, and specks between lines disappear."""
    areas, count = ndimage.label(label > 0)
    for i, where in enumerate(ndimage.find_objects(areas), 1):
        area, part = areas[where] == i, label[where]
        for colour in ((254, 103, 104), (252, 212, 92)):
            if colour in colours and (part[area] == colours.index(colour) + 1).mean() > 0.25 and area.sum() < 30000:
                part[area] = colours.index(colour) + 1
        if area.sum() < 90 and not (part[area] == colours.index((246, 132, 136)) + 1).any():
            part[area] = 0
    return label


def clean(gif, frame, mirror, width, spot):
    picture = Image.open(ROOT / "raw_gifs" / gif)
    picture.seek(frame)
    cut = np.asarray(cut_out(picture.convert("RGBA"))).astype(float)
    solid = ndimage.binary_opening(cut[..., 3] > 127, ndimage.generate_binary_structure(2, 1), iterations=7)
    parts, count = ndimage.label(solid)
    solid = parts == 1 + np.argmax(ndimage.sum(solid, parts, range(1, count + 1)))
    rgb = cut[..., :3]
    light = rgb @ [0.299, 0.587, 0.114]
    around = ndimage.gaussian_filter(ndimage.maximum_filter(np.where(solid, light, 0), 6 * UP), UP)
    ink = light < (around + 28) * 0.52  # halfway between the line and whatever is beside it
    ink |= light < 85  # the middle of the ears
    ink &= solid
    ink |= solid & ~ndimage.binary_erosion(solid, iterations=5)
    blurry = ink
    bell = np.zeros_like(ink)
    if (240, 212, 92) in COLOURS[gif]:
        parts, count = ndimage.label(ndimage.binary_closing(np.linalg.norm(rgb - (240, 212, 92), axis=2) < 45, iterations=6) & solid)
        bell = ndimage.binary_fill_holes(parts == 1 + np.argmax(ndimage.sum(parts > 0, parts, range(1, count + 1))))
        bell = ndimage.binary_dilation(bell, iterations=8)
    ink, solid = redraw(ink, solid, width, spot, bell)

    # An area's colour counts only where it is clearly that colour; the blurry rest copies its nearest clear neighbour.
    sources = np.array(list(COLOURS[gif]), float)
    far = np.linalg.norm(rgb[:, :, None] - sources, axis=3)
    label = np.where(solid & ~ndimage.binary_dilation(ink | blurry, iterations=1) & (far.min(axis=2) < 34), far.argmin(axis=2) + 1, 0)
    for i in range(1, len(sources) + 1):
        parts, count = ndimage.label(label == i)
        sizes = np.concatenate([[0], ndimage.sum(label == i, parts, range(1, count + 1))])
        label[(parts > 0) & (sizes[parts] < (600 if sources[i - 1][2] > 180 and sources[i - 1][1] < 200 else 25))] = 0
    near = ndimage.distance_transform_edt(label == 0, return_distances=False, return_indices=True)
    label = np.where(ink, 0, label[tuple(near)])
    pink = 1 + [*COLOURS[gif].values()].index((254, 198, 194))
    parts, count = ndimage.label(label == pink)
    for i in range(1, count + 1):  # Bubu's cheeks lie on white; any other pink is the rim of Dudu's ears
        edge = ndimage.binary_dilation(parts == i, iterations=3) & (parts != i)
        if (label[edge] == 2).mean() < 0.25:
            label[parts == i] = 1
    label = one_colour(label, list(COLOURS[gif].values()))
    masks = np.stack([ndimage.gaussian_filter((label == i).astype(float), 1.8) for i in range(len(sources) + 1)])
    label = masks.argmax(axis=0)
    paint = np.array([INK, *COLOURS[gif].values()])[label]
    alpha = ndimage.gaussian_filter(solid.astype(float), 1.8) * 255
    out = Image.fromarray(np.dstack([paint, alpha]).round().astype(np.uint8), "RGBA")
    if mirror:
        out = out.transpose(Image.FLIP_LEFT_RIGHT)
    roomy = Image.new("RGBA", (out.width + 2 * PAD, out.height + 2 * PAD))
    roomy.paste(out, (PAD, PAD))
    return roomy


LINE = 4.2  # thickness of the outlines on a frame, as in the pictures of Dudu on his own
FRAME = 440  # taller than the others' 320; the feet are 142 px below the middle in every size
FEET_Y = FRAME / 2 + 142
FUR = {"bubu": (255, 253, 250), "dudu": (221, 165, 139)}
# Which frames of the GIF to use, and the middle of the eyes in the one where they stand still (in cut-out pixels, before PAD).
PAIRS = {
    "duo": dict(gif="bubu_ride_dudu.gif", spot=8.5, mirror=True, size=0.40, run=range(8), stand=0, jump=6, fall=0,
                bubu=((291, 252), (444, 242)), dudu=((415, 505), (566, 507)), mouth=(493, 538)),
    "duoxmas": dict(gif="xmas_bubu_ride_dudu.gif", spot=12.5, mirror=False, size=0.365, run=(33, 34, 35, 31, 37), stand=34, jump=37, fall=34,
                    bubu=((587, 440), (744, 421)), dudu=((762, 732), (919, 718)), mouth=(847, 745)),
}


def sheet(name, frame):
    return Image.open(ROOT / "assets" / "characters" / f"{name}.png").convert("RGBA").crop((frame * 320, 0, frame * 320 + 320, 320))


def ink_spots(pixels, least, most, top, bottom):
    """Dark spots between two sizes and two heights: a list of (mask, centre)."""
    ink = (pixels[..., :3].max(axis=2) < 120) & (pixels[..., 3] > 127)
    parts, count = ndimage.label(ink, np.ones((3, 3)))
    spots = []
    for i in range(1, count + 1):
        y, x = ndimage.center_of_mass(parts == i)
        if least < (parts == i).sum() < most and top < y < bottom:
            spots.append((parts == i, (x, y)))
    return sorted(spots, key=lambda s: s[1][0])


def cut_piece(picture, mask):
    pixels = np.array(picture)
    pixels[..., 3] = np.minimum(pixels[..., 3], ndimage.gaussian_filter(mask * 255.0, 0.6))
    return Image.fromarray(pixels, "RGBA")


def stick_on(base, piece, eyes, to, scale, turn=True):
    """Puts a piece of a solo picture on the pair, so that the eyes it was drawn with land on the pair's eyes."""
    (ax, ay), (bx, by) = eyes
    (cx, cy), (dx, dy) = to
    angle = np.arctan2(dy - cy, dx - cx) - np.arctan2(by - ay, bx - ax) if turn else 0.0
    c, s = np.cos(angle) / scale, np.sin(angle) / scale
    mx, my, nx, ny = (ax + bx) / 2, (ay + by) / 2, (cx + dx) / 2, (cy + dy) / 2
    back = (c, s, mx - c * nx - s * ny, -s, c, my + s * nx - c * ny)
    base.alpha_composite(piece.convert("RGBa").transform(base.size, Image.AFFINE, back, Image.BICUBIC).convert("RGBA"))


def wipe(base, middle, radius, fur):
    x, y = middle
    ImageDraw.Draw(base).ellipse((x - radius[0], y - radius[1], x + radius[0], y + radius[1]), fill=(*fur, 255))


def blink(base, pair):
    for who in ("bubu", "dudu"):
        for x, y in pair[who]:
            wipe(base, (x, y), (27, 27), FUR[who])
            ImageDraw.Draw(base).line((x - 17, y + 1, x + 17, y + 1), fill=(*INK, 255), width=9)


def frown(base, pair):
    """The brows of both bears. No gloves: Dudu has all four paws on the ground."""
    for who in ("bubu", "dudu"):
        solo = sheet(f"{who}_fight", 0)
        pixels = np.asarray(solo).astype(int)
        eyes = [middle for _, middle in ink_spots(pixels, 185, 260, 125, 170)]
        brows = np.any([spot for spot, _ in ink_spots(pixels, 25, 60, 110, 148)], axis=0)
        stick_on(base, cut_piece(solo, brows), eyes, pair[who], 2.07)


def cry(base, pair, frame):
    """Dudu's crying face, his puddle, and the same eyes and tears for Bubu."""
    solo = sheet("dudu_hurt", frame)
    pixels = np.asarray(solo).astype(int)
    seen = pixels[..., 3] > 127
    blue = ndimage.binary_fill_holes((pixels[..., 2] - pixels[..., 0] > 25) & seen)
    height = np.arange(320)[:, None]
    parts, _ = ndimage.label(blue)
    puddle = blue & np.isin(parts, np.unique(parts[262:][blue[262:]]))
    tears = blue & ~puddle
    spots = ink_spots(pixels, 90, 140, 100, 135)
    eyes = [middle for _, middle in spots]
    shut = spots[0][0] | spots[1][0]
    mouth = ndimage.binary_fill_holes(ink_spots(pixels, 480, 600, 126, 180)[0][0])
    faces = Image.new("RGBA", base.size)
    faces.alpha_composite(base)
    for who in ("bubu", "dudu"):
        for eye in pair[who]:
            wipe(faces, eye, (27, 27), FUR[who])
    wipe(faces, pair["mouth"], (32, 42), FUR["dudu"])
    stick_on(faces, cut_piece(solo, shut | tears & (height < 175)), eyes, pair["bubu"], 1.9)
    stick_on(faces, cut_piece(solo, shut | tears | mouth), eyes, pair["dudu"], 2.07)
    under = Image.new("RGBA", base.size)
    foot, bottom = foot_centre(base), box(base)[3]
    whole, gaps = np.asarray(solo).copy(), np.zeros_like(puddle)
    for y in np.nonzero(puddle.any(axis=1))[0]:  # fill the gaps where Dudu's own feet stood
        x = np.nonzero(puddle[y])[0]
        gaps[y, x[0]:x[-1] + 1] = ~puddle[y, x[0]:x[-1] + 1]
    water = (*np.median(pixels[puddle][:, :3], axis=0).astype(int), 255)
    puddle |= gaps
    gaps = ndimage.binary_dilation(gaps, iterations=4) & ndimage.binary_erosion(puddle, iterations=3)  # and the seam around them
    whole[gaps] = water
    solo_puddle = cut_piece(Image.fromarray(whole, "RGBA"), puddle)
    middle = np.nonzero(puddle)
    at = (float(middle[1].mean()), float(middle[0].mean()))
    stick_on(under, solo_puddle, (at, at), ((foot, bottom - 20), (foot, bottom - 20)), 2.3, turn=False)
    under.alpha_composite(faces)
    return under


def render(base, foot, size, tilt=0.0, sx=1.0, sy=1.0, bob=0.0, sway=0.0):
    """Places a picture on a frame, drawn at double size first. `bob` and `sway` move the top and leave the feet where they are."""
    a, big = np.radians(tilt), FRAME * 2
    c, s, kx, ky = np.cos(a), np.sin(a), size * 2 * sx, size * 2 * sy
    ox, oy = FRAME, FEET_Y * 2
    back = (c / kx, s / kx, foot[0] - (c * ox + s * oy) / kx, -s / ky, c / ky, foot[1] - (c * oy - s * ox) / ky)
    frame = base.convert("RGBa").transform((big, big), Image.AFFINE, back, Image.BICUBIC)
    if bob or sway:
        y, x = np.mgrid[0:big, 0:big].astype(float)
        up = np.clip((oy - y) / 600, 0, 1.2)  # 0 at the feet, 1 at the top of Bubu's head
        frame = Image.fromarray(np.dstack([
            ndimage.map_coordinates(np.asarray(frame)[..., i], (y + bob * up, x - sway * up ** 2), order=1) for i in range(4)]), "RGBa")
    frame = frame.resize((FRAME, FRAME), Image.LANCZOS).convert("RGBA")
    edges = box(frame)
    if min(edges[:2]) < 1 or max(edges[2:]) > FRAME - 1:
        print("  warning: touches the edge", edges)
    return frame


def make(who):
    pair = dict(PAIRS[who])
    for part in ("bubu", "dudu"):
        pair[part] = [(x + PAD, y + PAD) for x, y in pair[part]]
    pair["mouth"] = tuple(v + PAD for v in pair["mouth"])
    wanted = sorted({*pair["run"], pair["stand"], pair["jump"], pair["fall"]})
    with Pool(4) as pool:
        cuts = dict(zip(wanted, pool.starmap(clean, [(pair["gif"], f, pair["mirror"], LINE / pair["size"], pair["spot"]) for f in wanted])))
    size, run = pair["size"], [cuts[f] for f in pair["run"]]
    track = float(np.median([foot_centre(c) for c in run])), max(box(c)[3] for c in run)
    foot = {f: (foot_centre(cuts[f]), box(cuts[f])[3]) for f in (pair["stand"], pair["jump"], pair["fall"])}
    stand, ground = cuts[pair["stand"]], foot[pair["stand"]]
    asleep = stand.copy()
    blink(asleep, pair)

    moves = {"run": [render(c, track, size) for c in run]}
    moves["idle"] = []
    for i in range(8):
        t = 2 * np.pi * i / 8
        moves["idle"].append(render(asleep if i == 6 else stand, ground, size, bob=9 * np.sin(t), sway=7 * np.sin(t - 0.9)))
    moves["jump"] = [render(cuts[pair["jump"]], foot[pair["jump"]], size, tilt=-7, sx=0.98, sy=1.02)]
    moves["fall"] = [render(cuts[pair["fall"]], foot[pair["fall"]], size, tilt=t, sway=w) for t, w in ((3, -6), (5, 6))]
    cross = stand.copy()
    frown(cross, pair)
    moves["fight"] = [render(cross, ground, size)]
    moves["hurt"] = [render(cry(stand, pair, i), ground, size, sway=w) for i, w in enumerate((-5, 0, 5))]
    for name, frames in moves.items():
        strip = Image.new("RGBA", (FRAME * len(frames), FRAME))
        for i, frame in enumerate(frames):
            strip.paste(frame, (i * FRAME, 0))
        strip.save(ROOT / "assets" / "characters" / f"{who}_{name}.png")
        print(who, name, len(frames), "frames")


def menu():
    """The same ride, large, for the main menu: eight frames in two rows. They stay where the artist put them."""
    pair = PAIRS["duo"]
    height = 740
    with Pool(4) as pool:
        # the outline is as thick as in christmas_ride.png, which has the menu's place at Christmas
        cuts = pool.starmap(clean, [(pair["gif"], f, pair["mirror"], 8.5, pair["spot"]) for f in pair["run"]])
    boxes = np.array([box(c) for c in cuts])
    left, top, right, bottom = *(boxes[:, :2].min(axis=0) - 8), *(boxes[:, 2:].max(axis=0) + 8)
    width = round(height * (right - left) / (bottom - top))
    picture = Image.new("RGBA", (width * 4, height * 2))
    for i, cut in enumerate(cuts):
        small = cut.convert("RGBa").crop((left, top, right, bottom)).resize((width, height), Image.LANCZOS).convert("RGBA")
        picture.paste(small, (i % 4 * width, i // 4 * height))
    picture.save(ROOT / "assets" / "characters" / "menu_ride.png")
    print("menu", picture.size)


if __name__ == "__main__":
    for name in PAIRS:
        make(name)
    menu()
