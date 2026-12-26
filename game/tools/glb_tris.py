"""THE VEIL - the triangles of a GLB in its own space, with the material of each (used by the checks).   from glb_tris import tris"""
import json, struct
import numpy as np
_T = {5120: np.int8, 5121: np.uint8, 5122: np.int16, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
_N = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def tris(path):
    b = open(path, "rb").read(); n = struct.unpack("<I", b[12:16])[0]; J = json.loads(b[20:20 + n]); B = b[28 + n:]

    def acc(i):
        a = J["accessors"][i]; v = J["bufferViews"][a["bufferView"]]; t = np.dtype(_T[a["componentType"]]); k = _N[a["type"]]; o = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        s = v.get("byteStride") or t.itemsize * k
        return np.ndarray((a["count"], k), t, B, o, (s, t.itemsize)).copy()

    def mat(d):
        if "matrix" in d: return np.array(d["matrix"], float).reshape(4, 4).T
        m = np.eye(4); x, y, z, w = d.get("rotation", (0, 0, 0, 1)); s = np.array(d.get("scale", (1, 1, 1)), float)
        m[:3, :3] = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)], [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]) * s
        m[:3, 3] = d.get("translation", (0, 0, 0)); return m
    P, M, W = [], [], []

    def walk(i, up):
        d = J["nodes"][i]; m = up @ mat(d); nm = d.get("name", "")
        if "mesh" in d and not nm.lower().endswith(("-colonly", "-col", "_col")):
            for p in J["meshes"][d["mesh"]]["primitives"]:
                v = acc(p["attributes"]["POSITION"]).astype(float); v = v @ m[:3, :3].T + m[:3, 3]
                ix = acc(p["indices"]).ravel().astype(int) if "indices" in p else np.arange(len(v))
                t = v[ix].reshape(-1, 3, 3); P.append(t); q = J["materials"][p["material"]] if "material" in p else {}
                M.extend([q.get("name", "?") + ("|2" if q.get("doubleSided") else "")] * len(t)); W.extend([nm] * len(t))
        for c in d.get("children", []): walk(c, m)
    for r in J["scenes"][J.get("scene", 0)]["nodes"]: walk(r, np.eye(4))
    return np.concatenate(P), np.array(M), np.array(W)
