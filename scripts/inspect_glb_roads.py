#!/usr/bin/env python3
import json, struct
from pathlib import Path

path = Path("assets/models/city/downtown_district.glb")
data = path.read_bytes()
if data[:4] != b"glTF":
    raise SystemExit("Not a binary glTF file")
version, total = struct.unpack_from("<II", data, 4)
offset, doc, binary = 12, None, b""
while offset + 8 <= len(data):
    size, kind = struct.unpack_from("<II", data, offset)
    chunk = data[offset+8:offset+8+size]
    if kind == 0x4E4F534A:
        doc = json.loads(chunk.decode("utf-8").rstrip(" \x00"))
    elif kind == 0x004E4942:
        binary = chunk
    offset += 8 + size
if doc is None or not binary:
    raise SystemExit("GLB JSON or BIN chunk missing")

accessors, views = doc.get("accessors", []), doc.get("bufferViews", [])
meshes, nodes = doc.get("meshes", []), doc.get("nodes", [])
materials = doc.get("materials", [])

def read_positions(accessor_index):
    acc = accessors[accessor_index]
    view = views[acc["bufferView"]]
    component = acc["componentType"]
    if component != 5126 or acc["type"] != "VEC3":
        return []
    stride = view.get("byteStride", 12)
    start = view.get("byteOffset", 0) + acc.get("byteOffset", 0)
    result = []
    for i in range(acc["count"]):
        result.append(struct.unpack_from("<3f", binary, start + i * stride))
    return result

out = [f"GLB v{version}, {len(data)} bytes", "Road tile geometry samples (mesh-local coordinates):"]
wanted = ("streets (tile layer) - asphalt", "streets (tile layer) - road markings, white", "streets (tile layer) - road markings, yellow", "streets (tile layer) - kerbs, granite", "streets (tile layer) - concrete (ramps, aprons)")
seen = set()
for ni, node in enumerate(nodes):
    mi = node.get("mesh")
    if mi is None or mi >= len(meshes):
        continue
    mesh = meshes[mi]
    name = (node.get("name") or mesh.get("name") or "").lower()
    if not any(k in name for k in wanted):
        continue
    for pi, prim in enumerate(mesh.get("primitives", [])):
        ai = prim.get("attributes", {}).get("POSITION")
        if ai is None or ai >= len(accessors):
            continue
        key = (mi, ai)
        if key in seen:
            continue
        seen.add(key)
        pts = read_positions(ai)
        if not pts:
            continue
        mat_id = prim.get("material")
        mat_name = materials[mat_id].get("name", str(mat_id)) if mat_id is not None and mat_id < len(materials) else "default"
        # Unique x/z positions reveal whether this is a road strip or a full tile pattern.
        xs = sorted(set(round(p[0], 2) for p in pts))
        zs = sorted(set(round(p[2], 2) for p in pts))
        out.append(f"\nnode={node.get('name')!r} mesh={mesh.get('name')!r} material={mat_name!r} node_translation={node.get('translation',[0,0,0])}")
        out.append(f"  vertex_count={len(pts)} local_x_range=({min(xs)},{max(xs)}) local_z_range=({min(zs)},{max(zs)})")
        out.append("  vertices=" + repr([tuple(round(v,2) for v in p) for p in pts]))
Path("city_road_geometry_samples.txt").write_text("\n".join(out), encoding="utf-8")
print("\n".join(out))
