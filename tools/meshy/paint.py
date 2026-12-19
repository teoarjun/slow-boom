"""Paints and skins the decimated Meshy models, using the dense originals for detail.

    python3 tools/meshy/paint.py <work dir> [name ...]

Reads <name>_raw.obj (dense) and <name>_uv.obj (decimated and unwrapped by meshy.gd unwrap).
Writes <name>.png (alpha = toon finish: 255 matte, 128 gloss, 0 lit) and, for characters, <name>.json
(joints and skin weights). Raw space: Meshy's own scale, characters face +Z.

Parts are found by a watershed: seeds are pixels read off reference renders, and regions grow over
the dense surface until they meet at the sculpted creases.
Needs: pip install numpy scipy pillow
"""
import json
import sys

import numpy as np
from PIL import Image
from scipy import ndimage
from scipy.sparse import csr_matrix
from scipy.sparse.csgraph import dijkstra
from scipy.spatial import cKDTree

# label: (colour, finish)
HERO = {
    "skin": ("c17c4c", 1), "hair": ("38231c", 1), "beard": ("4a2e23", 1), "mouth": ("9c4a3e", 1), "brow": ("2c1a15", 1),
    "shirt": ("536a33", 1), "patch": ("ff8a1f", 1), "vest": ("31493a", 1), "pack": ("293d31", 1), "pouch": ("a8793c", 1),
    "belt": ("5b3a26", 1), "pants": ("9a8153", 1), "pad": ("7d6740", 1), "pocket": ("846c43", 1), "boot": ("4b3226", 1),
    "white": ("ffffff", 1), "iris": ("3a2018", 1), "spark": ("ffffff", 0),
}
GOON = {
    "skin": ("b87343", 1), "hair": ("2a1a1e", 1), "brow": ("2a1a1e", 1), "band": ("ff3b3b", 1), "teeth": ("fff6e6", 1),
    "tee": ("ff3b3b", 1), "vest": ("7a35c9", 1), "trim": ("9a55e6", 1), "belt": ("2b2340", 1), "metal": ("ffd23f", 0.5),
    "jeans": ("3a2a66", 1), "cuff": ("6a55a8", 1), "shoe": ("ff3b3b", 1), "sole": ("fff6e6", 1), "spike": ("e8e8f0", 1),
    "white": ("ffffff", 1), "iris": ("3a1010", 1), "spark": ("ffffff", 0),
}
AUTO = {
    "hood": ("ffc21f", 1), "body": ("2b2d4a", 0.5), "stripe": ("ffc21f", 0.5), "tyre": ("2a2833", 1), "hub": ("b4bccb", 1),
    "glass": ("8fd8f0", 1), "lamp": ("ffe9a8", 0), "drum": ("ffc21f", 0.5), "bumper": ("b4bccb", 1), "seat": ("c8452f", 1),
    "frame": ("2b2d4a", 1),
}
WALL = {"stone": ("b9936a", 1), "band": ("d8b483", 1), "plinth": ("8f7157", 1), "merlon": ("cfa673", 1), "flag": ("ff7a1a", 1)}
GOON_B = {"vest": "d62f4b", "trim": "ff6a6a", "tee": "ffb02e", "band": "8a2be2", "jeans": "4a2a86", "shoe": "ffb02e", "skin": "a9683c", "cuff": "7a55c0"}
GOON_C = {"vest": "2f2a4a", "trim": "5a4f8a", "tee": "a24be0", "band": "ffb02e", "jeans": "7a1f3a", "shoe": "2f2a4a", "skin": "d99a66", "cuff": "a8405c", "hair": "7a2a1a", "brow": "7a2a1a"}

# Seeds: label -> [(view, px, py)]. f front, s left side, b back; F S B the same on the head close-up.
# A trailing "1" means do not mirror.
HERO_SEEDS = {
    "hair": ["F 60 90", "F 330 90", "S 650 130", "S 540 120", "B 1000 300", "B 1000 120", "S 760 300", "S 450 75"],
    "skin": ["F 200 250", "F 110 450", "F 200 420", "S 690 420", "B 1000 580", "f 200 222", "f 48 420", "f 30 500", "s 620 420", "s 625 520", "b 845 420", "b 820 500", "f 60 495", "S 450 400"],
    "beard": ["F 200 690", "F 70 610", "S 560 600", "S 520 660"],
    "shirt": ["f 85 280", "f 160 215", "b 1000 195", "f 60 350", "s 645 245", "b 865 280", "b 850 350", "f 200 425", "b 1000 425", "s 645 345"],
    "patch": ["s 645 290"],
    "vest": ["f 200 300", "f 128 225", "f 125 290", "b 1000 385", "b 918 225", "b 1000 238", "s 560 290"],
    "pack": ["b 1000 300", "s 722 290"],
    "pouch": ["f 140 375", "f 178 375", "f 222 375", "f 263 375", "s 485 375", "s 540 385", "s 580 370", "f 110 380"],
    "belt": ["f 160 452", "b 1000 450", "s 560 455"],
    "pants": ["f 165 500", "f 135 530", "b 960 560", "b 960 490", "f 150 487", "b 950 476", "s 560 500", "s 620 485", "f 140 660", "b 940 630", "s 640 630", "f 180 590", "s 620 470"],
    "pad": ["f 138 612"],
    "pocket": ["s 585 535", "s 585 570"],
    "boot": ["f 125 755", "s 620 720", "b 940 740", "s 530 750", "f 145 700"],
}
GOON_SEEDS = {
    "hair": ["F 200 90 1", "F 90 120 1", "F 330 120 1", "B 900 200 1", "B 1060 170 1", "B 1210 220 1", "B 800 200 1", "B 1000 600", "S 640 460", "S 740 620", "S 680 90", "S 560 90"],
    "band": ["F 200 250", "S 600 260", "B 1000 420", "f 90 110 1", "f 88 148 1", "b 1110 115 1", "b 1110 150 1", "S 450 220"],
    "brow": ["F 80 375", "F 320 390"],
    "skin": ["F 200 480", "F 200 740", "F 50 570", "F 340 570", "f 200 255", "f 160 250", "f 200 290", "S 500 500", "S 480 650", "S 720 520", "f 405 430", "f 435 560", "s 620 440", "s 600 540", "s 570 620", "b 790 430", "b 750 560", "f 395 545"],
    "teeth": ["F 110 655", "F 200 672", "F 290 655"],
    "tee": ["f 200 310", "f 140 287", "f 200 390", "f 200 320", "f 385 320", "s 645 310", "b 830 330", "f 200 470"],
    "vest": ["f 80 290", "f 130 460", "f 300 400", "b 1000 350", "b 900 450", "s 540 390", "f 105 360", "s 700 420"],
    "trim": ["b 1000 205", "f 265 262", "s 660 205", "f 105 340"],
    "belt": ["f 120 520", "b 1000 512", "s 690 512", "f 258 520"],
    "metal": ["f 200 500", "f 200 545"],
    "jeans": ["f 130 590", "f 100 660", "b 940 640", "b 940 555", "s 610 660", "s 640 560", "b 1000 590"],
    "cuff": ["f 82 718", "s 655 722", "b 900 722"],
    "shoe": ["f 90 750", "s 620 752", "s 510 745", "b 900 755", "f 98 700", "s 575 715"],
}


def load(path):
    v, vt, f = [], [], []
    with open(path) as fh:
        for line in fh:
            p = line.split()
            if not p:
                continue
            if p[0] == "v":
                v.append(p[1:4])
            elif p[0] == "vt":
                vt.append(p[1:3])
            elif p[0] == "f":
                f.append([x.split("/")[0] for x in p[1:4]])
    v, f = np.array(v, float), np.array(f, np.int64) - 1
    if np.einsum("ij,ij->", v[f[:, 0]], np.cross(v[f[:, 1]], v[f[:, 2]])) < 0:
        f = f[:, ::-1]  # Godot winds clockwise; normals below expect counter-clockwise
    return v, np.array(vt, float), f


def normals(v, f):
    fn = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
    n = np.zeros_like(v)
    for k in range(3):
        np.add.at(n, f[:, k], fn)
    return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)


class Dense:
    """The original mesh: normals, crease depth and a surface graph."""

    def __init__(self, v, f, unit):
        self.v, self.n = v, normals(v, f)
        e = np.unique(np.sort(np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]), axis=1), axis=0)
        self.e = e
        m = len(v)
        a = csr_matrix((np.ones(len(e) * 2), (np.r_[e[:, 0], e[:, 1]], np.r_[e[:, 1], e[:, 0]])), shape=(m, m))
        self.avg = csr_matrix((1.0 / np.asarray(a.sum(1)).ravel().clip(1), (range(m), range(m))), shape=(m, m)) @ a

        def cavity(steps):
            s = v
            for _ in range(steps):
                s = self.avg @ s
            return ((s - v) * self.n).sum(1) / unit  # > 0 in a crease
        self.fine, self.wide = cavity(3), cavity(40)
        self.wide = self.avg @ (self.avg @ self.wide)
        self.soft = self.avg @ (self.avg @ (self.avg @ self.fine))
        lo = np.percentile(self.fine, 60)
        crease = np.clip((self.fine - lo) / (np.percentile(self.fine, 97) - lo), 0, 1.5)
        self.crease = crease
        self.line = np.clip((self.soft - lo) / (np.percentile(self.soft, 98) - lo), 0, 1.2)
        length = np.linalg.norm(v[e[:, 0]] - v[e[:, 1]], axis=1) / unit
        bend = 1.0 - (self.n[e[:, 0]] * self.n[e[:, 1]]).sum(1)
        cost = length * (1 + 60 * np.maximum(crease[e[:, 0]], crease[e[:, 1]]) ** 1.5 + 25 * bend)
        self.graph = csr_matrix((np.r_[cost, cost], (np.r_[e[:, 0], e[:, 1]], np.r_[e[:, 1], e[:, 0]])), shape=(m, m))

    def grow(self, seeds, names):
        idx, lab = [], []
        for name, hits in seeds.items():
            for i in hits:
                idx.append(i)
                lab.append(names.index(name))
        _, _, src = dijkstra(self.graph, indices=idx, min_only=True, return_predecessors=True)
        table = dict(zip(idx, lab))
        lab = np.array([table.get(s, 0) for s in src])
        for _ in range(3):  # straighten the borders
            votes = np.eye(len(names))[lab]
            for _ in range(6):
                votes = self.avg @ votes + votes * .3
            lab = votes.argmax(1)
        return lab


def pick(d, H, mid, entry):
    """Pixel on a reference render -> nearest visible dense vertex (and its mirror image)."""
    p = entry.split()
    view, x, y = p[0], float(p[1]), float(p[2])
    k, h0 = (761.0 / H, 0.5) if view.islower() else (2930.0 / H, 0.87)
    view = view.lower()
    up = mid[1] + (h0 - 0.5) * H + (400 - y) / k
    cx = {"f": 200, "s": 600, "b": 1000}[view]
    side = (x - cx) / k
    out = []
    for s in ([1] if len(p) > 3 else [1, -1]):
        if view == "s":  # seen from +X (and -X for the mirror)
            flat, depth = np.c_[d.v[:, 2] + side, d.v[:, 1] - up], d.v[:, 0] * s
            face = d.n[:, 0] * s
        else:
            sign = 1 if view == "f" else -1
            flat, depth = np.c_[d.v[:, 0] - side * sign * s, d.v[:, 1] - up], d.v[:, 2] * sign
            face = d.n[:, 2] * sign
        near = np.where((np.hypot(flat[:, 0], flat[:, 1]) < 0.008 * H) & (face > 0.05))[0]
        if len(near):
            front = near[depth[near] > depth[near].max() - 0.02 * H]
            out.append(int(front[np.argmin(np.hypot(*flat[front].T))]))
        else:
            print("   seed missed:", entry, "mirror" if s < 0 else "")
    return out


# --- analytic details on top of the watershed; p is in model heights, x centred, y from the soles ---

def ell(p, c, r):
    return ((p[:, 0] - c[0]) / r[0]) ** 2 + ((p[:, 1] - c[1]) / r[1]) ** 2 < 1


def stroke(p, a, b, w):
    a, b = np.array(a), np.array(b)
    t = np.clip(((p[:, :2] - a) @ (b - a)) / ((b - a) @ (b - a)), 0, 1)
    return np.hypot(*(p[:, :2] - a - t[:, None] * (b - a)).T) < w


def hero_arms(p, L, ids):
    x, y = np.abs(p[:, 0]), p[:, 1]
    L[(x > .155) & (y > .25) & (y < .535)] = ids["skin"]
    L[(x > .155) & (y >= .535) & (y < .60) & (L != ids["skin"])] = ids["shirt"]


def goon_arms(p, L, ids):
    x, y = np.abs(p[:, 0]), p[:, 1]
    hem = .52 + (x - .2) * .78
    L[(x > .205) & (y > .15) & (y < np.minimum(hem, .60))] = ids["skin"]
    L[(x > .165) & (y >= hem) & (y > .52) & (y < .73) & (L == ids["skin"])] = ids["tee"]
    chest = (p[:, 2] > 0) & (y > .60) & (y < .71) & (x < .048 + (y - .63) * .87)  # between the lapels
    L[chest] = ids["tee"]
    L[chest & (y > .642 + .5 * x)] = ids["skin"]


def hero_face(p, n, L, ids):
    front = (n[:, 2] > 0.1) & (p[:, 1] > 0.8)
    for s in (-1, 1):
        L[front & (stroke(p, (0.021 * s, 0.8875), (0.044 * s, 0.8925), 0.0055) | stroke(p, (0.044 * s, 0.8925), (0.061 * s, 0.888), 0.0045))] = ids["brow"]
        e = front & (L != ids["brow"])
        L[e & ell(p, (0.041 * s, 0.874), (0.0170, 0.0100))] = ids["white"]
        L[e & ell(p, (0.039 * s, 0.874), (0.0088, 0.0098))] = ids["iris"]
        L[e & ell(p, (0.039 * s + 0.003, 0.878), (0.0030, 0.0030))] = ids["spark"]


    L[front & ell(p, (0, 0.806), (0.019, 0.0052))] = ids["mouth"]


def goon_face(p, n, L, ids):
    e = (n[:, 2] > 0.0) & (p[:, 1] > 0.8) & (L != ids["brow"]) & (L != ids["band"])
    for s in (-1, 1):
        L[e & ell(p, (0.042 * s, 0.846), (0.0215, 0.0165))] = ids["white"]
        L[e & ell(p, (0.040 * s, 0.846), (0.0095, 0.0125))] = ids["iris"]
        L[e & ell(p, (0.040 * s + 0.0035, 0.850), (0.0032, 0.0032))] = ids["spark"]
    L[(L == ids["shoe"]) & (p[:, 1] < 0.016)] = ids["sole"]


def auto_labels(v, n, mid, ids):
    """Side view pixels again: 222 px per unit, nose to the left (-X)."""
    x, y, z = 400 + v[:, 0] * 222, 200 - (v[:, 1] - mid[1]) * 222, np.abs(v[:, 2] - mid[2]) * 222
    L = np.full(len(v), ids["body"])
    L[y < 199] = ids["hood"]
    L[(y > 208) & (y < 227) & (x > 480)] = ids["stripe"]
    inside = (z < 92) & (x > 300)
    L[inside & (x > 425) & (x < 575) & (y > 150) & (y < 285)] = ids["seat"]
    L[(x > 318) & (x < 420) & (y > 205) & (y < 251)] = ids["seat"]
    L[(x < 318) & (y > 62) & (y < 190) & (z < 125)] = ids["hood"]
    L[(x < 312 - (y - 62) * .39) & (y > 74) & (y < 157) & (z < 80 + (y - 74) * .08)] = ids["glass"]
    L[(x > 580) & (y > 99) & (y < 151) & (z < 52)] = ids["glass"]
    drum = (x < 285) & (y > 196) & (y < 239) & (z > 44)
    L[drum] = ids["drum"]
    L[drum & (n[:, 0] < -0.6)] = ids["lamp"]
    L[(x > 572) & (y > 292) & (y < 316)] = ids["bumper"]
    for cx, r, hub in ((235, 43, 23), (527, 43, 26)):
        r2 = np.hypot(x - cx, y - 336)
        wheel = (r2 < r) & ((z < 28) if cx < 300 else (z > 70))
        L[wheel] = ids["tyre"]
        L[wheel & (r2 < hub) & (np.abs(n[:, 2]) > 0.4)] = ids["hub"]
    return L


def wall_labels(v, n, mid, ids):
    x, y = 400 + v[:, 0] * 381, 200 - (v[:, 1] - mid[1]) * 381
    L = np.full(len(v), ids["stone"])
    L[y < 173] = ids["merlon"]
    L[(y >= 171) & (y < 188)] = ids["band"]
    L[y > 293] = ids["plinth"]
    L[(x > 160) & (x < 645) & (y < 111)] = ids["flag"]
    return L


def masonry(p, n, rgb, L, ids):
    """Stone courses in metres: mortar lines, and every block its own tone."""
    along = np.where(np.abs(n[:, 0]) > 0.7, p[:, 2], p[:, 0])
    row = np.floor(p[:, 1] / 0.42)
    off = along / 0.92 + 0.5 * (row % 2)
    cell = np.floor(off)
    tone = np.modf(np.abs(np.sin(row * 127.1 + cell * 311.7) * 43758.5))[0]
    on = (L != ids["flag"]) & (np.abs(n[:, 1]) < 0.6)
    joint = (np.abs((p[:, 1] / 0.42) % 1 - 0.5) > 0.465) | (np.abs(off % 1 - 0.5) > 0.484)
    rgb[on] *= (0.88 + 0.22 * tone[on])[:, None]
    rgb[on & joint] *= 0.72


# --- skeleton: joints in model heights, +X side (the character's left), facing +Z ---

JOINTS = {
    "hero_01_commando": {
        "Body": (0, .395, -.025), "Hips": (0, .41, -.02), "Abdomen": (0, .47, -.02), "Torso": (0, .54, -.025), "Chest": (0, .64, -.035),
        "Neck": (0, .755, -.045), "Head": (0, .795, -.04), "Shoulder": (.05, .70, -.05), "UpperArm": (.130, .690, -.058), "LowerArm": (.197, .535, -.058),
        "Wrist": (.228, .415, -.035), "Knuckle": (.226, .350, -.022), "Finger": (.222, .322, -.015), "Tip": (.214, .298, -.008), "Thumb": (.205, .385, -.005), "ThumbTip": (.183, .355, .02),
        "UpperLeg": (.065, .375, -.015), "LowerLeg": (.079, .235, -.004), "Foot": (.088, .085, -.02), "Toe": (.10, .02, .09)},
    "goon_01_street": {
        "Body": (0, .325, -.01), "Hips": (0, .34, -.005), "Abdomen": (0, .40, 0), "Torso": (0, .47, 0), "Chest": (0, .57, -.01),
        "Neck": (0, .715, -.035), "Head": (0, .755, -.03), "Shoulder": (.07, .66, -.04), "UpperArm": (.190, .640, -.06), "LowerArm": (.268, .475, -.065),
        "Wrist": (.305, .335, -.015), "Knuckle": (.318, .262, .012), "Finger": (.318, .222, .020), "Tip": (.308, .192, .025), "Thumb": (.275, .310, .03), "ThumbTip": (.250, .280, .05),
        "UpperLeg": (.092, .300, -.005), "LowerLeg": (.117, .180, .0), "Foot": (.135, .060, -.02), "Toe": (.15, .02, .09)},
}
SEGMENTS = {  # skin bone -> segments between joints ("-" = mirrored end, * = free point)
    "Hips": [("Body", "Abdomen"), ("UpperLeg", "-UpperLeg")], "Abdomen": [("Abdomen", "Torso")], "Torso": [("Torso", "Chest")],
    "Chest": [("Chest", "Neck"), ("Shoulder", "-Shoulder")], "Neck": [("Neck", "Head")], "Head": [("Head", "*top")],
    "Shoulder": [("Shoulder", "UpperArm")], "UpperArm": [("UpperArm", "LowerArm")], "LowerArm": [("LowerArm", "Wrist")], "Wrist": [("Wrist", "Knuckle")],
    "Middle2": [("Knuckle", "Finger")], "Middle3": [("Finger", "Tip")], "Thumb2": [("Thumb", "ThumbTip")],
    "UpperLeg": [("UpperLeg", "LowerLeg")], "LowerLeg": [("LowerLeg", "Foot")], "Foot": [("Foot", "Toe")],
}
PAIRED = ["Shoulder", "UpperArm", "LowerArm", "Wrist", "Middle2", "Middle3", "Thumb2", "UpperLeg", "LowerLeg", "Foot"]
HEAD = ["hair", "beard", "mouth", "brow", "white", "iris", "spark", "band", "teeth"]
CORE = ["pouch", "vest", "pack", "trim"]
LOWER = ["pants", "pad", "pocket", "jeans", "belt", "metal"]
FEET = ["boot", "shoe", "sole", "cuff"]


def weights(name, dense, f, p, pts, plabel):
    """Distance through the inside of the body (geodesic voxel binding), then a soft blend."""
    J = JOINTS[name]
    h = 1 / 120
    lo = p.min(0) - 2 * h
    size = np.ceil((p.max(0) - lo) / h).astype(int) + 3
    grid = np.zeros(size, bool)
    tri = p[f]
    for a, b in [(0, 0), (1, 0), (0, 1), (.33, .33), (.5, .5), (.5, 0), (0, .5)]:
        q = ((tri[:, 0] * (1 - a - b) + tri[:, 1] * a + tri[:, 2] * b - lo) / h).astype(int)
        grid[tuple(q.T)] = True
    grid = ndimage.binary_fill_holes(grid)
    num = -np.ones(size, int)
    num[grid] = np.arange(grid.sum())
    rows, cols, cost = [], [], []
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            for dz in (-1, 0, 1):
                if (dx, dy, dz) <= (0, 0, 0):
                    continue
                o = np.array((dx, dy, dz))
                at = np.argwhere(grid)
                to = at + o
                ok = grid[tuple(to.T)]
                rows.append(num[tuple(at[ok].T)])
                cols.append(num[tuple(to[ok].T)])
                cost.append(np.full(ok.sum(), np.linalg.norm(o) * h))
    r, c, w = map(np.concatenate, (rows, cols, cost))
    g = csr_matrix((np.r_[w, w], (np.r_[r, c], np.r_[c, r])), shape=(grid.sum(),) * 2)
    cells = np.argwhere(grid) * h + lo + h / 2
    tree = cKDTree(cells)
    bones, dist = [], []

    def joint(n, s):
        if n == "*top":
            return np.array((0, .95, J["Head"][2]))
        if n[0] == "-":
            return joint(n[1:], -s)
        return np.array(J[n]) * (s, 1, 1)
    _, home = tree.query(pts)
    for b, segs in SEGMENTS.items():
        for s in ((1, -1) if b in PAIRED else (1,)):
            src = set()
            for a, z in segs:
                a, z = joint(a, s), joint(z, s)
                m = max(int(np.linalg.norm(z - a) / h * 2), 2)
                src |= set(tree.query(a + (z - a) * np.linspace(.05, .95, m)[:, None])[1].tolist())
            d = dijkstra(g, indices=list(src), min_only=True)
            bones.append(b + ({1: ".L", -1: ".R"}[s] if b in PAIRED else ""))
            dist.append(d[home])
    D = np.minimum(np.array(dist).T, 9.0)
    x = pts[:, 0]
    is_ = lambda group: np.isin(plabel, group)
    for i, b in enumerate(bones):
        base, side = b.split(".")[0], (1 if b.endswith(".L") else -1 if b.endswith(".R") else 0)
        arm = base in ("UpperArm", "LowerArm", "Wrist", "Middle2", "Middle3", "Thumb2")
        leg = base in ("UpperLeg", "LowerLeg", "Foot")
        if side:
            D[x * side < -0.004, i] += 9
        D[is_(HEAD) & (pts[:, 1] > .76) & (base not in ("Head",)), i] += 9
        D[is_(CORE) & (arm or leg or base == "Head"), i] += 9
        D[is_(LOWER) & (arm or base in ("Shoulder", "Chest", "Neck", "Head", "Torso")), i] += 9
        D[is_(FEET) & (base not in ("Foot", "LowerLeg")), i] += 9
        limb = is_(["skin", "spike"]) & (np.abs(x) > J["UpperArm"][0]) & (pts[:, 1] < J["UpperArm"][1])
        D[limb & (not arm), i] += 9
        D[(pts[:, 1] > J["Head"][1] + .03) & (np.abs(x) < .12) & (base != "Head"), i] += 9
        if leg:
            D[pts[:, 1] > J["UpperLeg"][1] + .08, i] += 9
        if base == "Foot":
            D[pts[:, 1] > J["Foot"][1] + .04, i] += 9
    near = D.min(1, keepdims=True)
    W = np.exp(-(D - near) / .016)
    W[D > 8] = 0
    W[W.sum(1) == 0, bones.index("Chest")] = 1
    W /= W.sum(1, keepdims=True)
    top = np.argsort(-W, axis=1)[:, :4]
    ww = np.take_along_axis(W, top, 1)
    ww[ww < .02] = 0
    ww /= ww.sum(1, keepdims=True)
    return bones, top, ww


def bake(name, work, size, palette, label_at, variants):
    dv, _, df = load(f"{work}/{name}_raw.obj")
    used = np.unique(df)
    remap = np.zeros(len(dv), int)
    remap[used] = np.arange(len(used))
    dv, df = dv[used], remap[df]
    lo, hi = dv.min(0), dv.max(0)
    H, mid = hi[1] - lo[1], (lo + hi) / 2
    d = Dense(dv, df, H)
    names = list(palette)
    arms = {"hero_01_commando": hero_arms, "goon_01_street": goon_arms}.get(name)
    ids = {n: i for i, n in enumerate(names)}
    dl, texel_labels = label_at(d, H, mid, names, ids)
    if arms:
        arms((dv - (mid[0], lo[1], mid[2])) / H, dl, ids)
    v, uv, f = load(f"{work}/{name}_uv.obj")
    n = normals(v, f)
    # Rasterise the triangles in UV space: every texel gets its 3D point and normal.
    pos = np.zeros((size, size, 3))
    nrm = np.zeros((size, size, 3))
    hit = np.zeros((size, size), bool)
    px = uv * size - .5
    for t in f:
        a, b, c = px[t]
        x0, y0 = np.floor(np.minimum(np.minimum(a, b), c)).astype(int).clip(0, size - 1)
        x1, y1 = np.ceil(np.maximum(np.maximum(a, b), c)).astype(int).clip(0, size - 1)
        det = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if abs(det) < 1e-9:
            continue
        gx, gy = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1))
        u = ((gx - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (gy - a[1])) / det
        w = ((b[0] - a[0]) * (gy - a[1]) - (gx - a[0]) * (b[1] - a[1])) / det
        e = -.02
        m = (u >= e) & (w >= e) & (u + w <= 1 - e)
        q = np.c_[1 - u[m] - w[m], u[m], w[m]]
        pos[gy[m], gx[m]] = q @ v[t]
        nrm[gy[m], gx[m]] = q @ n[t]
        hit[gy[m], gx[m]] = True
    P, Nn = pos[hit], nrm[hit]
    tree = cKDTree(dv)
    dist, near = tree.query(P, k=8, workers=2)
    soft = 1 / (dist + 1e-4 * H) ** 2
    soft /= soft.sum(1, keepdims=True)
    if texel_labels:
        L = texel_labels(P, d.n[near[:, 0]])
    else:
        votes = np.zeros((len(P), len(names)))
        for k in range(8):
            votes[np.arange(len(P)), dl[near[:, k]]] += soft[:, k]
        L = votes.argmax(1)
        q = (P - (mid[0], lo[1], mid[2])) / H
        {"hero_01_commando": hero_face, "goon_01_street": goon_face}[name](q, d.n[near[:, 0]], L, ids)
    fine = (d.line[near] * soft).sum(1)
    wide = (d.wide[near] * soft).sum(1)
    scale = np.percentile(np.abs(d.wide), 95)
    shade = 1 - .36 * np.clip(fine, 0, 1) - .22 * np.clip(wide / scale, 0, 1) + .12 * np.clip(-wide / scale, 0, 1)
    shade[np.isin(L, [ids[k] for k in ("white", "iris", "spark", "lamp") if k in ids])] = 1
    _, gutter = ndimage.distance_transform_edt(~hit, return_indices=True)
    for suffix, swap in variants.items():
        cols = np.array([[int((swap.get(k, palette[k][0]))[i:i + 2], 16) / 255 for i in (0, 2, 4)] for k in names])
        fin = np.array([palette[k][1] for k in names])
        rgb = cols[L]
        if name == "wall_fort_01":
            masonry((P - lo) * (4.0 / H), d.n[near[:, 0]], rgb, L, ids)
        out = np.zeros((size, size, 4))
        out[hit] = np.c_[np.clip(rgb * shade[:, None], 0, 1), fin[L]]
        out = out[gutter[0], gutter[1]]
        Image.fromarray((out * 255 + .5).astype(np.uint8), "RGBA").save(f"{work}/{name}{suffix}.png")
    if name in JOINTS:
        org = np.array((mid[0] * 0, lo[1], 0))
        q = (v - org) / H
        _, one = tree.query(v)
        dense_p = (dv - org) / H
        bones, top, ww = weights(name, d, df, dense_p, q, np.array(names)[dl[one]])
        json.dump({"joints": JOINTS[name], "bones": bones, "index": top.ravel().tolist(), "weight": ww.ravel().round(4).tolist()}, open(f"{work}/{name}.json", "w"))
    print(f"{name}: {hit.mean():.0%} of the {size} px atlas used, parts " + " ".join(f"{k}:{(L == i).mean():.1%}" for k, i in ids.items()))


def seeded(table):
    def run(d, H, mid, names, ids):
        return d.grow({k: [i for s in e for i in pick(d, H, mid, s)] for k, e in table.items()}, names), None
    return run


def analytic(fn):
    def run(d, H, mid, names, ids):
        return fn(d.v, d.n, mid, ids), lambda p, n: fn(p, n, mid, ids)
    return run


JOBS = {
    "hero_01_commando": (1024, HERO, seeded(HERO_SEEDS), {"": {}}),
    "goon_01_street": (1024, GOON, seeded(GOON_SEEDS), {"_a": {}, "_b": GOON_B, "_c": GOON_C}),
    "veh_auto_01": (1024, AUTO, analytic(auto_labels), {"": {}}),
    "wall_fort_01": (1024, WALL, analytic(wall_labels), {"": {}}),
}

if __name__ == "__main__":
    for job in sys.argv[2:] or JOBS:
        size, palette, how, variants = JOBS[job]
        bake(job, sys.argv[1], size, palette, how, variants)
