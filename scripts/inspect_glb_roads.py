#!/usr/bin/env python3
import json, struct
from pathlib import Path

path = Path("assets/models/city/downtown_district.glb")
data = path.read_bytes()
if data[:4] != b"glTF":
    raise SystemExit("Not a binary glTF file")
version, total = struct.unpack_from("<II", data, 4)
offset, doc = 12, None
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
materials = doc.get("materials", [])
wanted = ("asphalt", "road markings", "kerbs", "paving slabs", "paving bed", "concrete (ramps")
out = [f"GLB v{version}, {len(data)} bytes", "Street surface layers with mesh bounds and material assignments:"]
seen = set()
for ni, node in enumerate(nodes):
    mi = node.get("mesh")
    if mi is None or mi >= len(meshes):
        continue
    mesh = meshes[mi]
    name = node.get("name") or mesh.get("name") or f"node_{ni}"
    low = name.lower()
    if not any(k in low for k in wanted):
        continue
    mins, maxs = [], []
    primitive_info = []
    for pi, prim in enumerate(mesh.get("primitives", [])):
        ai = prim.get("attributes", {}).get("POSITION")
        if ai is not None and ai < len(accessors):
            acc = accessors[ai]
            if "min" in acc and "max" in acc:
                mins.append(acc["min"]); maxs.append(acc["max"])
        mat_id = prim.get("material")
        mat_name = materials[mat_id].get("name", f"material_{mat_id}") if mat_id is not None and mat_id < len(materials) else "default"
        primitive_info.append(f"p{pi}:material={mat_name!r},vertices={accessors[ai].get('count') if ai is not None and ai < len(accessors) else '?'}")
    if not mins:
        continue
    lo = [min(v[i] for v in mins) for i in range(3)]
    hi = [max(v[i] for v in maxs) for i in range(3)]
    dims = [round(abs(hi[i]-lo[i]), 3) for i in range(3)]
    key = (mesh.get("name", mi), tuple(dims), tuple(node.get("translation", [0,0,0])))
    if key in seen:
        continue
    seen.add(key)
    out.append(
        f"\nnode={name!r} index={ni} mesh={mesh.get('name', mi)!r} "
        f"dims={tuple(dims)} translation={node.get('translation',[0,0,0])}"
    )
    out.extend("  " + info for info in primitive_info)
Path("city_road_surface_layers.txt").write_text("\n".join(out), encoding="utf-8")
print("\n".join(out))
