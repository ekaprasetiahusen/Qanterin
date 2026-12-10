"""
Impor paket aset Blender (Quaternius, CC0) + motor buatan sendiri ke game Qanterin.

Sumber (bisa diganti lewat variabel lingkungan QANTERIN_PACK):
    C:/Users/ADMIN/Documents/blender/
        Animated Men Characters - Feb 2019/     -> karakter pria (kurir & warga)
        Animated Women Characters - Feb 2019/   -> karakter wanita
        Buildings pack - Aug 2017/              -> rumah, toko (warung), rumah sakit, bank
        Public Transport Pack - Feb 2017/       -> bus, bus sekolah, ambulans, lampu lalin, rambu, kerucut
        Realistic Car Pack - Nov 2018/          -> mobil
        Motorcycle - Des 2026/GLB/              -> 9 motor kurir (dibuat oleh buat_motor.py di folder itu)

Hasil:
    game/assets/models/motor/<jenis>_<n>.glb      motor kurir (disalin apa adanya)
    game/assets/models/pack/<nama>.glb           kendaraan, bangunan, properti, karakter
    game/assets/models/pack/karakter.json        data pose naik motor (posisi kepala untuk helm)
    game/assets/textures/pack/*.png              tekstur palet rumah (variasi warna atap)

File asli di folder sumber tidak diubah.

Jalankan dari folder repo:
    blender -b --factory-startup -P blender/impor_pack.py
    blender -b --factory-startup -P blender/impor_pack.py -- --cek   (plus gambar cek pose di scratch)

Aturan arah: semua model menghadap +Y Blender (= -Z Godot), berdiri di z = 0, skala nyata (meter).
"""

import json
import math
import os
import shutil
import sys

import bpy
from mathutils import Matrix, Vector

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.environ.get("QANTERIN_PACK", r"C:\Users\ADMIN\Documents\blender")
OUT = os.path.join(REPO, "game", "assets", "models", "pack")
OUT_MOTOR = os.path.join(REPO, "game", "assets", "models", "motor")
OUT_TEX = os.path.join(REPO, "game", "assets", "textures", "pack")
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
CEK = "--cek" in ARGS
CEK_DIR = os.environ.get("QANTERIN_CEK", os.path.join(REPO, "build_cek"))

MEN = os.path.join(SRC, "Animated Men Characters - Feb 2019", "Blends")
WOMEN = os.path.join(SRC, "Animated Women Characters - Feb 2019", "Blend")
BUILD = os.path.join(SRC, "Buildings pack - Aug 2017")
TRANS = os.path.join(SRC, "Public Transport Pack - Feb 2017", "Blends")
CARS = os.path.join(SRC, "Realistic Car Pack - Nov 2018", "Blends")
MOTOR = os.path.join(SRC, "Motorcycle - Des 2026")

# nama: (file, panjang target m, warna bodi bisa diganti?)
VEHICLES = {
    "mobil_sedan": (os.path.join(CARS, "NormalCar1.blend"), 4.3, True),
    "mobil_sedan2": (os.path.join(CARS, "NormalCar2.blend"), 4.3, True),
    "mobil_suv": (os.path.join(CARS, "SUV.blend"), 4.4, True),
    "mobil_sport": (os.path.join(CARS, "SportsCar.blend"), 4.3, True),
    "mobil_sport2": (os.path.join(CARS, "SportsCar2.blend"), 4.3, True),
    "mobil_taksi": (os.path.join(CARS, "Taxi.blend"), 4.3, False),
    "bus": (os.path.join(TRANS, "Bus.blend"), 8.0, False),
    "bus_sekolah": (os.path.join(TRANS, "SchoolBus.blend"), 8.0, False),
    "ambulans": (os.path.join(TRANS, "Ambulance.blend"), 5.4, False),
}

# nama: (file, ukuran tapak terbesar m). Bangunan asli menghadap -Y -> diputar 180 derajat.
# Flat/apartemen sengaja belum dipakai (untuk kota berikutnya).
BUILDINGS = {
    "rumah_1": ("House.blend", 9.0),
    "rumah_2": ("House2.blend", 9.0),
    "rumah_3": ("House3.blend", 9.0),
    "rumah_4": ("House4.blend", 10.0),
    "rumah_5": ("House5.blend", 10.0),
    "toko": ("Shop.blend", 10.0),
    "rumah_sakit": ("Hospital.blend", 17.0),
    "bank": ("Bank.blend", 17.0),
}

# nama: (file, tinggi target m, putaran Z derajat supaya muka menghadap +Y)
PROPS = {
    "lampu_lalin": (os.path.join(TRANS, "TrafficLight.blend"), 3.6, -90),
    "rambu_1": (os.path.join(TRANS, "TrafficSign1.blend"), 2.6, -90),
    "rambu_2": (os.path.join(TRANS, "TrafficSign2.blend"), 2.6, -90),
    "rambu_3": (os.path.join(TRANS, "TrafficSign3.blend"), 2.6, -90),
    "kerucut": (os.path.join(TRANS, "TrafficCone.blend"), 0.7, 0),
}

# nama: (file, tinggi badan m, awalan nama aksi)
CHARACTERS = {
    "pria_1": (os.path.join(MEN, "Male_Casual.blend"), 1.72, "Man"),
    "pria_2": (os.path.join(MEN, "Male_LongSleeve.blend"), 1.74, "Man"),
    "pria_3": (os.path.join(MEN, "Male_Shirt.blend"), 1.70, "Man"),
    "pria_4": (os.path.join(MEN, "Male_Suit.blend"), 1.72, "Man"),
    "wanita_1": (os.path.join(WOMEN, "Female_Casual.blend"), 1.64, "Female"),
    "wanita_2": (os.path.join(WOMEN, "Female_TankTop.blend"), 1.62, "Female"),
    "wanita_3": (os.path.join(WOMEN, "Female_Dress.blend"), 1.63, "Female"),
    "wanita_4": (os.path.join(WOMEN, "Female_Alternative.blend"), 1.65, "Female"),
}

# Pose naik motor dibuat per motor (Ride_<Motor>): condong badan diatur otomatis supaya tangan
# menggenggam setang motor itu; jenis motor menentukan posisi pijakan kaki.
RIDE_GROUPS = {"Matic": ["Matic_1", "Matic_2", "Matic_3"],
               "Bebek": ["Bebek_1", "Bebek_2", "Bebek_3"],
               "Sport": ["Sport_1", "Sport_2", "Sport_3"]}
# kaki: (maju dari jok, tinggi pijakan, jarak samping)
POLE_OUT = float(os.environ.get("QANTERIN_POLE_OUT", 0.25))
POLE_BACK = float(os.environ.get("QANTERIN_POLE_BACK", 0.45))
# Blender: jarak dari tengah, posisi longitudinal, tinggi permukaan (meter).
# Dek matic diukur dari profil dek; enam motor rangka terbuka mendapat pasak karet.
FOOTREST = {
    "Matic_1": (.137, .035, .372), "Matic_2": (.128, .04, .356), "Matic_3": (.175, -.015, .372),
    "Bebek_1": (.183, -.13, .405), "Bebek_2": (.19, -.15, .415), "Bebek_3": (.183, -.14, .403),
    "Sport_1": (.211, -.25, .485), "Sport_2": (.218, -.27, .495), "Sport_3": (.225, -.29, .51),
}


# ----------------------------------------------------------------------------- umum

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def deselect():
    for o in bpy.context.view_layer.objects:
        o.select_set(False)


def use_action(obj, action):
    """Pasang aksi (Blender 4.4+ butuh slot aksi juga)."""
    if obj.animation_data is None:
        obj.animation_data_create()
    obj.animation_data.action = action
    if action is not None and hasattr(obj.animation_data, "action_slot") and len(action.slots):
        obj.animation_data.action_slot = action.slots[0]


def open_blend(path):
    bpy.ops.wm.open_mainfile(filepath=path)
    if bpy.context.object and bpy.context.object.mode != "OBJECT":
        bpy.ops.object.mode_set(mode="OBJECT")
    # buang kamera, lampu & objek lain selain mesh/armature
    for o in list(bpy.data.objects):
        if o.type not in ("MESH", "ARMATURE"):
            bpy.data.objects.remove(o, do_unlink=True)


def _shader_color(m):
    """Warna & tekstur dari shader yang benar-benar dipakai (paket lama memakai Diffuse/Emission BSDF,
    yang tidak dikenali ekspor glTF sehingga tampil putih di Godot)."""
    nt = m.node_tree if m.use_nodes else None
    if nt is None:
        return tuple(m.diffuse_color), None, False
    outs = [n for n in nt.nodes if n.type == "OUTPUT_MATERIAL"]
    out = next((n for n in outs if n.is_active_output), outs[0] if outs else None)
    node = out.inputs["Surface"].links[0].from_node if out and out.inputs["Surface"].links else None
    while node is not None and node.type in ("MIX_SHADER", "ADD_SHADER"):
        ls = [l for i in node.inputs if i.type == "SHADER" for l in i.links]
        node = ls[0].from_node if ls else None
    if node is None:
        return tuple(m.diffuse_color), None, False
    key = "Base Color" if "Base Color" in node.inputs else ("Color" if "Color" in node.inputs else None)
    if key is None:
        return tuple(m.diffuse_color), None, False
    inp = node.inputs[key]
    image = None
    if inp.links and inp.links[0].from_node.type == "TEX_IMAGE":
        img = inp.links[0].from_node.image
        if img is not None and os.path.exists(bpy.path.abspath(img.filepath, library=img.library)):
            image = img
    return tuple(inp.default_value), image, node.type == "EMISSION"


def fix_materials(objs):
    """Ganti semua material jadi Principled BSDF sederhana dengan warna/tekstur aslinya."""
    done = set()
    for o in objs:
        for m in getattr(o.data, "materials", []):
            if m is None or m.name in done:
                continue
            done.add(m.name)
            col, image, emit = _shader_color(m)
            m.use_nodes = True
            nt = m.node_tree
            nt.nodes.clear()
            out = nt.nodes.new("ShaderNodeOutputMaterial")
            bsdf = nt.nodes.new("ShaderNodeBsdfPrincipled")
            nt.links.new(bsdf.outputs["BSDF"], out.inputs["Surface"])
            bsdf.inputs["Base Color"].default_value = (col[0], col[1], col[2], 1.0)
            bsdf.inputs["Roughness"].default_value = 0.8
            if image is not None:
                tex = nt.nodes.new("ShaderNodeTexImage")
                tex.image = image
                tex.interpolation = "Closest"
                nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
            if emit:
                bsdf.inputs["Emission Color"].default_value = (col[0], col[1], col[2], 1.0)
                bsdf.inputs["Emission Strength"].default_value = 1.0
            m.diffuse_color = (col[0], col[1], col[2], 1.0)


def bake_world(o):
    """Terapkan transform objek ke mesh (objek tanpa parent)."""
    o.data.transform(o.matrix_world)
    o.matrix_world = Matrix.Identity(4)


def bounds(objs):
    pts = [o.matrix_world @ v.co for o in objs for v in o.data.vertices]
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return lo, hi


def transform_all(objs, m):
    for o in objs:
        o.data.transform(m)


def export(path, objs, anim=False):
    deselect()
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    kw = dict(filepath=path, export_format="GLB", use_selection=True, export_yup=True,
              export_apply=False, export_animations=anim)
    if anim:
        kw.update(export_animation_mode="ACTIONS", export_force_sampling=True, export_def_bones=False)
    bpy.ops.export_scene.gltf(**kw)
    print("[Impor]", os.path.relpath(path, REPO))


def join(objs, name):
    deselect()
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1:
        bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    o.name = name
    o.data.name = name
    return o


def flat(o):
    for p in o.data.polygons:
        p.use_smooth = False


# ----------------------------------------------------------------------------- motor

def import_motors():
    os.makedirs(OUT_MOTOR, exist_ok=True)
    src = os.path.join(MOTOR, "GLB")
    for f in sorted(os.listdir(src)):
        if f.endswith(".glb"):
            shutil.copyfile(os.path.join(src, f), os.path.join(OUT_MOTOR, f.lower()))
            print("[Impor] motor", f.lower())


def cushion_surface(body, rootinv, seat):
    from mathutils.bvhtree import BVHTree
    transform = rootinv @ body.matrix_world
    verts = [transform @ v.co for v in body.data.vertices]
    faces = []
    for poly in body.data.polygons:
        mat = body.data.materials[poly.material_index]
        center = transform @ poly.center
        if (mat.name.split(".")[0] in ("Black", "Leather") and
                abs(center.y - seat.y) < .85 and abs(center.z - seat.z) < .22 and poly.normal.z > .25):
            faces.append(tuple(poly.vertices))
    return BVHTree.FromPolygons(verts, faces)


def seat_gap(cushion, seat, patch):
    contact = seat + sole(patch)
    start = Vector((contact.x, contact.y, seat.z + .24))
    hit = cushion.ray_cast(start, Vector((0, 0, -1)))[0]
    if hit is None:
        raise ValueError("Panggul di luar permukaan jok")
    return contact.z - hit.z


def motor_points():
    """Posisi jok & genggaman setang tiap motor (dari Motorcycles.blend)."""
    with bpy.data.libraries.load(os.path.join(MOTOR, "Blends", "Motorcycles.blend"), link=False) as (src, dst):
        dst.objects = [n for n in src.objects if n.endswith("_Seat") or n.endswith("_Grip") or n.endswith("_Handlebar") or n.endswith("_Body")
                       or n in sum(RIDE_GROUPS.values(), [])]
    objs = {o.name: o for o in dst.objects if o}
    for o in objs.values():
        bpy.context.scene.collection.objects.link(o)
    bpy.context.view_layer.update()
    pts = {}
    for name in sum(RIDE_GROUPS.values(), []):
        root = objs[name]
        rootinv = root.matrix_world.inverted()
        seat = rootinv @ objs[name + "_Seat"].matrix_world.translation
        g = objs[name + "_Grip"]
        grip = rootinv @ g.matrix_world.translation
        half = g.matrix_world.to_scale().x
        bar = objs[name + "_Handlebar"]
        pivot = rootinv @ bar.matrix_world.translation
        # Ambil kedua cincin karet dari mesh setang; pusat marker lama 5 mm ke dalam.
        frame = rootinv @ bar.matrix_world
        rubber = [frame @ v.co for v in bar.data.vertices]
        ring = [v.x for v in rubber if abs(v.x - half) < .065 and
                abs(math.hypot(v.y - grip.y, v.z - grip.z) - .03) < .001]
        if not ring:
            raise ValueError("Grip tidak ditemukan: " + name)
        half = (min(ring) + max(ring)) / 2
        # Ukur permukaan mesh tepat di bawah penanda pengemudi, termasuk jok bertingkat.
        body = objs[name + "_Body"]
        probe = body.matrix_world.inverted() @ (root.matrix_world @ (seat + Vector((0, 0, 0.3))))
        hit, point, _, _ = body.ray_cast(probe, Vector((0, 0, -1)))
        if not hit:
            raise ValueError("Permukaan jok tidak ditemukan: " + name)
        surface = rootinv @ (body.matrix_world @ point)
        fx, fy, fz = FOOTREST[name]
        if name.startswith("Matic"):
            heights = []
            for sign in (-1, 1):
                sample = Vector((sign * fx, fy, fz + .025))
                probe = body.matrix_world.inverted() @ (root.matrix_world @ sample)
                hit, point, _, _ = body.ray_cast(probe, Vector((0, 0, -1)))
                if not hit:
                    raise ValueError("Dek tidak ditemukan: " + name)
                heights.append((rootinv @ (body.matrix_world @ point)).z)
            if abs(heights[0] - heights[1]) > .001:
                raise ValueError("Dek asimetris: " + name)
            fz = sum(heights) / 2
        pts[name] = (surface, grip, half, surface.z - seat.z, (fx, fy, fz), pivot, cushion_surface(body, rootinv, seat))
    for o in objs.values():
        bpy.data.objects.remove(o, do_unlink=True)
    return pts


# ----------------------------------------------------------------------------- kendaraan

def import_vehicle(name, path, length, paint):
    reset()
    open_blend(path)
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    for o in meshes:
        o.parent = None
    bpy.context.view_layer.update()
    for o in meshes:
        bake_world(o)
    fix_materials(meshes)
    wheels = [o for o in meshes if "wheel" in o.name.lower()]
    body = [o for o in meshes if o not in wheels]

    def center(objs):
        lo, hi = bounds(objs)
        return (lo + hi) / 2

    front = [o for o in wheels if "front" in o.name.lower()]
    back = [o for o in wheels if "back" in o.name.lower()]
    d = center(front) - center(back)
    ang = math.atan2(d.y, d.x)
    rot = Matrix.Rotation(math.pi / 2 - ang, 4, "Z")      # arah depan -> +Y
    transform_all(meshes, rot)
    lo, hi = bounds(meshes)
    s = length / (hi.y - lo.y)
    transform_all(meshes, Matrix.Scale(s, 4))
    lo, hi = bounds(meshes)
    c = (lo + hi) / 2
    transform_all(meshes, Matrix.Translation((-c.x, -c.y, -lo.z)))

    b = join(body, name + "_Body")
    flat(b)
    if paint and b.data.materials:
        m = b.data.materials[0].copy()
        m.name = "Q_cat_mobil"
        b.data.materials[0] = m
    root = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(root)
    b.parent = root
    out = [root, b]
    for i, w in enumerate(sorted(wheels, key=lambda o: o.name)):
        lo, hi = bounds([w])
        c = (lo + hi) / 2
        w.data.transform(Matrix.Translation(-c))
        w.location = c
        kind = "Front" if w in front else "Back"
        w.name = f"{name}_Wheel{kind}{i}"
        w.parent = root
        flat(w)
        out.append(w)
    export(os.path.join(OUT, name + ".glb"), out)


# ----------------------------------------------------------------------------- bangunan & properti

def import_static(name, path, size, rot_deg, by_height=False):
    reset()
    open_blend(path)
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    for o in meshes:
        o.parent = None
    bpy.context.view_layer.update()
    for o in meshes:
        bake_world(o)
    fix_materials(meshes)
    transform_all(meshes, Matrix.Rotation(math.radians(rot_deg), 4, "Z"))
    lo, hi = bounds(meshes)
    dim = hi - lo
    s = size / (dim.z if by_height else max(dim.x, dim.y))
    transform_all(meshes, Matrix.Scale(s, 4))
    lo, hi = bounds(meshes)
    c = (lo + hi) / 2
    transform_all(meshes, Matrix.Translation((-c.x, -c.y, -lo.z)))
    o = join(meshes, name)
    flat(o)
    export(os.path.join(OUT, name + ".glb"), [o])
    lo, hi = bounds([o])
    print(f"[Impor]   ukuran {name}: {tuple(round(x, 1) for x in (hi - lo))}")


def copy_textures():
    os.makedirs(OUT_TEX, exist_ok=True)
    tex = os.path.join(BUILD, "Textures")
    for f in os.listdir(tex):
        if f.lower().endswith(".png"):
            shutil.copyfile(os.path.join(tex, f), os.path.join(OUT_TEX, f.lower()))


# ----------------------------------------------------------------------------- karakter

def _armature():
    return [o for o in bpy.data.objects if o.type == "ARMATURE"][0]


def _prepare_character(path, height, shirt_name):
    reset()
    open_blend(path)
    arm = _armature()
    arm.data.pose_position = "POSE"   # beberapa file tersimpan dalam mode Rest Position
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    fix_materials(meshes)
    for o in meshes:
        flat(o)
        for i, m in enumerate(o.data.materials):
            if m and m.name.split(".")[0] == "Shirt":
                c = m.copy()
                c.name = shirt_name
                o.data.materials[i] = c
    lo, hi = bounds(meshes)
    s = height / (hi.z - lo.z)
    arm.rotation_euler = (0, 0, math.pi)   # muka ke +Y
    arm.scale = (s, s, s)
    bpy.context.view_layer.update()
    return arm, meshes


def _keep_actions(arm, prefix, wanted):
    """Simpan aksi tertentu saja, ganti nama tanpa awalan (Man_Walk -> Walk)."""
    for a in list(bpy.data.actions):
        short = a.name.split("_", 1)[1] if a.name.startswith(prefix + "_") else a.name
        if short in wanted:
            a.name = short
            a.use_fake_user = True
        else:
            bpy.data.actions.remove(a)
    if arm.animation_data:
        use_action(arm, None)


def import_walker(name, path, height, prefix):
    arm, meshes = _prepare_character(path, height, "Q_baju")
    _keep_actions(arm, prefix, ("Walk", "Idle"))
    export(os.path.join(OUT, "warga_" + name + ".glb"), [arm] + meshes, anim=True)


def _world_bone(arm, bone, tail=False):
    pb = arm.pose.bones[bone]
    return arm.matrix_world @ (pb.tail if tail else pb.head)


def _head_info(arm, meshes):
    """Pusat & lebar kepala (verteks yang ikut tulang Head) di dunia, pose sekarang."""
    dg = bpy.context.evaluated_depsgraph_get()
    pts = []
    for o in meshes:
        g = o.vertex_groups.get("Head")
        if g is None:
            continue
        ev = o.evaluated_get(dg)
        me = ev.to_mesh()
        for v_src, v in zip(o.data.vertices, me.vertices):
            for ge in v_src.groups:
                if ge.group == g.index and ge.weight > 0.5:
                    pts.append(ev.matrix_world @ v.co)
        ev.to_mesh_clear()
    lo = Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts)))
    hi = Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))
    return (lo + hi) / 2, hi - lo


def _butt(arm, meshes, patch=None):
    """Titik terbawah pantat saat duduk (dunia)."""
    dg = bpy.context.evaluated_depsgraph_get()
    hips = _world_bone(arm, "Hips")
    best = None
    for o in meshes:
        ev = o.evaluated_get(dg)
        me = ev.to_mesh()
        for v in me.vertices:
            p = ev.matrix_world @ v.co
            weights = sum(g.weight for g in o.data.vertices[v.index].groups
                          if o.vertex_groups[g.group].name in ("Hips", "UpperLeg.L", "UpperLeg.R"))
            if weights > 0.5 and abs(p.x - hips.x) < 0.12 and abs(p.y - hips.y) < 0.12 and p.z > hips.z - 0.3:
                if patch is not None and abs(p.x - hips.x) < .085 and p.y <= hips.y + .02:
                    patch.append((o, v.index, p.z))
                if best is None or p.z < best.z:
                    best = p.copy()
        ev.to_mesh_clear()
    return Vector((hips.x, hips.y, best.z))


def _rotate_bone_world(arm, bone, angle, axis=Vector((1, 0, 0))):
    pb = arm.pose.bones[bone]
    head = pb.head.copy()   # ruang armature
    ax = (arm.matrix_world.inverted().to_3x3() @ axis).normalized()
    r = Matrix.Translation(head) @ Matrix.Rotation(angle, 4, ax) @ Matrix.Translation(-head)
    pb.matrix = r @ pb.matrix
    bpy.context.view_layer.update()


def sole_vertices(meshes, side):
    """Bekukan indeks bidang kontak dari sepatu dalam rest pose."""
    pts = []
    for obj in meshes:
        group = obj.vertex_groups.get("Foot." + side)
        if group is None:
            continue
        ev = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
        mesh = ev.to_mesh()
        for v in mesh.vertices:
            if any(g.group == group.index and g.weight > .5 for g in obj.data.vertices[v.index].groups):
                pts.append((obj, v.index, (ev.matrix_world @ v.co).z))
        ev.to_mesh_clear()
    low = min(z for _, _, z in pts)
    return [(obj, i) for obj, i, z in pts if z < low + .008]


def sole(vertices):
    points = []
    for obj in {obj for obj, _ in vertices}:
        ev = obj.evaluated_get(bpy.context.evaluated_depsgraph_get())
        mesh = ev.to_mesh()
        points.extend(ev.matrix_world @ mesh.vertices[i].co for src, i in vertices if src == obj)
        ev.to_mesh_clear()
    center = sum(points, Vector()) / len(points)
    center.z = min(v.z for v in points)
    return center


def pose_leg(arm, vertices, side, target, slope):
    foot = arm.pose.bones["Foot." + side]
    inv = arm.matrix_world.inverted()
    # Foot adalah kontrol IK independen di bawah Bone. LowerLeg sudah memiliki IK.
    # Memutar paha/betis manual akan ditimpa solver asli rig Quaternius.
    m = inv @ Matrix.Rotation(slope, 4, "X") @ arm.matrix_world @ foot.bone.matrix_local
    m.translation = foot.head.copy()
    foot.matrix = m
    bpy.context.view_layer.update()
    for _ in range(5):
        error = target - sole(vertices)
        if error.length < .0005:
            break
        m = foot.matrix.copy()
        m.translation += inv.to_3x3() @ error
        foot.matrix = m
        bpy.context.view_layer.update()



ARM_BONES = ("Shoulder", "UpperArm", "LowerArm")
HAND_BONES = ("Palm", "MiddleHand", "Fingers", "Thumb1", "Thumb2")
LEG_BONES = ("UpperLeg", "LowerLeg")


def _new_mat(name, hexcol, rough=0.8, emit=0.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    b = nt.nodes.new("ShaderNodeBsdfPrincipled")
    nt.links.new(b.outputs["BSDF"], out.inputs["Surface"])
    c = [int(hexcol[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    c = [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c] + [1.0]
    b.inputs["Base Color"].default_value = c
    b.inputs["Roughness"].default_value = rough
    if emit:
        b.inputs["Emission Color"].default_value = c
        b.inputs["Emission Strength"].default_value = emit
    m.diffuse_color = c
    return m


def _bone_of(o, poly):
    """Tulang dengan bobot terbesar untuk satu wajah mesh (nama tanpa .L/.R)."""
    total = {}
    names = {g.index: g.name for g in o.vertex_groups}
    for vi in poly.vertices:
        for ge in o.data.vertices[vi].groups:
            n = names.get(ge.group, "")
            total[n] = total.get(n, 0.0) + ge.weight
    if not total:
        return ""
    return max(total, key=total.get).split(".")[0]


def _courier_outfit(arm, meshes):
    """Baju pengantar makanan: jaket lengan panjang (Q_jaket) dua warna (bahu & manset abu tua),
    sarung tangan, dan celana panjang gelap."""
    glove = _new_mat("Q_sarung", "25272b", 0.7)
    accent = _new_mat("Q_jaket_aksen", "2e3238", 0.7)
    pants = _new_mat("Q_celana", "2a2f3b", 0.85)
    # tinggi dada untuk strip reflektor (pose diam)
    arm.data.pose_position = "REST"
    bpy.context.view_layer.update()
    mw = arm.matrix_world
    hips = mw @ arm.data.bones["Hips"].head_local
    neck = mw @ arm.data.bones["Neck"].head_local
    # bahu: di atas baris dada (pinggul -> leher > 0,74 pada karakter paket ini)
    yoke = hips.z + (neck.z - hips.z) * 0.76
    arm.data.pose_position = "POSE"
    bpy.context.view_layer.update()
    for o in meshes:
        me = o.data
        names = [m.name.split(".")[0] if m else "" for m in me.materials]
        idx = {}

        def slot(m):
            if m.name not in idx:
                me.materials.append(m)
                idx[m.name] = len(me.materials) - 1
            return idx[m.name]
        jacket = names.index("Q_jaket") if "Q_jaket" in names else None
        for p in me.polygons:
            cur = names[p.material_index] if p.material_index < len(names) else ""
            bone = _bone_of(o, p)
            if cur in ("Skin", "Shirt", "Q_jaket") and bone in ARM_BONES and jacket is not None:
                p.material_index = jacket                    # lengan panjang
            elif cur == "Skin" and bone in HAND_BONES:
                p.material_index = slot(glove)               # sarung tangan
            elif cur in ("Skin", "Pants", "Socks") and bone in LEG_BONES:
                p.material_index = slot(pants)               # celana panjang
            elif cur == "Pants":
                p.material_index = slot(pants)
            elif cur == "Skin" and bone in ("Torso", "Abdomen") and jacket is not None:
                p.material_index = jacket                    # tutup bahu/dada terbuka (tank top)
        # bahu & manset warna aksen
        if jacket is not None:
            for p in me.polygons:
                if p.material_index != jacket:
                    continue
                bone = _bone_of(o, p)
                z = (o.matrix_world @ p.center).z
                if bone in ("Torso", "Shoulder") and z > yoke:
                    p.material_index = slot(accent)
                elif bone == "LowerArm" and any(_bone_of(o, q) in HAND_BONES for q in _neighbors(me, p)):
                    p.material_index = slot(accent)


def _neighbors(me, poly):
    """Wajah yang berbagi verteks dengan poly (cukup untuk mesh kecil karakter)."""
    vs = set(poly.vertices)
    return [q for q in me.polygons if q.index != poly.index and vs.intersection(q.vertices)]


def _hand_center(arm, meshes, side):
    """Pusat telapak tangan (verteks yang ikut tulang tangan satu sisi), dunia, pose sekarang."""
    dg = bpy.context.evaluated_depsgraph_get()
    pts = []
    for o in meshes:
        groups = {o.vertex_groups[b + "." + side].index for b in HAND_BONES if (b + "." + side) in o.vertex_groups}
        if not groups:
            continue
        ev = o.evaluated_get(dg)
        me = ev.to_mesh()
        for v_src, v in zip(o.data.vertices, me.vertices):
            if sum(ge.weight for ge in v_src.groups if ge.group in groups) > 0.5:
                pts.append(ev.matrix_world @ v.co)
        ev.to_mesh_clear()
    return sum(pts, Vector()) / len(pts)


# Ubah koordinat Blender (x, y, z) -> Godot (x, z, -y).
TO_GODOT = Matrix(((1, 0, 0, 0), (0, 0, 1, 0), (0, -1, 0, 0), (0, 0, 0, 1)))


def import_rider(name, path, height, prefix, motors):
    arm, meshes = _prepare_character(path, height, "Q_jaket")
    _courier_outfit(arm, meshes)
    # kotak kepala saat diam (untuk helm), lalu diikutkan ke gerak tulang Head di tiap pose
    arm.data.pose_position = "REST"
    bpy.context.view_layer.update()
    soles = {side: sole_vertices(meshes, side) for side in ("L", "R")}
    head_c, head_s = _head_info(arm, meshes)
    head_rest = arm.matrix_world @ arm.data.bones["Head"].matrix_local
    helm_rest = Matrix.Translation(head_c) @ Matrix.Diagonal((head_s.x, head_s.y, head_s.z, 1.0))
    arm.data.pose_position = "POSE"
    bpy.context.view_layer.update()
    sit = [a for a in bpy.data.actions if a.name == prefix + "_Sitting"][0]
    if arm.animation_data is None:
        arm.animation_data_create()
    scene = bpy.context.scene
    info = {}
    made = []
    # Aksi Sitting dimulai berdiri lalu duduk: cari frame dengan pinggul paling rendah.
    use_action(arm, sit)
    sit_frame, low = 0, 1e9
    for fr in range(0, int(sit.frame_range[1]) + 1, 5):
        scene.frame_set(fr)
        z = _world_bone(arm, "Hips").z
        if z < low:
            sit_frame, low = fr, z
    for motor in sum(RIDE_GROUPS.values(), []):
        # mulai dari pose duduk bawaan
        use_action(arm, sit)
        for pb in arm.pose.bones:
            pb.matrix_basis = Matrix.Identity(4)
        scene.frame_set(sit_frame)
        bpy.context.view_layer.update()
        # bekukan pose duduk lalu lepas aksinya, supaya pose bisa diubah manual
        frozen = {pb.name: pb.matrix_basis.copy() for pb in arm.pose.bones}
        use_action(arm, None)
        for pb in arm.pose.bones:
            pb.matrix_basis = frozen[pb.name]
        bpy.context.view_layer.update()
        # geser karakter supaya pantat tepat di titik asal (= titik jok motor)
        arm.location = (0, 0, 0)
        bpy.context.view_layer.update()
        patch = []
        butt = _butt(arm, meshes, patch)
        low = min(z for _, _, z in patch)
        pelvis_patch = [(o, i) for o, i, z in patch if z < low + .008]
        arm.location = -butt
        bpy.context.view_layer.update()

        seat = motors[motor][0]
        # Target IK relatif terhadap titik kontak pada jok pengemudi.
        grip = motors[motor][1] - seat
        half = motors[motor][2]
        # pergelangan sedikit di belakang genggaman
        wrists = {"L": None, "R": None}
        for side in wrists:
            sx = 1.0 if _world_bone(arm, "UpperArm." + side).x > 0 else -1.0
            wrists[side] = grip + Vector((sx * half, -0.07, -0.01))
        reach = (arm.pose.bones["UpperArm.L"].length + arm.pose.bones["LowerArm.L"].length) * arm.scale.x * 0.97
        # condongkan badan ke depan sampai bahu cukup dekat dengan setang
        lean = 0.0
        for step in range(20):
            far = max((_world_bone(arm, "UpperArm." + s) - wrists[s]).length for s in wrists)
            if far <= reach:
                break
            _rotate_bone_world(arm, "Abdomen", -math.radians(2.5))
            lean += 2.5
        # kepala tetap memandang ke depan
        _rotate_bone_world(arm, "Neck", math.radians(lean * 0.75))
        # kaki di pijakan
        fx, fy, fz = motors[motor][4]
        slope = {"Matic_1": -.0345, "Matic_2": -.0179, "Matic_3": -.0286}.get(motor, 0)
        foot_targets = {}
        for side in ("L", "R"):
            sx = 1 if _world_bone(arm, "UpperLeg." + side).x > 0 else -1
            target = Vector((sx * fx, fy, fz)) - seat
            foot_targets[side] = target
            pose_leg(arm, soles[side], side, target, slope)
        # Setelah IK kaki, ukur kembali bantalan panggul yang sama, bukan paha/betis.
        for _ in range(6):
            gap = seat_gap(motors[motor][6], seat, pelvis_patch)
            if abs(gap) < .0005:
                break
            pelvis = arm.pose.bones["Body"]
            m = pelvis.matrix.copy()
            m.translation -= arm.matrix_world.inverted().to_3x3() @ Vector((0, 0, gap))
            pelvis.matrix = m
            bpy.context.view_layer.update()
            for side, target in foot_targets.items():
                pose_leg(arm, soles[side], side, target, slope)
        # tangan ke setang dengan IK sementara; target digeser sampai telapak tepat di genggaman
        targets = []
        iks = {}
        for side in ("L", "R"):
            t = bpy.data.objects.new("ik_" + side, None)
            scene.collection.objects.link(t)
            t.location = wrists[side]
            pole = bpy.data.objects.new("pole_" + side, None)
            scene.collection.objects.link(pole)
            sx = 1.0 if wrists[side].x > 0 else -1.0
            # siku menekuk ke belakang-bawah & sedikit ke luar (bukan maju ke depan)
            shoulder = _world_bone(arm, "UpperArm." + side)
            pole.location = shoulder + Vector((sx * POLE_OUT, -POLE_BACK, -0.45))
            c = arm.pose.bones["LowerArm." + side].constraints.new("IK")
            c.target = t
            c.pole_target = pole
            c.pole_angle = math.radians(-90 if sx > 0 else -90)
            c.chain_count = 2
            targets += [t, pole]
            iks[side] = t
        bpy.context.view_layer.update()
        # pilih sudut pole yang benar-benar membuat siku menunjuk ke pole (ke belakang-bawah)
        for side in ("L", "R"):
            c = [k for k in arm.pose.bones["LowerArm." + side].constraints if k.type == "IK"][-1]
            pole = c.pole_target
            best = None
            for ang in range(-180, 180, 15):
                c.pole_angle = math.radians(ang)
                bpy.context.view_layer.update()
                d = (_world_bone(arm, "LowerArm." + side) - pole.matrix_world.translation).length
                if best is None or d < best[0]:
                    best = (d, ang)
            c.pole_angle = math.radians(best[1])
        bpy.context.view_layer.update()
        pivot = motors[motor][5] - seat
        # Sampel setang pada lima sudut. Kepala, badan, kaki memakai satu pose.
        arm_names = [bone + "." + side for side in iks for bone in ("UpperArm", "LowerArm", "Palm")]
        samples = {}
        hand_errors = []
        palm_orient = {}
        for angle in (0, -.12, -.06, .06, .12):
            turn = Matrix.Rotation(angle, 3, "Z")
            for _ in range(12):
                for side, t in iks.items():
                    sx = 1 if wrists[side].x > 0 else -1
                    want = pivot + turn @ (grip + Vector((sx * half, 0, 0)) - pivot)
                    t.location += want - _hand_center(arm, meshes, side)
                bpy.context.view_layer.update()
                if angle:
                    for side in iks:
                        palm = arm.pose.bones["Palm." + side]
                        m = arm.matrix_world.inverted() @ Matrix.Rotation(angle, 4, "Z") @ palm_orient[side]
                        m.translation = palm.head.copy()
                        palm.matrix = m
                    bpy.context.view_layer.update()
            for side in iks:
                palm = arm.pose.bones["Palm." + side]
                if not angle:
                    palm_orient[side] = arm.matrix_world @ palm.matrix
                sx = 1 if wrists[side].x > 0 else -1
                want = pivot + turn @ (grip + Vector((sx * half, 0, 0)) - pivot)
                hand_errors.append((_hand_center(arm, meshes, side) - want).length)
            samples[angle] = {n: arm.pose.bones[n].matrix.copy() for n in arm_names}
        # Bakar basis pose; lima sampel lengan disisipkan setelah IK temporer dilepas.
        bpy.context.view_layer.objects.active = arm
        deselect()
        arm.select_set(True)
        bpy.ops.object.mode_set(mode="POSE")
        bpy.ops.pose.select_all(action="SELECT")
        bpy.ops.nla.bake(frame_start=0, frame_end=1, only_selected=False, visual_keying=True,
                         clear_constraints=False, use_current_action=False, bake_types={"POSE"})
        bpy.ops.object.mode_set(mode="OBJECT")
        act = arm.animation_data.action
        act.name = "Ride_" + motor
        act.use_fake_user = True
        made.append(act)
        for side in ("L", "R"):
            pb = arm.pose.bones["LowerArm." + side]
            for c in list(pb.constraints):
                if c.type == "IK" and c.target and c.target.name.startswith("ik_"):
                    pb.constraints.remove(c)
        bpy.context.view_layer.update()
        for frame, angle in enumerate((-.12, -.06, 0, .06, .12)):
            scene.frame_set(frame)
            for n in arm_names:
                pb = arm.pose.bones[n]
                pb.matrix = samples[angle][n]
                bpy.context.view_layer.update()
                for prop in ("location", "rotation_quaternion", "scale"):
                    pb.keyframe_insert(data_path=prop, frame=frame, group=n)
        scene.frame_set(2)
        print(f"[Fit] {name} {motor} jok={seat_gap(motors[motor][6], seat, pelvis_patch):.5f} tangan={max(hand_errors):.5f}")
        for side, target in foot_targets.items():
            error = (sole(soles[side]) - target).length
            if error > .002:
                raise ValueError(f"Kontak sepatu meleset {error:.4f} m: {name} {motor} {side}")
            print(f"[Kontak] {name} {motor} {side} {error:.5f}")
        head_pose = arm.matrix_world @ arm.pose.bones["Head"].matrix
        helm = TO_GODOT @ head_pose @ head_rest.inverted() @ helm_rest @ TO_GODOT.inverted()
        if CEK:
            _cek_render(name, motor, arm, motor, seat)
        for t in targets:
            bpy.data.objects.remove(t, do_unlink=True)
        # Godot: (x, y, z) Blender -> (x, z, -y)
        # matriks helm (kolom basis x, y, z lalu titik asal) di ruang kurir Godot
        cols = [helm.col[i][j] for i in range(4) for j in range(3)]
        info[motor] = {"helm": [round(x, 5) for x in cols], "lean": lean, "seat_height": round(motors[motor][3], 5), "footrest": [fx, fz, -fy]}
        print(f"[Impor]   {name} {motor}: condong {lean:.1f} derajat")

    for a in list(bpy.data.actions):
        if a not in made:
            bpy.data.actions.remove(a)
    use_action(arm, made[0])
    # pose sudah dibakar relatif ke lokasi armature saat itu (= -butt): kembalikan offset itu
    arm.location = -butt
    export(os.path.join(OUT, "kurir_" + name + ".glb"), [arm] + meshes, anim=True)
    return info


def _cek_render(name, group, arm, motor_name, seat):
    os.makedirs(CEK_DIR, exist_ok=True)
    scene = bpy.context.scene
    path = os.path.join(MOTOR, "GLB", motor_name + ".glb")
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    new = [o for o in bpy.data.objects if o not in before]
    for o in new:
        if o.parent is None:
            o.location -= seat
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    scene.collection.objects.link(cam)
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = 2.6
    for view, loc in (("samping", Vector((3.5, 0.1, 0.0))), ("serong", Vector((2.5, 2.2, 0.8)))):
        cam.location = loc
        cam.rotation_euler = (Vector((0, 0.1, -0.1)) - loc).to_track_quat("-Z", "Y").to_euler()
        scene.camera = cam
        scene.render.engine = "BLENDER_WORKBENCH"
        scene.display.shading.color_type = "MATERIAL"
        scene.render.resolution_x = scene.render.resolution_y = 500
        scene.render.filepath = os.path.join(CEK_DIR, f"{name}_{group}_{view}.png")
        bpy.ops.render.render(write_still=True)
    bpy.data.objects.remove(cam, do_unlink=True)
    for o in new:
        bpy.data.objects.remove(o, do_unlink=True)


# ----------------------------------------------------------------------------- utama

def main():
    os.makedirs(OUT, exist_ok=True)
    only = [a for a in ARGS if not a.startswith("--")]

    def want(part):
        return not only or part in only

    if want("motor"):
        import_motors()
    if want("kendaraan"):
        for name, (path, length, paint) in VEHICLES.items():
            import_vehicle(name, path, length, paint)
    if want("bangunan"):
        for name, (f, size) in BUILDINGS.items():
            import_static(name, os.path.join(BUILD, "Blends", f), size, 180)
        copy_textures()
    if want("properti"):
        for name, (path, h, rot) in PROPS.items():
            import_static(name, path, h, rot, by_height=True)
    if want("karakter") or want("kurir"):
        reset()
        motors = motor_points()
        data = {}
        for name, (path, h, prefix) in CHARACTERS.items():
            if want("karakter"):
                import_walker(name, path, h, prefix)
            data[name] = import_rider(name, path, h, prefix, motors)
        with open(os.path.join(OUT, "karakter.json"), "w", encoding="utf-8") as f:
            json.dump(data, f, indent=1)
    print("[Impor] selesai")


main()
