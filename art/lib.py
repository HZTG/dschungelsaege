import bpy, bmesh, math
from mathutils import Vector, Matrix

MATS = {}
def mat(name, rgb, metal=0.0, rough=0.8, emit=None):
    if name in MATS: return MATS[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes.get("Principled BSDF")
    # rgb is given as sRGB (what you see), Blender/glTF want linear
    lin = [c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in rgb]
    b.inputs["Base Color"].default_value = (*lin, 1)
    b.inputs["Metallic"].default_value = metal
    b.inputs["Roughness"].default_value = rough
    if emit:
        b.inputs["Emission Color"].default_value = (*emit, 1)
        b.inputs["Emission Strength"].default_value = 2.0
    MATS[name] = m
    return m

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    MATS.clear()

def _finish(o, m, bevel=0.0, seg=1):
    if m: o.data.materials.append(m)
    if bevel > 0:
        mod = o.modifiers.new("b", "BEVEL"); mod.width = bevel; mod.segments = seg; mod.limit_method = 'ANGLE'
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.modifier_apply(modifier="b")
    return o

def box(size, loc, m=None, bevel=0.0, seg=1, rot=(0,0,0), taper=None):
    """size (x,y,z), loc (x,y,z) Blender coords (z up, +y = forward/face). taper=(sx,sy) scales top face."""
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if taper:
        bm = bmesh.new(); bm.from_mesh(o.data)
        for v in bm.verts:
            if v.co.z > 0: v.co.x *= taper[0]; v.co.y *= taper[1]
        bm.to_mesh(o.data); bm.free()
    return _finish(o, m, bevel, seg)

def cyl(r, depth, loc, m=None, verts=8, rot=(0,0,0), r2=None, bevel=0.0):
    if r2 is None:
        bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=r, depth=depth, location=loc, rotation=rot)
    else:
        bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r, radius2=r2, depth=depth, location=loc, rotation=rot)
    return _finish(bpy.context.active_object, m, bevel)

def ico(r, loc, m=None, sub=1, scale=(1,1,1)):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub, radius=r, location=loc)
    o = bpy.context.active_object
    o.scale = scale
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return _finish(o, m)

def join(objs, name, origin=(0,0,0)):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1: bpy.ops.object.join()
    o = bpy.context.active_object
    o.name = name; o.data.name = name
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)  # Godot liest nur das Mesh (glb_mesh)
    bpy.context.scene.cursor.location = origin
    bpy.ops.object.origin_set(type='ORIGIN_CURSOR')
    for p in o.data.polygons: p.use_smooth = False
    return o

def export(path, objs=None):
    bpy.ops.object.select_all(action='DESELECT')
    for o in (objs or bpy.context.scene.objects): o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', use_selection=True, export_apply=True, export_yup=True)

def render_icon(path, objs, size=128, cam_dir=(1.2, -1.6, 1.0), lens=50):
    """Rendert die Objekte freigestellt (transparenter Hintergrund) als PNG."""
    sc = bpy.context.scene
    for o in sc.objects:
        o.hide_render = o not in objs and o.type == 'MESH'
    mn = Vector((1e9,)*3); mx = Vector((-1e9,)*3)
    for o in objs:
        for c in o.bound_box:
            w = o.matrix_world @ Vector(c); mn = Vector(map(min, mn, w)); mx = Vector(map(max, mx, w))
    ctr = (mn + mx) / 2; rad = (mx - mn).length / 2
    cam = bpy.data.objects.get("IconCam")
    if cam is None:
        cam = bpy.data.objects.new("IconCam", bpy.data.cameras.new("IconCam")); sc.collection.objects.link(cam)
        sun = bpy.data.objects.new("IconSun", bpy.data.lights.new("IconSun", 'SUN')); sc.collection.objects.link(sun)
        sun.data.energy = 4.0; sun.rotation_euler = (0.7, 0.2, 0.6)
        fill = bpy.data.objects.new("IconFill", bpy.data.lights.new("IconFill", 'SUN')); sc.collection.objects.link(fill)
        fill.data.energy = 1.5; fill.rotation_euler = (1.2, 0, 3.6)
    cam.data.lens = lens
    d = Vector(cam_dir).normalized()
    fov = 2 * math.atan(18 / lens)
    dist = rad / math.sin(fov / 2) * 1.05
    cam.location = ctr + d * dist
    cam.rotation_euler = (-d).to_track_quat('-Z', 'Y').to_euler()
    sc.camera = cam
    sc.render.engine = 'CYCLES'
    sc.view_settings.view_transform = 'Standard'
    sc.cycles.samples = 24
    sc.cycles.device = 'CPU'
    sc.render.film_transparent = True
    sc.render.resolution_x = size; sc.render.resolution_y = size
    sc.render.image_settings.file_format = 'PNG'
    sc.render.image_settings.color_mode = 'RGBA'
    if sc.world is None: sc.world = bpy.data.worlds.new("W")
    sc.world.use_nodes = True
    sc.world.node_tree.nodes["Background"].inputs[0].default_value = (0.6, 0.65, 0.7, 1)
    sc.world.node_tree.nodes["Background"].inputs[1].default_value = 0.8
    sc.render.filepath = path
    bpy.ops.render.render(write_still=True)
    for o in sc.objects: o.hide_render = False

def prism(pts, thick, loc=(0,0,0), m=None, bevel=0.0, plane='YZ', sharp=None):
    """Extrudiert ein 2D-Polygon (Liste (a,b)) um thick. plane YZ: a=y, b=z, Dicke entlang x.
    sharp: Index-Menge der Punkte, die zur Schneide zusammenlaufen (Dicke ~0)."""
    me = bpy.data.meshes.new("p"); o = bpy.data.objects.new("p", me)
    bpy.context.scene.collection.objects.link(o)
    bm = bmesh.new(); n = len(pts); vs = []
    for side in (-1, 1):
        for i, (a, b) in enumerate(pts):
            t = thick / 2 * side * (0.08 if sharp and i in sharp else 1.0)
            co = (t, a, b) if plane == 'YZ' else (a, t, b) if plane == 'XZ' else (a, b, t)
            vs.append(bm.verts.new(co))
    bm.faces.new(vs[:n][::-1]); bm.faces.new(vs[n:])
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((vs[i], vs[j], vs[n + j], vs[n + i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me); bm.free()
    o.location = loc
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    bpy.ops.object.transform_apply(location=True, rotation=False, scale=False)
    return _finish(o, m, bevel)
