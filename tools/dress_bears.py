"""Puts the outfits on the bears' own animations, so that they walk, run, jump, punch and cry in them:
assets/characters/wear_<name>.png, 320 x 384 px frames, eight in a row, in the order of ANIMS.

    tools\\python\\venv\\Scripts\\python.exe tools\\dress_bears.py          (add names to redo only those)

The body is coloured like cloth. Hoods, hats, tails and the like are cut from skin_<name>.png (made by make_skins.py),
which the shop shows, and follow the head and the body.
"""
import json
import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

from gifs_to_sprites import FRAME, ROOT

ART = ROOT / "assets" / "characters"
ANIMS = ["idle", "walk", "run", "jump", "fall", "fight", "hurt"]  # same order as in skins.gd
COLUMNS = 8
BIG = 3  # worked out at three times the size
N = FRAME * BIG
ROOM = 64  # px added above each frame, for ears and feathers (also in skins.gd)
SPOTS = json.loads((ART / "hat_spots.json").read_text())
INK = np.array([74, 36, 29.0])
SPOTS_IN = {anim: len(spots) for anim, spots in SPOTS["bubu"].items()}  # pictures in each of her animations
FUR = {"bubu": np.array([255, 253, 250.0]), "dudu": np.array([221, 165, 138.0])}
# The head in the first picture of each animation: left, top, right, chin. It moves along with the ears in hat_spots.json.
HEADS = {
    "bubu": dict(idle=(79, 59, 272, 219), walk=(85, 52, 259, 200), run=(99, 34, 292, 198), jump=(76, 54, 262, 216),
                 fall=(64, 59, 256, 222), fight=(72, 61, 256, 214), hurt=(72, 73, 254, 239)),
    "dudu": dict(idle=(73, 37, 250, 184), walk=(54, 31, 252, 193), run=(70, 11, 284, 178), jump=(89, 27, 258, 182),
                 fall=(83, 46, 254, 196), fight=(72, 37, 262, 195), hurt=(57, 46, 239, 194)),
}
# Bubu's arms, measured in her pictures, each from its shoulder around to its shoulder: without this, stripes and tummies would run across them.
I0 = [[(124, 224), (129, 253), (133, 268), (140, 274), (158, 274), (164, 266), (161, 250), (156, 224)],
      [(217, 212), (217, 233), (213, 242), (218, 248), (238, 248), (245, 241), (247, 212)]]
I4 = [[(106, 214), (108, 229), (110, 245), (118, 251), (133, 252), (140, 244), (137, 222), (136, 212)],
      [(194, 216), (191, 242), (188, 260), (193, 267), (210, 266), (218, 258), (219, 243), (215, 214)]]
I6 = [[(104, 216), (107, 227), (107, 240), (113, 249), (130, 250), (139, 243), (136, 223), (134, 214)],
      [(192, 218), (189, 245), (186, 260), (192, 268), (208, 268), (217, 260), (218, 245), (214, 216)]]
R0 = [[(238, 186), (275, 182), (276, 196), (262, 212), (243, 216), (238, 206)]]
R1 = [[(236, 202), (258, 203), (274, 212), (272, 230), (255, 236), (238, 234)]]
R2 = [[(242, 202), (260, 202), (272, 214), (266, 230), (250, 230), (243, 220)]]
FALL = [[(94, 212), (108, 216), (114, 236), (102, 247), (90, 252), (79, 243), (77, 230), (86, 216)],
        [(218, 216), (236, 212), (250, 224), (252, 240), (240, 253), (221, 250), (219, 232)]]
ARMS = {
    "idle": [I0, I0, I0,
             [[(119, 214), (121, 238), (124, 252), (130, 258), (147, 258), (153, 251), (150, 230), (146, 214)],
              [(206, 210), (206, 240), (202, 248), (208, 252), (225, 253), (234, 245), (234, 208)]],
             I4, I4, I6, I6,
             [[(118, 212), (120, 233), (123, 248), (131, 254), (147, 254), (153, 247), (149, 225), (146, 212)],
              [(206, 208), (205, 243), (203, 248), (208, 254), (227, 253), (234, 243), (233, 206)]],
             [[(124, 220), (129, 250), (132, 265), (138, 272), (158, 272), (163, 265), (160, 247), (156, 220)],
              [(217, 212), (215, 238), (213, 245), (220, 249), (237, 248), (243, 240), (245, 210)]]],
    "walk": [[[(120, 198), (153, 207), (163, 217), (160, 227), (151, 230), (123, 224), (108, 222), (113, 205)]],
             [[(122, 190), (136, 196), (130, 215), (125, 230), (115, 238), (105, 234), (102, 220), (110, 202)],
              [(222, 190), (230, 198), (236, 215), (230, 236), (221, 241), (221, 192)]],
             [[(124, 188), (100, 192), (84, 204), (83, 216), (90, 223), (110, 220), (119, 213), (126, 198)],
              [(221, 190), (240, 192), (258, 205), (256, 222), (240, 222), (221, 217)]],
             [[(122, 188), (96, 192), (79, 204), (80, 216), (90, 221), (116, 214), (124, 198)],
              [(223, 190), (245, 190), (261, 205), (256, 221), (222, 218)]],
             [[(122, 185), (92, 188), (77, 198), (79, 212), (90, 216), (116, 215), (124, 200)],
              [(224, 190), (246, 188), (262, 200), (258, 215), (240, 218), (223, 218)]],
             [[(117, 190), (135, 196), (132, 210), (123, 230), (113, 238), (103, 233), (101, 217), (108, 202)],
              [(222, 190), (230, 200), (235, 216), (229, 235), (220, 240), (221, 192)]],
             [[(118, 194), (133, 197), (155, 208), (163, 220), (157, 229), (146, 227), (122, 218), (108, 216), (112, 200)]],
             [[(118, 196), (140, 198), (158, 207), (164, 218), (157, 229), (146, 227), (123, 220), (107, 219), (112, 202)]]],
    "run": [R0, R1, R2, R0, R2, R1, R0, R1, R2],
    "jump": [[[(108, 208), (122, 212), (125, 229), (118, 243), (108, 250), (95, 244), (92, 230), (98, 216)],
              [(224, 212), (235, 212), (243, 232), (238, 250), (223, 257), (221, 231)]]],
    "fall": [FALL, FALL],
}
# Dudu's, the same way
D0 = [[(112, 180), (100, 196), (91, 214), (92, 226), (100, 234), (110, 230), (118, 215), (123, 202), (125, 186)],
      [(215, 182), (224, 194), (233, 212), (231, 228), (225, 231), (221, 212), (214, 192)]]
D2 = [[(110, 186), (97, 202), (87, 216), (88, 228), (95, 233), (106, 227), (121, 208), (124, 194)],
      [(215, 189), (229, 192), (238, 206), (243, 220), (237, 230), (221, 228), (217, 205)]]
D3 = [[(112, 193), (101, 190), (88, 202), (79, 216), (84, 227), (96, 226), (115, 216), (116, 200)],
      [(216, 199), (238, 198), (249, 210), (247, 222), (238, 224), (219, 217)]]
W0 = [[(216, 190), (236, 187), (247, 202), (250, 216), (243, 228), (232, 228), (212, 215)]]
W1 = [[(212, 194), (230, 193), (242, 206), (247, 220), (237, 235), (227, 234), (208, 223)]]
W2 = [[(212, 196), (226, 195), (237, 208), (240, 222), (228, 240), (218, 236), (204, 221)]]
RUNS = [[[(120, 182), (104, 184), (92, 195), (92, 206), (102, 213), (133, 211), (134, 192)],
         [(240, 185), (249, 186), (262, 206), (257, 218), (245, 219), (240, 202)]],
        [[(112, 198), (96, 191), (80, 194), (76, 206), (84, 217), (111, 230), (118, 210)],
         [(234, 202), (246, 206), (260, 212), (263, 224), (255, 235), (243, 237), (226, 231)]],
        [[(118, 190), (96, 189), (80, 193), (75, 203), (82, 213), (116, 219), (120, 204)],
         [(236, 191), (257, 190), (265, 202), (257, 216), (243, 221), (227, 222)]],
        [[(120, 181), (98, 185), (84, 196), (85, 206), (94, 212), (122, 210), (125, 195)],
         [(236, 182), (262, 176), (265, 188), (255, 201), (231, 208)]],
        [[(112, 198), (96, 191), (80, 194), (76, 206), (84, 217), (111, 230), (118, 210)],
         [(234, 202), (246, 206), (259, 212), (263, 222), (256, 231), (243, 233), (225, 231)]],
        [[(118, 188), (98, 191), (84, 198), (84, 208), (93, 216), (121, 218), (123, 202)],
         [(238, 196), (250, 200), (260, 210), (258, 221), (248, 226), (236, 225), (230, 214)]]]
CRY = [[(98, 184), (84, 204), (76, 220), (78, 232), (85, 236), (89, 214)],
       [(200, 186), (208, 188), (224, 214), (223, 230), (215, 241), (205, 238), (188, 214), (188, 200)]]
ARMS = {"bubu": ARMS, "dudu": {
    "idle": [D0, D0, D2, D3, D0, D0, D3, D0, D0, D2],
    "walk": [W0, W1, W2, W0, W1, W2],
    "run": RUNS * 2,
    "jump": [[[(122, 172), (108, 194), (99, 212), (101, 224), (108, 228), (119, 223), (133, 197), (135, 180)],
              [(220, 180), (230, 196), (236, 216), (232, 234), (228, 230), (221, 196)]]],
    "fall": [D3, [[(x + 3, y + 3) for x, y in arm] for arm in D3]],
    "hurt": [CRY] * 3,
}}
WHITE, GREY, BLACK = (255, 255, 255), (134, 134, 136), (30, 28, 33)
SEAM = (128, 76, 62)
CAPE = (252, 122, 110)
RED, GOLD, YELLOW, PINK = (255, 98, 98), (255, 205, 104), (243, 221, 128), (246, 122, 131)
GREEN, BEE, BROWN = (98, 228, 137), (255, 204, 112), (92, 60, 54)
TIGER, CREAM, DINO, BELLY, ROSE = (255, 206, 108), (255, 236, 200), (255, 98, 141), (247, 216, 122), (226, 160, 172)


def blob(x, y, cx, cy, rx, ry):
    return ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 < 1


# Each paints the body: x from its middle (1 = as wide as the head), v from the neck (0) to the feet (1), give(where, colour).
def line(x, v, points, thick=0.02):
    """Where a line through these points is. A step in x is about one and a half times a step in v."""
    near = np.full(x.shape, 9.0)
    for (ax, ay), (bx, by) in zip(points, points[1:]):
        ax, bx = ax * 1.5, bx * 1.5
        k = np.clip(((x * 1.5 - ax) * (bx - ax) + (v - ay) * (by - ay)) / ((bx - ax) ** 2 + (by - ay) ** 2), 0, 1)
        near = np.minimum(near, np.hypot(x * 1.5 - ax - k * (bx - ax), v - ay - k * (by - ay)))
    return near < thick


def office(x, v, give):
    give(v < 0.93, BLACK)
    for side in (-1, 1):  # belt, pockets and creases
        give(line(x, v, [(side * 0.40, 0.70), (side * 0.29, 0.76), (side * 0.24, 0.67)], 0.012), SEAM)
        give(line(x, v, [(side * 0.17, 0.68), (side * 0.19, 0.92)], 0.010), SEAM)
    give(line(x, v, [(0, 0.66), (0, 0.92)], 0.012), SEAM)
    give(abs(v - 0.665) < 0.012, SEAM)
    give(v < 0.60, WHITE)
    give(abs(v - 0.60) < 0.018, INK)
    give(abs(v - 0.93) < 0.018, INK)
    for side in (-1, 1):  # collar
        give(line(x, v, [(0.02, 0.02), (0.02 + side * 0.09, 0.15), (0.02 + side * 0.17, 0.16), (0.02 + side * 0.25, 0.0)]), INK)


def formal(x, v, give):
    give(v < 0.92, GREY)
    middle = x - 0.02
    half = np.interp(v, [0, 0.42], [0.08, 0.13])
    give((abs(middle) < half) & (v < 0.42), INK)
    give((abs(middle) < half - 0.018) & (v < 0.395), WHITE)
    for side in (-1, 1):
        give(line(middle, v, [(side * 0.25, 0.0), (side * 0.11, 0.24)]), INK)
        give(line(middle, v, [(side * 0.12, 0.41), (side * 0.24, 0.52), (side * 0.40, 0.76)]), INK)  # the jacket is cut away
    give(line(middle, v, [(-0.12, 0.41), (0.12, 0.41)]), INK)
    give(line(middle, v, [(-0.07, 0.80), (0.07, 0.80)]), INK)
    give(abs(v - 0.92) < 0.018, INK)


def lunar_dudu(x, v, give):
    lunar(x, v, give, 9)
    give((v < 0.6) & (line(x, v, [(-0.2, 0.26), (-0.21, 0.26)], 0.13)), RED)  # no flower under the closure
    for cx, cy in ((-0.24, 0.45), (0.06, 0.26), (0.02, 0.54), (0.28, 0.40), (0.14, 0.10)):
        give(blob(x, v, cx, cy, 0.012, 0.018), GOLD)
    give(line(x, v, [(0.06, 0.0), (-0.04, 0.12), (-0.18, 0.20), (-0.36, 0.25)]), INK)
    for cx, cy in ((-0.05, 0.13), (-0.15, 0.185)):
        give(line(x, v, [(cx - 0.02, cy - 0.055), (cx + 0.02, cy + 0.055)], 0.016), INK)
    give(line(x, v, [(-0.27, 0.53), (-0.27, 0.62)]), INK)


def lunar(x, v, give, sides=0.33):
    paws = (abs(x) > sides) & (v < 0.5)  # short sleeves
    give((v < 0.62) & ~paws, RED)
    for cx, cy in ((-0.2, 0.26), (0.17, 0.44), (-0.08, 0.48), (0.24, 0.14)):
        for a in np.arange(5) * 2 * np.pi / 5:
            give(blob(x, v, cx + 0.026 * np.cos(a), cy + 0.055 * np.sin(a), 0.02, 0.042) & ~paws, GOLD)
        give(blob(x, v, cx, cy, 0.012, 0.026) & ~paws, RED)
    give(abs(v - 0.62) < 0.02, INK)
    give(paws & (abs(x) < sides + 0.015), INK)


def bunny(x, v, give):
    give(v < 2, YELLOW)
    give(blob(x, v, 0.03, 0.50, 0.17, 0.23), PINK)
    give(v > 0.87, PINK)
    give(abs(v - 0.87) < 0.018, INK)


def piggy(x, v, give):
    edge = 0.18 + 0.10 * np.cos(x * 7)
    give(v < edge + 0.03, INK)
    give(v < edge, GREEN)


def bee(x, v, give):
    round_ = v - 0.10 * np.cos(np.clip(x, -0.4, 0.4) * 4)  # the stripes go around his tummy
    give(round_ < 0.72, INK)
    give(round_ < 0.685, BEE)
    give((round_ > 0.28) & (round_ < 0.50), BROWN)


def shawl(x, v, give):
    edge = 0.10 + 0.08 * np.cos(x * 4)
    give(v < edge + 0.035, INK)
    give(v < edge, CAPE)


def tiger(x, v, give):
    give(v < 2, TIGER)
    give(blob(x, v, 0.03, 0.45, 0.13, 0.27), CREAM)
    for level in (0.28, 0.48, 0.68):
        give((abs(x) > 0.2) & (abs(v - level) < (abs(x) - 0.2) * 0.45), INK)
    give(v > 0.92, WHITE)


def dino(x, v, give):
    give(v < 2, DINO)
    give(blob(x, v, 0.03, 0.52, 0.155, 0.33), INK)
    give(blob(x, v, 0.03, 0.52, 0.14, 0.30), BELLY)
    for level in (0.42, 0.62):
        give(blob(x, v, 0.03, 0.52, 0.14, 0.30) & (abs(v - level) < 0.016), INK)


# head: the head in the outfit's own picture (left, top, right, chin). Parts are cut out of that picture:
#   hood = points on it, face = a point in the opening, tilt = degrees it leans in the picture
#   chin = paws cover the bottom of the hood in the picture, so draw that
#   arm = the colour of the sleeve and how far it goes (0 = shoulder, 1 = hand), then the bare paw
#   standing = what to paint when she isn't walking or running, with a cape and a knot instead of front and back
#   hats = outlines around things on the head; tops = the same above the head, where all of it belongs to the outfit
#   towel = over his right arm; drinks = holds the drink in the picture while he stands
#   thin = its lines are thinner than the bears' own, so everything gets an outline; doll = her body comes from the picture too
#   front, back = (outline, where it is held, x and v on the body it is held at, size)
OUTFITS = {
    "office": dict(who="dudu", paint=office, arm=(WHITE, 0.6), head=(68, 38, 256, 194), front=[
        ([(150, 194), (176, 194), (178, 236), (163, 252), (148, 236)], (163, 196), (0.02, 0.0), 1.0),
        ([(184, 214), (212, 214), (212, 230), (184, 230)], (198, 222), (0.18, 0.36), 0.95)]),
    "formal": dict(who="dudu", paint=formal, arm=(GREY, 0.78), towel=[(207, 206), (232, 206), (243, 215), (244, 259), (208, 259)], head=(70, 33, 274, 199), front=[
        ([(161, 194), (210, 194), (210, 222), (161, 222)], (185, 208), (0.02, 0.05), 0.95)]),
    "lunar_dudu": dict(who="dudu", paint=lunar_dudu, arm=(RED, 0.6), head=(66, 32, 256, 193), hats=[
        [(66, 34), (118, 34), (116, 70), (98, 84), (98, 130), (72, 130), (66, 90)], [(212, 36), (258, 36), (258, 84), (240, 80)]]),
    "bunny": dict(who="dudu", paint=bunny, arm=(YELLOW, 0.72), head=(83, 66, 273, 212), hood=[(95, 130), (98, 40), (232, 40)], face=(150, 140), back=[
        ([(82, 246), (118, 246), (118, 282), (82, 282)], (110, 264), (-0.31, 0.64), 1.2)]),
    "piggy": dict(who="dudu", paint=piggy, arm=(GREEN, 0.45), head=(108, 43, 303, 208), tilt=14, hood=[(120, 130), (195, 45), (160, 40), (292, 75)], face=(190, 100), back=[
        ([(70, 192), (124, 192), (110, 252), (70, 252)], (108, 222), (-0.25, 0.60), 0.9)]),
    "bee": dict(who="dudu", paint=bee, arm=(BEE, 0.62), drinks=True, head=(70, 45, 275, 210), tops=[[(124, 8), (220, 8), (220, 46), (124, 46)]], back=[
        ([(36, 185), (84, 185), (80, 236), (36, 236)], (82, 214), (-0.27, 0.24), 1.4)]),
    "bow": dict(who="bubu", paint=None, head=(65, 69, 245, 210), hats=[[(92, 30), (212, 30), (206, 72), (150, 76), (96, 78)]]),
    "doll": dict(who="bubu", paint=None, head=(72, 58, 247, 206), hats=[
        [(76, 68), (138, 68), (138, 112), (76, 112)], [(188, 68), (250, 68), (250, 112), (188, 112)]], doll=True, thin=True),
    "lunar_bubu": dict(who="bubu", paint=lambda x, v, give: lunar(x, v, give, 9), arm=(RED, 0.66), head=(62, 58, 254, 214)),
    "tiger": dict(who="bubu", paint=tiger, arm=(TIGER, 2), head=(77, 82, 268, 232), hood=[(90, 150), (85, 95), (228, 82), (165, 88)], face=(180, 130), back=[
        ([(54, 252), (96, 252), (84, 284), (54, 284)], (88, 270), (-0.19, 0.55), 1.15)]),
    "dino": dict(who="bubu", paint=dino, arm=(DINO, 2), head=(90, 64, 279, 218), hood=[(277, 165), (110, 100), (145, 58), (168, 50), (195, 50)], face=(160, 155), chin=True, back=[
        ([(66, 240), (112, 240), (108, 296), (66, 296)], (108, 278), (-0.13, 0.6), 1.1)]),
    "wukong": dict(who="bubu", paint=None, standing=shawl, thin=True, head=(95, 72, 253, 200), tops=[
        [(66, 12), (196, 12), (196, 58), (150, 58), (150, 50), (66, 50)], [(150, 55), (196, 55), (196, 72), (150, 72)]], strings=(172, 57), hats=[[(95, 120), (122, 106), (165, 98), (174, 86), (210, 86), (214, 100), (250, 112), (248, 124), (200, 112), (175, 112), (97, 138)]], front=[
        ([(98, 192), (229, 192), (229, 210), (208, 212), (204, 226), (160, 226), (98, 208)], (180, 196), (0.05, -0.03), 1.05)], back=[
        ([(36, 192), (112, 192), (124, 249), (98, 252), (82, 262), (62, 262)], (112, 202), (-0.14, 0.06), 1.1)]),
}


# The cup with the straw and both paws, in the bee's picture
DRINK = [(184, 167), (195, 167), (199, 184), (238, 184), (241, 202), (236, 212), (246, 216), (249, 232), (246, 246), (238, 252),
         (232, 252), (226, 278), (180, 281), (168, 272), (166, 254), (149, 254), (149, 214), (162, 214), (156, 203), (155, 187), (185, 184)]


def outline_mask(points):
    mask = Image.new("L", (FRAME, FRAME))
    ImageDraw.Draw(mask).polygon(points, fill=255)
    return np.asarray(mask) > 0


def cut_things(pixels, points, fur):
    """The coloured things inside an outline, with the dark line around them, without fur."""
    rgb = pixels[..., :3].astype(float)
    light = rgb.max(axis=2)
    # On the line from ink to fur: that is the bear itself
    share = np.clip(((rgb - INK) @ (fur - INK)) / ((fur - INK) @ (fur - INK)), 0, 1)[..., None]
    bear = np.linalg.norm(rgb - (INK + share * (fur - INK)), axis=2) < 26
    things = outline_mask(points) & (pixels[..., 3] > 127) & ~bear & (light > 90)
    things = ndimage.binary_opening(things, iterations=1)
    whole = ndimage.binary_fill_holes(ndimage.binary_dilation(things, iterations=2))
    near = ndimage.binary_dilation(whole, iterations=4) & (light < 150) & (pixels[..., 3] > 60)
    return with_mask(pixels, (whole | near) & outline_mask(points))


def cut_all(pixels, points):
    return with_mask(pixels, outline_mask(points))


def cut_thin(pixels, points, strings=False):
    """Without the white around and between things, and without the bear's own black."""
    rgb = pixels[..., :3].astype(int)
    mask = outline_mask(points) & (pixels[..., 3] > 127) & (rgb.min(axis=2) < (205 if strings else 185)) & (rgb.max(axis=2) > 100)
    if not strings:
        mask = ndimage.binary_closing(ndimage.binary_opening(mask, np.ones((3, 3))), iterations=3)
    parts, count = ndimage.label(mask, np.ones((3, 3)))
    mask = np.isin(parts, 1 + np.nonzero(ndimage.sum(mask, parts, range(1, count + 1)) > 25)[0])
    holes, count = ndimage.label(~mask)
    mask |= np.isin(holes, 1 + np.nonzero(ndimage.sum(~mask, holes, range(1, count + 1)) < (9 if strings else 500))[0])
    pixels = pixels.copy()
    if strings:  # they are only a thin brown line, so make it as dark as the others
        pixels[mask & (rgb[..., 0] - rgb[..., 2] < 90) & (rgb[..., 1] < 205), :3] = INK
    else:  # its brown edge too
        pixels[mask & ~ndimage.binary_erosion(mask, iterations=1), :3] = INK
        pixels[mask & (rgb.max(axis=2) < 190), :3] = INK
    return with_mask(pixels, mask)


def outlined(part, thick=7.5):
    """A part already in its place, with a line around it as thick as the bears' own."""
    alpha = np.asarray(part)[..., 3]
    far = ndimage.distance_transform_edt(alpha < 110)
    line = np.clip(thick - far, 0, 1) * 255
    whole = Image.fromarray(np.dstack([np.full((*alpha.shape, 3), INK), line]).astype(np.uint8), "RGBA")
    whole.alpha_composite(part)
    return whole


def cut_doll():
    """The dress with the chest, and each arm with and without its paw, from the doll's own picture."""
    pixels = np.asarray(Image.open(ART / "skin_doll.png").convert("RGBA").crop((0, 0, FRAME, FRAME)))
    dark = (pixels[..., :3].max(axis=2) < 150) | (pixels[..., 3] < 128)
    regions, _ = ndimage.label(~dark)

    def pick(*seeds, line=5):
        mask = np.isin(regions, [regions[y, x] for x, y in seeds])
        return ndimage.binary_dilation(ndimage.binary_fill_holes(mask), iterations=line) & (dark | mask) & (pixels[..., 3] > 100)
    dress = pick((160, 245), line=4) | pick((140, 215), (195, 215)) | (outline_mask([(150, 200), (185, 200), (184, 231), (149, 231)]) & (pixels[..., 3] > 100))
    left, right = pick((108, 215)), pick((213, 218))
    return dict(dress=with_mask(pixels, dress), sleeves=[with_mask(pixels, left), with_mask(pixels, right)],
                arms=[with_mask(pixels, left | pick((100, 232))), with_mask(pixels, right | pick((222, 235)))])


# How far her arms are lifted, in degrees, in every picture: both, or left and right
LIFT = dict(idle=[(14, 4), (14, 4), (14, 4), (8, 10), (2, 16), (2, 16), (0, 16), (0, 16), (8, 10), (14, 4)], walk=[0, 10, 24, 32, 24, 10, 0, 0], run=[24, 32, 14] * 3, jump=[24], fall=[38, 30], fight=[30] * 6, hurt=[62] * 4)


def cut_hood(pixels, seeds, face):
    dark = (pixels[..., :3].max(axis=2) < 135) | (pixels[..., 3] < 128)
    parts, _ = ndimage.label(~dark)
    nearest = ndimage.distance_transform_edt(parts == 0, return_distances=False, return_indices=True)
    at = lambda p: parts == parts[tuple(nearest[:, p[1], p[0]])]
    hole = ndimage.binary_fill_holes(ndimage.binary_dilation(at(face), iterations=1))
    hood = np.zeros_like(hole)
    for seed in seeds:
        hood |= at(seed)
    whole = ndimage.binary_fill_holes(ndimage.binary_dilation(hood | hole, iterations=3))
    whole = ndimage.binary_dilation(whole, iterations=3) & (dark | whole) & (pixels[..., 3] > 60)
    return with_mask(pixels, whole & ~hole)


def close_hood(hood):
    """The dino's hood under her chin."""
    k, big = 4, hood.resize((FRAME * 4, FRAME * 4), Image.LANCZOS)
    curve = lambda a, b, sag: [((a[0] + (b[0] - a[0]) * s) * k, (a[1] + (b[1] - a[1]) * s + sag * (1 - abs(2 * s - 1) ** 3.2)) * k) for s in np.linspace(0, 1, 40)]
    inner, outer = curve((128, 186), (269, 184), 28), curve((102, 198), (279, 184), 36)
    draw = ImageDraw.Draw(big)
    draw.polygon(inner + [(FRAME * k, 184 * k), (FRAME * k, FRAME * k), (0, FRAME * k), (0, 198 * k), (102 * k, 198 * k)], fill=(0, 0, 0, 0))
    draw.polygon(inner + outer[::-1], fill=(*DINO, 255))
    for line in (inner, outer):
        draw.line(line, fill=(74, 36, 29, 255), width=17, joint="curve")
        for x, y in (line[0], line[-1]):
            draw.ellipse((x - 8, y - 8, x + 8, y + 8), fill=(74, 36, 29, 255))
    return big.resize((FRAME, FRAME), Image.LANCZOS)


def with_mask(pixels, mask):
    out = pixels.copy()
    out[..., 3] = np.minimum(out[..., 3], ndimage.gaussian_filter(mask * 255.0, 0.6))
    return Image.fromarray(out, "RGBA")


def place(part, held, to, scale, turn=0.0):
    """Puts a part on a big empty frame: its point `held` comes at `to`, scaled in x and y, turned clockwise."""
    c, s = np.cos(np.radians(turn)), np.sin(np.radians(turn))
    to = (to[0], to[1] + ROOM * BIG)
    kx, ky = 1 / scale[0], 1 / scale[1]
    m = (c * kx, s * kx, held[0] - (c * to[0] + s * to[1]) * kx, -s * ky, c * ky, held[1] - (-s * to[0] + c * to[1]) * ky)
    return part.convert("RGBa").transform((N, N + ROOM * BIG), Image.AFFINE, m, Image.BICUBIC).convert("RGBA")


def cape(left, right, top, hem, sway):
    """Hangs from the shoulders behind her, blown to the back, with her staff."""
    wide, down = right - left, ROOM * BIG
    image = Image.new("RGBA", (N, N + down))
    draw = ImageDraw.Draw(image)
    ink = tuple(int(v) for v in INK) + (255,)
    tall = hem - top
    staff = [(left + 0.1 * wide, top + 0.45 * tall + down), (left - 0.24 * wide, top + 1.0 * tall + down)]
    for colour, size in ((ink, 40), ((*GOLD, 255), 20)):
        draw.line(staff, fill=colour, width=size)
        for x, y in staff:
            draw.ellipse((x - size / 2, y - size / 2, x + size / 2, y + size / 2), fill=colour)
    s = np.linspace(0, 1, 30)
    back = [(left + 0.12 * wide - (0.42 + sway) * wide * k ** 1.3, top + tall * (0.86 * k ** 0.9) + down) for k in s]
    low = [(back[-1][0] + (right + 0.10 * wide - back[-1][0]) * k, back[-1][1] + tall * (0.12 * k + 0.045 * np.sin(k * 5 * np.pi))) for k in s]
    front = [(right + 0.10 * wide - 0.2 * wide * k, low[-1][1] + (top + down - low[-1][1]) * k) for k in s]
    shape = back + low + front
    draw.polygon(shape, fill=(*CAPE, 255))
    draw.line(shape + shape[:2], fill=ink, width=13, joint="curve")
    return image


def thinned(mask):
    """The middle line of every stroke (Zhang and Suen's method)."""
    m = np.pad(mask, 1).astype(np.uint8)
    while True:
        before = m.sum()
        for first in (True, False):
            n = [np.roll(m, s, (0, 1)) for s in ((1, 0), (1, -1), (0, -1), (-1, -1), (-1, 0), (-1, 1), (0, 1), (1, 1))]  # from above, clockwise
            count = sum(n)
            turns = sum((n[k] == 0) & (n[(k + 1) % 8] == 1) for k in range(8))
            a, b = (n[0] * n[2] * n[4], n[2] * n[4] * n[6]) if first else (n[0] * n[2] * n[6], n[0] * n[4] * n[6])
            m[(m == 1) & (count >= 2) & (count <= 6) & (turns == 1) & (a == 0) & (b == 0)] = 0
        if m.sum() == before:
            return m[1:-1, 1:-1] > 0


LINE = 4.4 * BIG  # how thick every line gets


def inked(whole, keep):
    """The pictures come from many GIFs, each with its own lines. Draws them all again: one colour, one thickness, smooth.
    keep: where thin lines belong, as in the face."""
    pixels = np.asarray(whole).astype(float)
    rows, columns = np.nonzero(pixels[..., 3] > 0)
    box_ = np.s_[max(rows.min() - 12, 0):rows.max() + 12, max(columns.min() - 12, 0):columns.max() + 12]
    out, pixels, keep = pixels.copy(), pixels[box_], keep[box_]
    rgb, alpha = pixels[..., :3], pixels[..., 3]
    light = rgb.max(axis=2)
    dark = (light < 122) & (rgb[..., 0] >= rgb[..., 1] - 6) & (rgb[..., 0] >= rgb[..., 2] - 12)
    dark |= (light < 172) & (rgb[..., 0] - rgb[..., 2] > 10) & (rgb[..., 0] - rgb[..., 1] > 8) & (rgb[..., 0] - rgb[..., 1] < 62)  # faint ones
    dark = ndimage.binary_closing(ndimage.gaussian_filter((dark & (alpha > 110)).astype(float), 1.4) > 0.45, iterations=3)
    deep = ndimage.distance_transform_edt(dark)
    solid = deep > 4.5 * BIG  # eyes, ears, feet, stripes: not lines
    solid = dark & (ndimage.distance_transform_edt(~solid) < 4.5 * BIG + 1)
    middle = thinned(dark) & ~keep
    # thickness, evened out along the line; the thinnest ones are details, such as folds and flowers
    weight = ndimage.gaussian_filter(middle.astype(float), 10)
    thick = ndimage.gaussian_filter(np.where(middle, deep, 0.0), 10) / np.maximum(weight, 1e-9)
    lines, count = ndimage.label(middle, np.ones((3, 3)))
    middle &= np.append(0, ndimage.sum(middle, lines, range(1, count + 1)))[lines] > 62
    middle &= (thick > 0.7 * BIG) & ~(solid & (deep > LINE / 2 + 1))
    away = ndimage.distance_transform_edt(~middle)
    old = dark & ~solid & (away < 4.8 * BIG)
    around = (ndimage.distance_transform_edt(~old) < 4) & ~keep & ~solid if old.any() else old
    # what was line becomes whatever is nearest beside it, or nothing
    fringe = around | (ndimage.distance_transform_edt(~dark) < 4)
    nearest = ndimage.distance_transform_edt(fringe, return_distances=False, return_indices=True)
    new = pixels.copy()
    beside = pixels[tuple(nearest)]
    beside[..., 3] = np.where(beside[..., 3] > 127, 255, 0)
    new[around] = beside[around]
    # the rest of the dark things get the same colour
    share = np.clip((128 - light) / 40, 0, 1) * ((rgb[..., 0] - rgb[..., 2] > 8) & (rgb[..., 0] < 112) & (rgb[..., 0] > rgb[..., 1]))
    brown = np.linalg.norm(rgb - np.array(BROWN), axis=2) < 9  # the bee's stripes
    share = np.where(around | brown, 0, share)[..., None]
    new[..., :3] = new[..., :3] * (1 - share) + INK * share
    stroke = np.clip(LINE / 2 + 0.5 - ndimage.gaussian_filter(np.minimum(away, 30), 1.2), 0, 1)
    stroke = np.where(keep & (away > LINE / 2 + 1), 0, stroke)[..., None]
    a = new[..., 3:] / 255
    total = stroke + a * (1 - stroke)
    new[..., :3] = (INK * stroke + new[..., :3] * a * (1 - stroke)) / np.maximum(total, 1e-6)
    new[..., 3:] = total * 255
    out[box_] = new
    return Image.fromarray(out.clip(0, 255).astype(np.uint8), "RGBA")


def swaying(part, root, turn):
    """The strings on her head, waving more the further they are from where they are tied. turn: 0 to 1 is once around."""
    ys, xs = np.mgrid[0:FRAME, 0:FRAME].astype(float)
    away = np.clip((root[0] - xs) / 100, 0, 1.2)
    ys = ys - away * (5.5 * np.sin(2 * np.pi * turn) + 4.0 * np.sin(2 * np.pi * turn - 3.2 * away))
    flat = np.asarray(part.convert("RGBa")).astype(float)
    waved = np.dstack([ndimage.map_coordinates(flat[..., c], [ys, xs], order=1) for c in range(4)])
    return Image.fromarray(waved.astype(np.uint8), "RGBa").convert("RGBA")


def knot(x, y, size):
    down = ROOM * BIG
    image = Image.new("RGBA", (N, N + down))
    draw = ImageDraw.Draw(image)
    ink = tuple(int(v) for v in INK) + (255,)
    for side, long in ((-1, 1.7), (1, 1.4)):  # two ends hanging down, then two loops
        for shape in ([(0, 0), (0.3, long), (0.75, long + 0.15), (0.85, long - 0.35), (0.45, 0)],
                      [(0, -0.1), (0.6, -0.75), (1.45, -0.7), (1.65, -0.1), (1.4, 0.45), (0.6, 0.45), (0, 0.1)]):
            points = [(x + side * a * size, y + b * size + down) for a, b in shape]
            draw.polygon(points, fill=(*CAPE, 255))
            draw.line(points + points[:2], fill=ink, width=11, joint="curve")
        draw.line([(x + side * 0.4 * size, y + down), (x + side * 1.05 * size, y - 0.2 * size + down)], fill=ink, width=7)
    box = [x - 0.38 * size, y - 0.42 * size + down, x + 0.38 * size, y + 0.42 * size + down]
    draw.ellipse(box, fill=(*CAPE, 255), outline=ink, width=11)
    return image


def without_arms(frame, arms):
    """Dudu with nothing at his sides, for when his paws are somewhere else."""
    big = np.asarray(frame.resize((N, N), Image.BICUBIC)).copy()
    ys, xs = np.mgrid[0:N, 0:N].astype(float)
    fur = np.median(big[190 * BIG:260 * BIG, 150 * BIG:180 * BIG, :3].reshape(-1, 3), axis=0)
    whole = Image.fromarray(big, "RGBA")
    for points, side in zip(arms, (-1, 1)):
        points = np.array(points, float) * BIG
        mask = Image.new("L", (N, N))
        ImageDraw.Draw(mask).polygon([tuple(q) for q in points], fill=255)
        mask = ndimage.binary_dilation(np.asarray(mask) > 0, iterations=16)
        low = points[:, 1].max() + 4 * BIG
        edge = np.array([points[0], (points[0] + points[points[:, 1].argmax()]) / 2 - (side * 3 * BIG, 0), (0, low)])
        row = np.nonzero(big[int(low + 3 * BIG), :, 3] > 127)[0]
        edge[2, 0] = row[0] + 2 * BIG if side < 0 else row[-1] - 2 * BIG
        limit = np.interp(ys, edge[:, 1], edge[:, 0])
        mask &= ys > points[0][1] - BIG
        pixels = np.asarray(whole).copy()
        pixels[mask & ((xs - limit) * side > 0)] = 0
        pixels[mask & ((xs - limit) * side <= 0)] = (*fur, 255)
        whole = Image.fromarray(pixels, "RGBA")
        ImageDraw.Draw(whole).line([tuple(q) for q in edge], fill=(74, 36, 29, 255), width=13, joint="curve")
    return whole.resize((FRAME, FRAME), Image.LANCZOS)


def dress(frame, who, anim, i, look, parts):
    drinking = look.get("drinks") and anim == "idle"
    if drinking:
        frame = without_arms(frame, ARMS[who][anim][i])
    x0, y0, tilt0, _ = SPOTS[who][anim][0]
    x1, y1, tilt, _ = SPOTS[who][anim][i]
    left, top, right, chin = [(v + d) * BIG for v, d in zip(HEADS[who][anim], (x1 - x0, y1 - y0) * 2)]
    wide, middle = right - left, ((left + right) / 2, (top + chin) / 2)
    turn = tilt - tilt0
    fur = FUR[who]
    big = np.asarray(frame.convert("RGBa").resize((N, N), Image.BICUBIC).convert("RGBA")).copy()
    rgb, alpha = big[..., :3].astype(float), big[..., 3]
    ys, xs = np.mgrid[0:N, 0:N].astype(float)

    share = np.clip(((rgb - INK) @ (fur - INK)) / ((fur - INK) @ (fur - INK)), 0, 1)
    bear = np.linalg.norm(rgb - (INK + share[..., None] * (fur - INK)), axis=2) < 34
    foreign = ndimage.binary_opening(~bear & (alpha > 127), iterations=3)  # gloves, tears, the bundle, cheeks
    power = np.where(ys > middle[1], 3.6 if who == "dudu" else 2.5, 2.5)  # his jaw is squarer
    head = (abs(xs - middle[0]) / (wide / 2)) ** power + (abs(ys - middle[1]) / ((chin - top) / 2)) ** power < 1
    solid = bear & (share > 0.6) & (alpha > 127)
    if who == "bubu":  # a line goes all around her face, so follow that, unless it has a gap
        pieces, _ = ndimage.label(solid)
        face = pieces == pieces[int(top + 0.25 * (chin - top)), int(middle[0])]
        if not face[int(chin + 0.12 * (chin - top)):].any():
            head = ndimage.binary_fill_holes(ndimage.binary_closing(face, iterations=6))
    if who == "dudu":  # everything above the line of his jaw is face
        line_ = bear & (share < 0.4) & (alpha > 127) & (ys > chin - 0.25 * (chin - top)) & (ys < chin + 0.1 * (chin - top))
        jaw = np.where(line_.any(axis=0), line_.argmax(axis=0), 0)
        head |= (ys < jaw) & (ys > middle[1]) & (alpha > 127) & (abs(xs - middle[0]) < 0.49 * wide)
    body = solid & ~head & (ys > middle[1] + 0.25 * (chin - top)) & (abs(xs - middle[0]) < 0.62 * wide)
    if who == "bubu":
        body &= ys > chin - 0.06 * (chin - top)  # not the paws at her face when she cries
    else:
        body &= ys > chin - 0.06 * (chin - top)
    pieces, _ = ndimage.label(body)
    reach = ndimage.maximum(ndimage.distance_transform_edt(~head), pieces, range(pieces.max() + 1))
    reach = np.asarray(reach)
    small = np.asarray(ndimage.sum(body, pieces, range(pieces.max() + 1))) < 60  # specks
    slivers = body & ((reach[pieces] < 0.07 * wide) if who == "dudu" else small[pieces])
    if who == "bubu" and anim == "run":  # the bucket she carries
        centres = ndimage.mean(xs, pieces, range(pieces.max() + 1))
        slivers |= body & (np.asarray(centres)[pieces] < left + 0.17 * wide)
    tail = np.zeros_like(body)
    if who == "dudu" and anim == "run":  # his own tail is not in the clothes
        places = np.array(ndimage.center_of_mass(body, pieces, range(1, pieces.max() + 1)))
        found = (places[:, 1] < left + 0.24 * wide) & (places[:, 0] > chin + 0.2 * (chin - top) * 0.5)
        found &= np.asarray(ndimage.sum(body, pieces, range(1, pieces.max() + 1))) < 0.03 * wide ** 2
        tail = np.isin(pieces, 1 + np.nonzero(found)[0])
        slivers |= tail
    body &= ~slivers
    feet = np.nonzero((bear & (alpha > 127) & (ys > chin)).sum(axis=1) > 12)[0][-1]
    v = (ys - chin) / (feet - chin)
    upper, lower = np.median(xs[body & (v > 0.05) & (v < 0.4)]), np.median(xs[body & (v > 0.5)])
    upper = lower + np.clip(upper - lower, -0.05 * wide, 0.05 * wide)
    lean = lambda at: upper + (lower - upper) * np.clip((at - 0.2) / 0.55, 0, 1)
    x = (xs - lean(v)) / wide

    arms = []  # mask, and how far along the arm: 0 = shoulder, 1 = hand
    for points in [] if drinking else ARMS[who].get(anim, [[]] * 99)[i]:
        points = np.array(points) * BIG
        near = (points[0] + points[-1]) / 2
        way = points[np.argmax(np.hypot(*(points - near).T))] - near
        mask = Image.new("L", (N, N))
        ImageDraw.Draw(mask).polygon([tuple(q) for q in points], fill=255)
        arms.append((np.asarray(mask) > 0, ((xs - near[0]) * way[0] + (ys - near[1]) * way[1]) / (way @ way)))
    standing = "standing" in look and anim not in ("walk", "run")
    paint = look["standing"] if standing else look["paint"]
    if paint:
        cloth = np.zeros((N, N, 4))
        cloth[..., :3] = fur

        def give(where, colour):
            cloth[where] = (*fur, 0) if colour is None else (*colour, 1)
        paint(x, v, give)
        if "arm" in look:
            colour, end = look["arm"]
            for mask, along in arms:
                body_cloth = cloth.copy()
                give(mask, None)
                give(mask & (along < end), colour)
                give(mask & (abs(along - end) < 0.045), INK)
                # a line around it where the cloth beside it is different
                rim = mask & ~ndimage.binary_erosion(mask, iterations=9)
                beside = np.linalg.norm(cloth[..., :3] - body_cloth[..., :3], axis=2) > 40
                if colour != RED:  # the flowers are not worth a line
                    give(rim & beside & (along < 0.75) & (along > 0.05), INK)
        zone = ndimage.binary_dilation(body, iterations=8) & ~head & ~slivers & bear & ~foreign
        on = (zone * cloth[..., 3])[..., None]
        dyed = INK + share[..., None] * (cloth[..., :3] - INK)
        rgb = rgb * (1 - on) + dyed * on
        if standing:  # the lines of her arms don't show through the shawl
            inside = ndimage.binary_erosion(ndimage.binary_closing(body, iterations=14), iterations=6)
            cover = (cloth[..., :3] == CAPE).all(axis=2) & inside
            rgb[cover] = CAPE
        # A line under the chin, where cloth would touch the face without one
        rim = ndimage.binary_dilation(head, iterations=5) & ~head & (on[..., 0] > 0) & body
        if who == "dudu":
            rgb[rim] = INK
    if look.get("doll"):  # only her head and what is below the hem stays
        hem = chin + 0.80 * (feet - chin)
        dark = rgb.max(axis=2) < 130
        around = head | (ndimage.binary_dilation(head, iterations=13) & dark)
        if anim != "hurt":  # there her own arms go up to her face
            old = ndimage.binary_dilation(body, iterations=26) & ~around & (ys < hem)
            alpha = np.where(old & ~ndimage.binary_dilation(foreign & ~dark, iterations=5), 0, alpha)
            pieces, count = ndimage.label(alpha > 20)
            crumbs = 1 + np.nonzero(ndimage.sum(alpha > 20, pieces, range(1, count + 1)) < 1800)[0]
            alpha = np.where(np.isin(pieces, crumbs) & (ys > chin), 0, alpha)
    if tail.any() and "hood" in look:  # the costume has a tail
        alpha = np.where(ndimage.binary_dilation(tail, iterations=24) & ~ndimage.binary_dilation(body, iterations=14) & ~head, 0, alpha)
    if "hood" in look and who == "dudu":  # no line of his own cheek inside the hood
        edge = ndimage.binary_dilation(head, iterations=9) & ~ndimage.binary_erosion(head, iterations=24)
        edge &= (ys > top + 0.3 * (chin - top)) & (ys < top + 0.85 * (chin - top)) & ~foreign & ((alpha < 200) | (bear & (share < 0.95)))
        rgb[edge] = fur
        alpha = np.where(edge, 255, alpha)
    if paint is bunny and anim not in ("walk", "run", "hurt"):  # his soles are dark there, the shoes are pink
        rgb[ndimage.binary_erosion(alpha > 127, iterations=10) & (v > 0.89)] = PINK
    if "hood" in look:  # his own ears are inside it
        d = SPOTS[who][anim][i][3] * 100 * BIG
        a = np.radians(tilt)
        for side in (-1, 1):
            ex, ey = (x1 + FRAME / 2) * BIG + side * d * np.cos(a), (y1 + FRAME / 2) * BIG + side * d * np.sin(a)
            ear = blob(xs, ys, ex, ey, 0.17 * wide, 0.17 * wide) & ~head & ~foreign
            alpha = np.where(ear, 0, alpha)
    image = Image.fromarray(np.dstack([rgb.clip(0, 255), alpha]).astype(np.uint8), "RGBA")

    whole = Image.new("RGBA", (N, N + ROOM * BIG))
    size = wide / (look["head"][2] - look["head"][0])
    on_body = lambda at: (lean(at[1]) + at[0] * wide, chin + at[1] * (feet - chin))
    finish = outlined if look.get("thin") else lambda part: part
    if standing:
        l, r = np.percentile(xs[body & (v > 0.05) & (v < 0.6)], (2, 98))
        whole.alpha_composite(cape(l, r, chin + 0.02 * (feet - chin), chin + 0.95 * (feet - chin), 0.05 * np.sin(i * 2 * np.pi / 10)))
    for part, held, at, scale in [] if standing else parts["back"]:
        to = on_body(at)
        if "hood" in look and who == "dudu":
            to = (xs[body & (abs(v - at[1]) < 0.03)].min() + 2 * BIG, to[1])
        whole.alpha_composite(finish(place(part, held, to, (size * scale,) * 2)))
    whole.alpha_composite(image, (0, ROOM * BIG))
    if look.get("doll"):
        across = size * (1.22 if anim == "hurt" else 1.0)
        tall = (0.90 if anim == "hurt" else 0.87) * (feet - chin) / 81
        neck = np.array([middle[0] + 0.03 * wide, chin])
        doll, sway = parts["doll"], 2.5 * np.sin(i * 2 * np.pi / 8) if anim in ("walk", "run") else 0
        if anim == "idle":  # it hangs over her feet, which move
            sway = np.degrees(np.arctan2(neck[0] - xs[solid & (v > 0.8) & (v < 1)].mean(), feet - chin)) * 0.5 - 2
        collar = ImageDraw.Draw(whole if anim != "hurt" else Image.new("RGBA", whole.size))
        x, y = neck[0], neck[1] + ROOM * BIG
        collar.rectangle([x - 0.24 * wide, y - 0.05 * wide, x + 0.24 * wide, y + 0.05 * wide], fill=(74, 36, 29, 255))
        for side, shoulder in ((0, (116, 208)), (1, (209, 210))):
            to = neck + [(shoulder[0] - 165) * across, (shoulder[1] - 206) * tall]
            arm = doll["sleeves" if anim in ("fight", "hurt") else "arms"][side]
            whole.alpha_composite(outlined(place(arm, shoulder, to, (size, (size + tall) / 2), np.broadcast_to(LIFT[anim][i], 2)[side] * (1, -1)[side]), 4))
        whole.alpha_composite(place(doll["dress"], (165, 206), neck, (across, tall), sway))
        top_layer = np.asarray(image).copy()
        top_layer[..., 3] = np.minimum(top_layer[..., 3], ndimage.gaussian_filter(around * 255.0, 1))
        whole.alpha_composite(Image.fromarray(top_layer, "RGBA"), (0, ROOM * BIG))
    if standing:
        whole.alpha_composite(knot(lean(0.1) + 0.03 * wide, chin + 0.10 * (feet - chin), 0.085 * wide))
    for part, held, at, scale in [] if standing else parts["front"]:
        part = finish(place(part, held, on_body(at), (size * scale,) * 2))
        if paint is office and at[1] > 0.2:  # the name tag goes behind his arm
            behind = np.zeros((N + ROOM * BIG, N), bool)
            behind[ROOM * BIG:] = ndimage.binary_erosion(ndimage.binary_closing(body, iterations=8), iterations=3)
            for mask, _ in arms:
                behind[ROOM * BIG:] &= ~ndimage.binary_dilation(mask, iterations=6)
            pixels = np.asarray(part).copy()
            pixels[..., 3] = np.minimum(pixels[..., 3], behind * 255)
            part = Image.fromarray(pixels, "RGBA")
        whole.alpha_composite(part)
    if "towel" in look and anim in ("idle", "walk", "jump", "fall"):
        points = np.array(ARMS[who][anim][i][-1], float) * BIG
        hand = points[np.argmax(np.hypot(*(points - points[0]).T))]
        whole.alpha_composite(place(parts["towel"], (224, 210), points[0] + 0.62 * (hand - points[0]), (size * 0.85,) * 2))
    if drinking:  # he sips: the cup goes up and down a little
        cup = parts["drink"][[0, 1, 2, 1, 0][i % 5]]
        sip = 2.0 * BIG * np.sin(i * 2 * np.pi / 5) + (7 * BIG if i in (3, 6) else 0)  # his head sinks lower there
        mouth = np.array([middle[0] + 0.13 * wide, top + 0.685 * (chin - top) + sip])
        paw = mouth + np.array([152 - 189, 233 - 168]) * size * 0.98 + (0, ROOM * BIG)
        shoulder = np.array([xs[body & (abs(v - 0.3) < 0.03)].min() + 19 * size, chin + 0.3 * (feet - chin) + ROOM * BIG])
        pen = ImageDraw.Draw(whole)
        for across, colour in ((42, INK), (33, BEE)):  # the sleeve
            q = across * size * 0.98 / 2
            pen.line([tuple(shoulder), tuple(paw)], fill=(*map(int, colour), 255), width=int(2 * q))
            pen.ellipse([shoulder[0] - q, shoulder[1] - q, shoulder[0] + q, shoulder[1] + q], fill=(*map(int, colour), 255))
        whole.alpha_composite(place(cup, (189, 168), mouth, (size * 0.98,) * 2, 1.5 * np.sin(i * 2 * np.pi / 5)))
        pen.line([(paw[0] - 2 * BIG, paw[1] - 17 * size), (paw[0] - 2 * BIG, paw[1] + 17 * size)], fill=(74, 36, 29, 255), width=12)
    l, t, r, b = look["head"]
    grow = (1.09 if who == "dudu" and anim == "run" else 1.05) if "hood" in look else 1.0
    fit = (size * grow, (chin - top) / (b - t) * grow)
    for k, part in enumerate(parts["head"]):
        if look.get("thin") and k >= len(look["hats"]):
            finish = lambda part: outlined(part, 3.5)
        if "strings" in look and k == len(look["hats"]):
            part = swaying(part, look["strings"], i / SPOTS_IN[anim])
        whole.alpha_composite(finish(place(part, ((l + r) / 2, (t + b) / 2), middle, fit, turn - look.get("tilt", 0))))
    # Gloves and tears stay in front
    keep = foreign & (alpha > 127) & ((rgb[..., 0] - rgb[..., 1] > 110) | (rgb[..., 2] - rgb[..., 0] > 25))
    keep = ndimage.binary_dilation(ndimage.binary_closing(ndimage.binary_opening(keep, iterations=4), iterations=8), iterations=9 if anim == "fight" else 3) & (anim in ("fight", "hurt", "run"))
    if anim == "run":
        keep &= (ys > chin) & (who == "bubu")  # her bucket
    if look.get("doll") and anim == "run":  # the bucket, but not scraps of its strap on her sleeve
        pieces, count = ndimage.label(keep)
        keep = np.isin(pieces, 1 + np.nonzero(ndimage.sum(keep, pieces, range(1, count + 1)) > 6000)[0])
    if anim == "fight":
        keep &= ys > middle[1] + 0.2 * (chin - top)
    keep = ndimage.binary_fill_holes(keep)
    front = np.asarray(image).copy()
    front[..., 3] = np.minimum(front[..., 3], ndimage.gaussian_filter(keep * 255.0, 1.5))
    whole.alpha_composite(Image.fromarray(front, "RGBA"), (0, ROOM * BIG))
    ys, xs = np.mgrid[0:N + ROOM * BIG, 0:N].astype(float)
    down = ROOM * BIG
    thin = blob(xs, ys, middle[0] + 0.06 * wide, top + 0.68 * (chin - top) + down, 0.31 * wide, 0.23 * (chin - top))
    if "strings" in look:
        thin |= ys < top + down - 0.05 * wide
    whole = inked(whole, thin)
    return whole.convert("RGBa").resize((FRAME, FRAME + ROOM), Image.LANCZOS).convert("RGBA")


def cut_parts(name):
    look = OUTFITS[name]
    who = look["who"]
    pixels = np.asarray(Image.open(ART / f"skin_{name}.png").convert("RGBA").crop((0, 0, FRAME, FRAME)))
    things = lambda points: cut_thin(pixels, points) if look.get("thin") else cut_things(pixels, points, FUR[who])
    cut = lambda key: [(things(points), held, at, scale) for points, held, at, scale in look.get(key, [])]
    parts = dict(front=cut("front"), back=cut("back"), head=[things(points) for points in look.get("hats", [])]
                 + [cut_thin(pixels, points, True) if look.get("thin") else cut_all(pixels, points) for points in look.get("tops", [])])
    if look.get("doll"):
        parts["doll"] = cut_doll()
    if "towel" in look:
        parts["towel"] = cut_all(pixels, look["towel"])
    if look.get("drinks"):
        strip = Image.open(ART / f"skin_{name}.png").convert("RGBA")
        parts["drink"] = [cut_all(np.asarray(strip.crop((k * FRAME, 0, (k + 1) * FRAME, FRAME))), DRINK) for k in range(3)]
    if "hood" in look:
        hood = cut_hood(pixels, look["hood"], look["face"])
        parts["head"].append(close_hood(hood) if look.get("chin") else hood)
    return look, who, parts


def make(name):
    look, who, parts = cut_parts(name)
    frames = []
    for anim in ANIMS:
        strip = Image.open(ART / f"{who}_{anim}.png").convert("RGBA")
        for i in range(strip.width // FRAME):
            frames.append(dress(strip.crop((i * FRAME, 0, (i + 1) * FRAME, FRAME)), who, anim, i, look, parts))
    sheet = Image.new("RGBA", (COLUMNS * FRAME, -(-len(frames) // COLUMNS) * (FRAME + ROOM)))
    for i, frame in enumerate(frames):
        sheet.paste(frame, (i % COLUMNS * FRAME, i // COLUMNS * (FRAME + ROOM)))
    sheet.save(ART / f"wear_{name}.png")
    return f"{name}: {len(frames)} frames"


if __name__ == "__main__":
    with ProcessPoolExecutor(6) as pool:
        print(*pool.map(make, sys.argv[1:] or OUTFITS), sep="\n")
