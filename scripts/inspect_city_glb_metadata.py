#!/usr/bin/env python3
"""Read GLB JSON metadata without importing or extracting its embedded assets."""
import json
import struct
import sys
from pathlib import Path

path = Path("assets/models/city/downtown_district.glb")
if not path.is_file():
    raise SystemExit(f"GLB_NOT_FOUND: {path}")

with path.open("rb") as f:
    header = f.read(12)
    if len(header) != 12:
        raise SystemExit("INVALID_GLB_HEADER")
    magic, version, total_length = struct.unpack("<4sII", header)
    if magic != b"glTF" or version != 2:
        raise SystemExit(f"UNSUPPORTED_GLB: magic={magic!r}, version={version}")
    chunk_header = f.read(8)
    if len(chunk_header) != 8:
        raise SystemExit("MISSING_JSON_CHUNK")
    json_length, chunk_type = struct.unpack("<I4s", chunk_header)
    if chunk_type != b"JSON":
        raise SystemExit(f"FIRST_CHUNK_NOT_JSON: {chunk_type!r}")
    document = json.loads(f.read(json_length).decode("utf-8").rstrip(" \\0"))

nodes = document.get("nodes", [])
meshes = document.get("meshes", [])
terms = ("road", "street", "asphalt", "highway", "lane", "sidewalk", "curb", "pavement", "roadway")
matches = []

def walk(index, prefix=""):
    node = nodes[index]
    name = node.get("name", f"node_{index}")
    current = f"{prefix}/{name}"
    mesh_index = node.get("mesh")
    if mesh_index is not None:
        mesh_name = meshes[mesh_index].get("name", f"mesh_{mesh_index}")
        line = f"{current} -> {mesh_name}"
        print("MESH_NODE:", line)
        if any(term in (current + " " + mesh_name).lower() for term in terms):
            matches.append(line)
            print("ROAD_CANDIDATE:", line)
    for child in node.get("children", []):
        walk(child, current)

roots = []
for scene in document.get("scenes", []):
    roots.extend(scene.get("nodes", []))
if not roots:
    roots = [i for i, node in enumerate(nodes) if not any(i in n.get("children", []) for n in nodes)]

print("GLB_METADATA_RESULT=PASS")
print("GLB_VERSION:", version)
print("GLB_BYTES:", total_length)
print("SCENES:", len(document.get("scenes", [])))
print("NODES:", len(nodes))
print("MESHES:", len(meshes))
print("MATERIALS:", len(document.get("materials", [])))
print("TEXTURES:", len(document.get("textures", [])))
print("IMAGES:", len(document.get("images", [])))
for root in roots:
    walk(root)
print("ROAD_RELATED_NAMED_MESHES:", len(matches))
if matches:
    print("ROAD_NAME_MATCH=YES")
else:
    print("ROAD_NAME_MATCH=NO (names alone cannot rule out unnamed road geometry)")
