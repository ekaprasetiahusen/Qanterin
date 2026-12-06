"""
Qanterin - pembuat aset low-poly otomatis.

Jalankan dari folder repo (Qanterin):
    blender -b --factory-startup -P blender/buat_aset.py

Hasil:
    blender/qanterin_aset.blend        -> file sumber (bisa dibuka & diedit di Blender)
    game/assets/models/<nama>.glb      -> diimpor otomatis oleh Godot

Aturan koordinat (Blender): Z ke atas, bagian DEPAN aset menghadap +Y.
Setelah ekspor glTF, +Y Blender menjadi -Z di Godot (arah "maju" Godot).
Titik origin setiap aset ada di tanah (z = 0), di tengah aset.
"""

import math
import os

import bpy
from mathutils import Matrix

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(REPO, "game", "assets", "models")
BLEND_PATH = os.path.join(REPO, "blender", "qanterin_aset.blend")

# ------------------------------------------------------------------ palet warna
# Palet orisinal Qanterin (hex sRGB).
PALET = {
    "oranye": "ff7a1a",
    "kuning": "ffd21f",
    "krem": "fff3d6",
    "krem_gelap": "f2e2c4",
    "putih_motor": "f4efe6",
    "hitam": "1e1e24",
    "abu": "8a8f98",
    "abu_gelap": "3d3f45",
    "biru_celana": "2b3a67",
    "kulit": "e0a878",
    "kaca": "bfe4ff",
    "kayu": "a0643c",
    "kayu_gelap": "6b3f24",
    "genteng": "c0563a",
    "atap_warung": "b5402f",
    "dinding_rumah": "9cc8f0",
    "garis_jalan": "f0e6c0",
    "batang": "7a4a2a",
    "daun": "4caf50",
    "daun_muda": "7ccf5a",
    "visor": "2a3550",
}

_materials = {}


def srgb_to_linear(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def mat(name):
    """Material sederhana (Principled BSDF) dari palet."""
    if name in _materials:
        return _materials[name]
    h = PALET[name]
    rgb = [srgb_to_linear(int(h[i:i + 2], 16) / 255.0) for i in (0, 2, 4)]
    m = bpy.data.materials.new("Q_" + name)  # Blender 5.x: node material otomatis aktif
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*rgb, 1.0)
    bsdf.inputs["Roughness"].default_value = 0.85
    m.diffuse_color = (*rgb, 1.0)
    _materials[name] = m
    return m


# ------------------------------------------------------------------ bantuan bentuk

def _finish(obj, name, material, coll):
    obj.name = name
    obj.data.materials.clear()
    obj.data.materials.append(mat(material))
    for c in list(obj.users_collection):
        c.objects.unlink(obj)
    coll.objects.link(obj)
    return obj


def box(coll, name, size, loc, material, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1.0)
    o = bpy.context.active_object
    o.data.transform(Matrix.Diagonal((size[0], size[1], size[2], 1.0)))
    o.location = loc
    o.rotation_euler = [math.radians(a) for a in rot]
    return _finish(o, name, material, coll)


def cylinder(coll, name, radius, depth, loc, material, rot=(0, 0, 0), verts=12):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=radius, depth=depth)
    o = bpy.context.active_object
    o.location = loc
    o.rotation_euler = [math.radians(a) for a in rot]
    return _finish(o, name, material, coll)


def ico(coll, name, radius, loc, material, scale=(1, 1, 1)):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=radius)
    o = bpy.context.active_object
    o.data.transform(Matrix.Diagonal((scale[0], scale[1], scale[2], 1.0)))
    o.location = loc
    return _finish(o, name, material, coll)


def pyramid(coll, name, radius, depth, loc, material, scale=(1, 1, 1)):
    bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=radius, radius2=0.0, depth=depth)
    o = bpy.context.active_object
    o.data.transform(Matrix.Rotation(math.radians(45), 4, "Z"))
    o.data.transform(Matrix.Diagonal((scale[0], scale[1], scale[2], 1.0)))
    o.location = loc
    return _finish(o, name, material, coll)


def new_collection(name):
    coll = bpy.data.collections.new(name)
    bpy.context.scene.collection.children.link(coll)
    return coll


# ------------------------------------------------------------------ aset

def buat_motor():
    c = new_collection("motor")
    for i, y in enumerate((-0.65, 0.65)):
        cylinder(c, f"roda_{i}", 0.3, 0.16, (0, y, 0.3), "hitam", rot=(0, 90, 0), verts=14)
        cylinder(c, f"velg_{i}", 0.15, 0.18, (0, y, 0.3), "abu", rot=(0, 90, 0), verts=10)
    box(c, "dek", (0.42, 0.9, 0.12), (0, 0.0, 0.42), "putih_motor")
    box(c, "bodi_belakang", (0.46, 0.75, 0.38), (0, -0.38, 0.66), "putih_motor")
    box(c, "list_oranye", (0.48, 0.77, 0.08), (0, -0.38, 0.55), "oranye")
    box(c, "jok", (0.38, 0.62, 0.1), (0, -0.3, 0.9), "hitam")
    box(c, "tameng_depan", (0.46, 0.16, 0.75), (0, 0.56, 0.78), "putih_motor", rot=(-15, 0, 0))
    box(c, "spakbor", (0.24, 0.45, 0.06), (0, 0.65, 0.66), "oranye")
    cylinder(c, "stang_tiang", 0.04, 0.6, (0, 0.62, 1.05), "abu", rot=(-15, 0, 0), verts=8)
    box(c, "setang", (0.72, 0.06, 0.06), (0, 0.6, 1.33), "hitam")
    box(c, "lampu", (0.2, 0.06, 0.14), (0, 0.67, 1.08), "kuning")
    # tas antar khas Qanterin
    box(c, "tas", (0.56, 0.5, 0.5), (0, -0.62, 1.17), "oranye")
    box(c, "tas_garis", (0.58, 0.52, 0.09), (0, -0.62, 1.2), "krem")
    box(c, "tas_tutup", (0.6, 0.54, 0.05), (0, -0.62, 1.44), "kuning")
    return c


def buat_kurir():
    """Kurir dalam pose duduk, origin sama dengan motor (dipasang di atas motor)."""
    c = new_collection("kurir")
    for side, x in (("k", -0.12), ("n", 0.12)):
        box(c, f"paha_{side}", (0.15, 0.42, 0.15), (x, -0.05, 0.98), "biru_celana")
        box(c, f"betis_{side}", (0.14, 0.14, 0.42), (x * 1.2, 0.18, 0.72), "biru_celana")
        box(c, f"sepatu_{side}", (0.15, 0.24, 0.1), (x * 1.2, 0.24, 0.5), "hitam")
        box(c, f"lengan_{side}", (0.11, 0.74, 0.11), (x * 2.2, 0.22, 1.38), "oranye", rot=(-10, 0, 0))
        box(c, f"tangan_{side}", (0.1, 0.1, 0.1), (x * 2.6, 0.58, 1.33), "kulit")
    box(c, "badan", (0.42, 0.26, 0.55), (0, -0.2, 1.3), "oranye")
    box(c, "rompi_garis", (0.43, 0.27, 0.07), (0, -0.2, 1.35), "kuning")
    box(c, "leher", (0.12, 0.12, 0.08), (0, -0.17, 1.6), "kulit")
    ico(c, "helm", 0.19, (0, -0.17, 1.76), "kuning", scale=(1, 1.05, 0.9))
    box(c, "visor", (0.26, 0.06, 0.12), (0, 0.0, 1.74), "visor")
    return c


def buat_warung():
    c = new_collection("warung")
    box(c, "dinding", (10, 8, 3.5), (0, 0, 1.75), "krem_gelap")
    box(c, "jendela_jual", (6.5, 0.1, 1.6), (0, 4.0, 2.1), "kayu_gelap")
    box(c, "meja", (8, 1.2, 1.1), (0, 4.6, 0.55), "kayu")
    box(c, "meja_atas", (8.3, 1.4, 0.12), (0, 4.6, 1.16), "kayu_gelap")
    box(c, "atap", (10.6, 8.6, 0.4), (0, 0, 3.7), "atap_warung")
    stripes = 6
    w = 10.0 / stripes
    for i in range(stripes):
        x = -5.0 + w / 2.0 + i * w
        warna = "oranye" if i % 2 == 0 else "krem"
        box(c, f"tenda_{i}", (w, 2.4, 0.12), (x, 5.05, 3.25), warna, rot=(18, 0, 0))
    box(c, "papan_nama", (6.2, 0.3, 1.4), (0, 4.1, 4.65), "oranye")
    box(c, "papan_bingkai", (6.5, 0.25, 1.6), (0, 4.05, 4.65), "kuning")
    for i, x in enumerate((-2.5, 0.0, 2.5)):
        cylinder(c, f"kursi_{i}", 0.25, 0.7, (x, 5.8, 0.35), "kayu", verts=8)
    box(c, "panci", (0.7, 0.7, 0.5), (-3.0, 4.6, 1.47), "abu")
    return c


def buat_rumah():
    c = new_collection("rumah")
    box(c, "dinding", (9, 8, 3.4), (0, 0, 1.7), "dinding_rumah")
    box(c, "fondasi", (9.4, 8.4, 0.3), (0, 0, 0.15), "abu")
    pyramid(c, "atap", 7.4, 3.0, (0, 0, 4.9), "genteng", scale=(1.0, 0.92, 1.0))
    box(c, "pintu", (1.4, 0.12, 2.3), (0, 4.02, 1.45), "kayu")
    box(c, "gagang", (0.12, 0.08, 0.12), (0.45, 4.1, 1.4), "kuning")
    for i, x in enumerate((-2.8, 2.8)):
        box(c, f"jendela_{i}", (1.6, 0.12, 1.2), (x, 4.02, 2.0), "kaca")
        box(c, f"kusen_{i}", (1.8, 0.1, 1.4), (x, 4.0, 2.0), "krem")
    box(c, "teras", (2.6, 1.2, 0.2), (0, 4.6, 0.1), "abu")
    cylinder(c, "tiang_kotak_surat", 0.05, 1.0, (3.8, 5.3, 0.5), "kayu_gelap", verts=6)
    box(c, "kotak_surat", (0.4, 0.3, 0.3), (3.8, 5.3, 1.1), "oranye")
    return c


def buat_jalan():
    """Satu ubin jalan 8 x 8 m, garis putus-putus searah sumbu Y."""
    c = new_collection("jalan")
    box(c, "aspal", (8, 8, 0.02), (0, 0, 0.01), "abu_gelap")
    box(c, "garis_tengah", (0.25, 3.2, 0.006), (0, 0, 0.023), "garis_jalan")
    for i, x in enumerate((-3.75, 3.75)):
        box(c, f"garis_tepi_{i}", (0.18, 8, 0.006), (x, 0, 0.023), "garis_jalan")
    return c


def buat_pohon():
    c = new_collection("pohon")
    cylinder(c, "batang", 0.25, 2.0, (0, 0, 1.0), "batang", verts=7)
    ico(c, "daun_bawah", 1.6, (0, 0, 2.9), "daun", scale=(1, 1, 0.85))
    ico(c, "daun_atas", 1.1, (0.2, -0.1, 4.0), "daun_muda")
    return c


# ------------------------------------------------------------------ gabung & ekspor

def join_collection(coll):
    """Gabung semua bagian jadi satu mesh (lebih ringan untuk HP)."""
    objs = [o for o in coll.objects if o.type == "MESH"]
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    joined = bpy.context.view_layer.objects.active
    joined.name = coll.name
    joined.data.name = coll.name
    return joined


def export_glb(obj):
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    path = os.path.join(OUT_DIR, obj.name + ".glb")
    bpy.ops.export_scene.gltf(
        filepath=path,
        export_format="GLB",
        use_selection=True,
        export_apply=True,
        export_yup=True,
        export_texcoords=True,
        export_normals=True,
    )
    tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
    print(f"[Qanterin] ekspor {os.path.basename(path)}  ({tris} segitiga)")


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    os.makedirs(OUT_DIR, exist_ok=True)
    builders = [buat_motor, buat_kurir, buat_warung, buat_rumah, buat_jalan, buat_pohon]
    spacing = 14.0
    for i, build in enumerate(builders):
        coll = build()
        obj = join_collection(coll)
        export_glb(obj)
        obj.location.x = i * spacing  # dijejer rapi di file .blend
    bpy.ops.wm.save_as_mainfile(filepath=BLEND_PATH)
    print("[Qanterin] tersimpan:", BLEND_PATH)


main()
