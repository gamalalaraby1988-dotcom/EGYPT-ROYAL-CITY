#!/usr/bin/env python3
import json, struct
from pathlib import Path

path = Path("assets/models/city/downtown_district.glb")
data = path.read_bytes()
if data[:4] != b"glTF":
    raise SystemExit("Not a binary glTF file")
version, total = struct.unpack_from("<II", data, 4)
offset = 12
doc = None
while offset + 8 <= len(data):
    size, kind = struct.unpack_from("<II", data, offset)
    chunk = data[offset+8:offset+8+size]
    if kind == 0x4E4F534A:
        doc = json.loads(chunk.decode("utf-8").rstrip(" \x00"))
        break
    offset += 8 + size
if doc is None:
    raise SystemExit("GLB JSON chunk missing")
accessors = doc.get("accessors", [])
meshes = doc.get("meshes", [])
nodes = doc.get("nodes", [])
out = [
    f"GLB version={version} bytes={len(data)}",
    "Candidates with road/street names or elongated geometry (aspect >= 2.0):"
]
found = 0
for ni, node in enumerate(nodes):
    mi = node.get("mesh")
    if mi is None or mi >= len(meshes):
        continue
    mesh = meshes[mi]
    mins, maxs = [], []
    for prim in mesh.get("primitives", []):
        ai = prim.get("attributes", {}).get("POSITION")
        if ai is None or ai >= len(accessors):
            continue
        acc = accessors[ai]
        if "min" in acc and "max" in acc:
            mins.append(acc["min"]); maxs.append(acc["max"])
    if not mins:
        continue
    lo = [min(v[i] for v in mins) for i in range(3)]
    hi = [max(v[i] for v in maxs) for i in range(3)]
    dims = [abs(hi[i]-lo[i]) for i in range(3)]
    sorted_dims = sorted(dims, reverse=True)
    ratio = sorted_dims[0] / max(sorted_dims[1], 0.001)
    name = (node.get("name") or mesh.get("name") or f"node_{ni}")
    if any(k in name.lower() for k in ("road","street","asphalt","lane","sidewalk","pavement")) or ratio >= 2.0:
        found += 1
        out.append(
            f"\n[{found}] node={name!r} node_index={ni} mesh={mesh.get('name', mi)!r} "
            f"dims={tuple(round(x,3) for x in dims)} aspect={ratio:.2f} "
            f"translation={node.get('translation',[0,0,0])} scale={node.get('scale',[1,1,1])}"
        )
        out.append(f"    bounds_min={tuple(round(x,3) for x in lo)} bounds_max={tuple(round(x,3) for x in hi)}")
if found == 0:
    out.append("No candidates found.")
Path("city_road_candidates.txt").write_text("\n".join(out), encoding="utf-8")
print("\n".join(out))
