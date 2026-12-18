"""Quadric decimation to an exact triangle count (Blender-free stand-in for its Decimate modifier).

    python3 tools/meshy/decimate.py <work dir>

Reads <work dir>/targets.txt ("name tris" lines) and <name>_raw.obj, writes <name>.obj.
Needs: pip install fast-simplification  (meshoptimizer-style quadric collapse, keeps the silhouette).
"""
import sys

import fast_simplification
import numpy as np


def load(path):
    v, f = [], []
    with open(path) as fh:
        for line in fh:
            p = line.split()
            if p and p[0] == "v":
                v.append([float(x) for x in p[1:4]])
            elif p and p[0] == "f":
                f.append([int(x.split("/")[0]) - 1 for x in p[1:4]])
    return np.array(v), np.array(f, dtype=np.int64)


def main(work):
    for line in open(f"{work}/targets.txt"):
        name, target = line.split()
        v, f = load(f"{work}/{name}_raw.obj")
        v2, f2 = fast_simplification.simplify(v, f, target_count=int(target), agg=7)
        with open(f"{work}/{name}.obj", "w") as out:
            out.writelines(f"v {a:.6f} {b:.6f} {c:.6f}\n" for a, b, c in v2)
            out.writelines(f"f {a + 1} {b + 1} {c + 1}\n" for a, b, c in f2)
        print(f"{name}: {len(f)} -> {len(f2)} tris")


if __name__ == "__main__":
    main(sys.argv[1])
