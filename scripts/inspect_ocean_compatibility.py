import bpy, json, os
from collections import Counter

scene=bpy.context.scene
out={"blender_version":bpy.app.version_string,"scene":scene.name,"objects":len(scene.objects),"frames":[scene.frame_start,scene.frame_end],"fps":scene.render.fps}
types=Counter(o.type for o in scene.objects)
out["object_types"]=dict(types)
meshes=[]
for o in scene.objects:
    if o.type=="MESH":
        m=o.data
        meshes.append({"name":o.name,"vertices":len(m.vertices),"polygons":len(m.polygons),"materials":[x.name if x else None for x in m.materials],"modifiers":[x.type for x in o.modifiers],"animated":bool(o.animation_data)})
out["meshes"]=meshes
mats=[]
node_types=Counter()
for mat in bpy.data.materials:
    entry={"name":mat.name,"use_nodes":mat.use_nodes,"blend_method":getattr(mat,"surface_render_method",None),"nodes":[]}
    if mat.use_nodes and mat.node_tree:
        for n in mat.node_tree.nodes:
            node_types[n.bl_idname]+=1
            item={"type":n.bl_idname,"name":n.name}
            if n.bl_idname=="ShaderNodeTexImage" and n.image:
                item["image"]=n.image.name
                item["filepath"]=n.image.filepath
                item["packed"]=bool(n.image.packed_file)
            entry["nodes"].append(item)
    mats.append(entry)
out["materials"]=mats
out["node_types"]=dict(node_types)
out["images"]=[{"name":i.name,"filepath":i.filepath,"packed":bool(i.packed_file),"size":[i.size[0],i.size[1]]} for i in bpy.data.images]
out["actions"]=[a.name for a in bpy.data.actions]
out["has_drivers"]=any(bool(o.animation_data and o.animation_data.drivers) for o in scene.objects)
out["render_engine"]=scene.render.engine
os.makedirs("preview",exist_ok=True)
with open("preview/ocean_compatibility_report.json","w") as f: json.dump(out,f,indent=2)
print("OCEAN_COMPATIBILITY_REPORT_BEGIN")
print(json.dumps({"blender_version":out["blender_version"],"objects":out["objects"],"object_types":out["object_types"],"frames":out["frames"],"node_types":out["node_types"],"images":out["images"],"actions":out["actions"],"render_engine":out["render_engine"]},indent=2))
print("OCEAN_COMPATIBILITY_REPORT_END")
