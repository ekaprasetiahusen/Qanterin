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

import bmesh
import bpy
from mathutils import Matrix, Vector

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
    # bisa diganti warnanya oleh skin di game:
    "cat_bodi": "f4efe6",
    "jaket": "ff7a1a",
    "cat_helm": "ffd21f",
    "cat_tas": "ff7a1a",
    "cat_knalpot": "b8bec7",
    "neon": "2ef2ff",
    "baju": "3aa856",
    "cat_mobil": "e0392b",
    "rambut": "2a1a10",
    "lampu_rem": "d62828",
    "lampu_jalan": "fff2b0",
    "papan_tulis": "2f4a3a",
    "pipi": "ff9a8a",
    "mata": "1e1e24",
    "alis": "2a1a10",
    "mulut": "7a2e2e",
    "putih": "ffffff",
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
    if name in ("neon", "lampu_jalan"):
        bsdf.inputs["Emission Color"].default_value = (*rgb, 1.0)
        bsdf.inputs["Emission Strength"].default_value = 2.0
    m.diffuse_color = (*rgb, 1.0)
    _materials[name] = m
    return m


# ------------------------------------------------------------------ bantuan bentuk
# Gaya "membulat": setiap aset punya tingkat tumpul sudut (lihat GAYA di main()).
# w = lebar bevel maksimum (m), seg = jumlah segmen bevel (0 = kotak tajam).
STYLE = {"w": 0.0, "seg": 0}


def _smooth(o, sharp_deg=40.0):
    """Permukaan halus, tapi sudut yang tajam (> sharp_deg) tetap tegas."""
    for p in o.data.polygons:
        p.use_smooth = True
    o.data.set_sharp_from_angle(angle=math.radians(sharp_deg))


def _bevel(o, size, radius=None, segments=None):
    """Tumpulkan sudut kotak sesuai STYLE (atau radius/segments khusus), langsung diterapkan."""
    if radius is None:
        if STYLE["seg"] <= 0 or STYLE["w"] <= 0.0:
            return
        width = min(STYLE["w"], min(size) * 0.3)
        segments = STYLE["seg"]
    else:
        width = min(radius, min(size) * 0.48)
    mod = o.modifiers.new("tumpul", "BEVEL")
    mod.width = width
    mod.segments = segments
    mod.limit_method = "NONE"
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.modifier_apply(modifier=mod.name)
    _smooth(o, 40.0 if segments >= 3 else 50.0)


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
    _bevel(o, size)
    o.location = loc
    o.rotation_euler = [math.radians(a) for a in rot]
    return _finish(o, name, material, coll)


def rbox(coll, name, size, loc, material, radius, rot=(0, 0, 0), segments=4):
    """Kotak membulat dengan jari-jari sudut tertentu (kepala, rambut)."""
    bpy.ops.mesh.primitive_cube_add(size=1.0)
    o = bpy.context.active_object
    o.data.transform(Matrix.Diagonal((size[0], size[1], size[2], 1.0)))
    _bevel(o, size, radius, segments)
    o.location = loc
    o.rotation_euler = [math.radians(a) for a in rot]
    return _finish(o, name, material, coll)


def cylinder(coll, name, radius, depth, loc, material, rot=(0, 0, 0), verts=12):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=radius, depth=depth)
    o = bpy.context.active_object
    if STYLE["seg"] > 0:
        _smooth(o, 50.0)   # sisi tabung halus, tutupnya tetap tegas
    o.location = loc
    o.rotation_euler = [math.radians(a) for a in rot]
    return _finish(o, name, material, coll)


def ico(coll, name, radius, loc, material, scale=(1, 1, 1)):
    round_style = STYLE["seg"] > 0
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=2 if round_style else 1, radius=radius)
    o = bpy.context.active_object
    o.data.transform(Matrix.Diagonal((scale[0], scale[1], scale[2], 1.0)))
    if round_style:
        _smooth(o, 80.0)
    o.location = loc
    return _finish(o, name, material, coll)


def sphere(coll, name, radius, loc, material, scale=(1, 1, 1), segments=14, rings=8):
    """Bola halus (kepala, tangan, mata)."""
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segments, ring_count=rings, radius=radius)
    o = bpy.context.active_object
    o.data.transform(Matrix.Diagonal((scale[0], scale[1], scale[2], 1.0)))
    _smooth(o, 80.0)
    o.location = loc
    return _finish(o, name, material, coll)


def limb(coll, name, p1, p2, radius, material):
    """Lengan/kaki berbentuk kapsul lonjong dari titik p1 ke p2."""
    a, b = Vector(p1), Vector(p2)
    axis = b - a
    half = axis.length / 2.0 + radius * 0.6
    bpy.ops.mesh.primitive_uv_sphere_add(segments=10, ring_count=8, radius=1.0)
    o = bpy.context.active_object
    o.data.transform(Matrix.Diagonal((radius, radius, half, 1.0)))
    _smooth(o, 80.0)
    o.rotation_mode = "QUATERNION"
    o.rotation_quaternion = Vector((0, 0, 1)).rotation_difference(axis.normalized())
    o.location = (a + b) / 2.0
    return _finish(o, name, material, coll)


def dome(coll, name, radius, center, material, scale=(1, 1, 1), keep=None):
    """Cangkang helm/topi: bola yang bagian bawah/depannya dibuang (wajah tetap terlihat).
    keep(x, y, z) -> True untuk titik (relatif pusat, sebelum skala) yang dipertahankan."""
    bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=10, radius=radius)
    o = bpy.context.active_object
    if keep is not None:
        bm = bmesh.new()
        bm.from_mesh(o.data)
        drop = [v for v in bm.verts if not keep(v.co.x, v.co.y, v.co.z)]
        bmesh.ops.delete(bm, geom=drop, context="VERTS")
        bm.to_mesh(o.data)
        bm.free()
    o.data.transform(Matrix.Diagonal((scale[0], scale[1], scale[2], 1.0)))
    _smooth(o, 80.0)
    o.location = center
    return _finish(o, name, material, coll)


def wajah(coll, center, r, hair="pendek"):
    """Kepala kotak-membulat (tidak terlalu bundar) dengan wajah rata & mulus:
    mata, kilau, alis, dan senyum hanya sedikit timbul (tanpa garis tepi di game).
    r = ukuran kepala (0.17 = kurir). hair: "pendek" (muat di dalam helm) atau "jambul"."""
    cx, cy, cz = center
    k = r / 0.17
    rbox(coll, "kepala", (0.29 * k, 0.27 * k, 0.30 * k), center, "kulit", 0.1 * k)
    front = cy + 0.135 * k
    for side, s in (("k", -1), ("n", 1)):
        ex = cx + s * 0.056 * k
        sphere(coll, f"mata_{side}", 0.028 * k, (ex, front - 0.004 * k, cz), "mata",
               scale=(0.72, 0.3, 1.05), segments=10, rings=6)
        sphere(coll, f"kilau_{side}", 0.008 * k, (ex + 0.008 * k, front - 0.0005 * k, cz + 0.011 * k), "putih",
               scale=(1, 0.35, 1), segments=6, rings=4)
        rbox(coll, f"alis_{side}", (0.05 * k, 0.012 * k, 0.012 * k), (ex, front - 0.004 * k, cz + 0.05 * k), "alis",
             0.005 * k, rot=(0, 0, 0), segments=2)   # alis lurus = tenang & ramah
        sphere(coll, f"telinga_{side}", 0.034 * k, (cx + s * 0.146 * k, cy, cz - 0.005 * k), "kulit",
               scale=(0.45, 0.8, 1), segments=8, rings=6)
    sphere(coll, "mulut", 0.02 * k, (cx, front - 0.003 * k, cz - 0.068 * k), "mulut",
           scale=(1.7, 0.25, 0.4), segments=8, rings=4)

    # Rambut dasar: tudung halus mengikuti kepala (cukup tipis supaya muat di dalam helm & topi).
    sphere(coll, "rambut", 0.158 * k, (cx, cy - 0.04 * k, cz + 0.04 * k), "rambut", scale=(0.97, 0.97, 0.8),
           segments=16, rings=10)
    for side, s in (("k", -1), ("n", 1)):
        rbox(coll, f"cambang_{side}", (0.025 * k, 0.06 * k, 0.08 * k), (cx + s * 0.142 * k, cy - 0.01 * k, cz + 0.035 * k),
             "rambut", 0.01 * k, segments=2)
    if hair == "jambul":
        # Rambut jabrik modern: ujung-ujung runcing disisir ke depan-atas, sedikit menyamping.
        rows = (
            (-0.03, 0.15, -62, (-0.085, -0.028, 0.03, 0.088)),
            (-0.1, 0.175, -45, (-0.06, 0.0, 0.06)),
            (-0.18, 0.17, -25, (-0.035, 0.035)),
        )
        n = 0
        for y, z, tilt, xs in rows:
            for x in xs:
                pyramid(coll, f"jabrik_{n}", 0.085 * k, 0.15 * k, (cx + x * k, front + y * k, cz + z * k), "rambut")
                o = coll.objects[f"jabrik_{n}"]
                o.rotation_euler = (math.radians(tilt), math.radians(x * 120), math.radians(8))
                n += 1
    else:
        # Poni pendek menyamping (muat di bawah helm).
        for i, x in enumerate((-0.06, 0.0, 0.058)):
            rbox(coll, f"poni_{i}", (0.07 * k, 0.04 * k, 0.045 * k), (cx + x * k, front - 0.03 * k, cz + (0.085 + i * 0.006) * k),
                 "rambut", 0.018 * k, rot=(-18, 0, 14), segments=2)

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

# --- Motor & kurir -------------------------------------------------------------
# Semua motor memakai titik pasang yang sama (dalam meter, Blender):
#   ujung setang  x = +-0.36, y = 0.60, z = 1.33
#   kepala kurir  (0, -0.17, 1.76)
#   tas antar     (0, -0.62, 1.17)
#   kaca depan    (0, 0.66, 1.5)
# Jadi semua aksesoris cocok di semua motor.
# Material bernama "cat_*" dan "jaket" bisa diganti warnanya oleh game (skin).

# Roda dibuat terpisah (satu roda, pusat di titik asal) supaya bisa berputar di game.
# Game memasangnya di (0, radius, +-0.65).

def _roda_satu(c, radius, velg):
    cylinder(c, "ban", radius, 0.16, (0, 0, 0), "hitam", rot=(0, 90, 0), verts=14)
    cylinder(c, "velg", radius * 0.5, 0.18, (0, 0, 0), velg, rot=(0, 90, 0), verts=10)
    for i in range(3):  # jari-jari, supaya putarannya kelihatan
        box(c, f"jari_{i}", (0.17, radius * 1.7, 0.04), (0, 0, 0), velg, rot=(i * 60, 0, 0))


def buat_roda_standar():
    c = new_collection("roda_standar")
    _roda_satu(c, 0.3, "abu")
    return c


def buat_roda_bebek():
    c = new_collection("roda_bebek")
    _roda_satu(c, 0.32, "krem")
    return c


def buat_roda_listrik():
    c = new_collection("roda_listrik")
    _roda_satu(c, 0.3, "neon")
    return c


def _setang(c):
    cylinder(c, "stang_tiang", 0.04, 0.6, (0, 0.62, 1.05), "abu", rot=(-15, 0, 0), verts=8)
    box(c, "setang", (0.72, 0.06, 0.06), (0, 0.6, 1.33), "hitam")


def buat_motor_matic():
    c = new_collection("motor_matic")
    box(c, "dek", (0.42, 0.9, 0.12), (0, 0.0, 0.42), "cat_bodi")
    box(c, "bodi_belakang", (0.46, 0.75, 0.38), (0, -0.38, 0.66), "cat_bodi")
    box(c, "list_aksen", (0.48, 0.77, 0.08), (0, -0.38, 0.55), "oranye")
    box(c, "jok", (0.38, 0.62, 0.1), (0, -0.3, 0.9), "hitam")
    box(c, "tameng_depan", (0.46, 0.16, 0.75), (0, 0.56, 0.78), "cat_bodi", rot=(-15, 0, 0))
    box(c, "spakbor", (0.24, 0.45, 0.06), (0, 0.65, 0.66), "oranye")
    box(c, "lampu", (0.2, 0.06, 0.14), (0, 0.67, 1.08), "kuning")
    box(c, "rak", (0.4, 0.45, 0.05), (0, -0.62, 0.9), "hitam")
    _setang(c)
    return c


def buat_motor_bebek():
    c = new_collection("motor_bebek")
    box(c, "rangka", (0.12, 1.1, 0.1), (0, 0.0, 0.55), "abu_gelap", rot=(8, 0, 0))
    box(c, "tangki", (0.4, 0.55, 0.36), (0, -0.2, 0.7), "cat_bodi")
    box(c, "tameng_kaki", (0.36, 0.1, 0.45), (0, 0.35, 0.62), "cat_bodi", rot=(-10, 0, 0))
    box(c, "jok_panjang", (0.36, 0.85, 0.1), (0, -0.28, 0.92), "hitam")
    for side, x in (("k", -0.1), ("n", 0.1)):
        cylinder(c, f"garpu_{side}", 0.035, 0.85, (x, 0.62, 0.72), "abu", rot=(-20, 0, 0), verts=6)
    cylinder(c, "lampu_bulat", 0.12, 0.1, (0, 0.7, 1.12), "kuning", rot=(90, 0, 0), verts=12)
    box(c, "spakbor_depan", (0.2, 0.4, 0.05), (0, 0.68, 0.7), "cat_bodi")
    box(c, "spakbor_belakang", (0.22, 0.5, 0.06), (0, -0.66, 0.7), "cat_bodi")
    box(c, "rak", (0.4, 0.5, 0.05), (0, -0.62, 0.9), "abu")
    _setang(c)
    return c


def buat_motor_listrik():
    c = new_collection("motor_listrik")

    box(c, "bodi", (0.42, 1.25, 0.28), (0, -0.05, 0.6), "cat_bodi", rot=(4, 0, 0))
    box(c, "baterai", (0.3, 0.45, 0.22), (0, -0.05, 0.42), "abu_gelap")
    box(c, "garis_neon", (0.44, 1.2, 0.04), (0, -0.05, 0.48), "neon")
    box(c, "kepala", (0.44, 0.3, 0.55), (0, 0.55, 0.88), "cat_bodi", rot=(-25, 0, 0))
    box(c, "lampu_neon", (0.34, 0.05, 0.06), (0, 0.72, 1.02), "neon")
    box(c, "jok", (0.36, 0.6, 0.08), (0, -0.3, 0.86), "hitam")
    box(c, "rak", (0.4, 0.5, 0.05), (0, -0.62, 0.9), "hitam")
    _setang(c)
    return c


def buat_kurir():
    """Kurir gaya chibi, pose duduk, kedua tangan memegang ujung setang (x +-0.36, y 0.6, z 1.33).
    Helm/topi adalah item terpisah; kepala juga terpisah (kurir_kepala) supaya bisa menoleh."""
    c = new_collection("kurir")
    for side, s in (("k", -1), ("n", 1)):
        limb(c, f"paha_{side}", (s * 0.12, -0.24, 0.99), (s * 0.15, 0.13, 1.0), 0.085, "biru_celana")
        limb(c, f"betis_{side}", (s * 0.15, 0.15, 0.98), (s * 0.17, 0.22, 0.61), 0.075, "biru_celana")
        box(c, f"sepatu_{side}", (0.14, 0.25, 0.11), (s * 0.17, 0.27, 0.54), "hitam")
        limb(c, f"lengan_atas_{side}", (s * 0.22, -0.17, 1.49), (s * 0.29, 0.13, 1.37), 0.07, "jaket")
        limb(c, f"lengan_bawah_{side}", (s * 0.29, 0.13, 1.37), (s * 0.35, 0.52, 1.35), 0.06, "jaket")
        sphere(c, f"tangan_{side}", 0.06, (s * 0.36, 0.59, 1.34), "kulit")
    box(c, "badan", (0.42, 0.3, 0.48), (0, -0.2, 1.3), "jaket")
    box(c, "rompi_garis", (0.43, 0.31, 0.07), (0, -0.2, 1.33), "krem")
    box(c, "kerah", (0.3, 0.22, 0.06), (0, -0.18, 1.54), "jaket")
    cylinder(c, "leher", 0.06, 0.1, (0, -0.17, 1.6), "kulit")
    return c


def buat_kurir_kepala():
    """Kepala chibi + wajah (poros di leher 0, -0.17, 1.62; pusat kepala 0, -0.16, 1.77)."""
    c = new_collection("kurir_kepala")
    wajah(c, (0, -0.16, 1.77), 0.17)
    return c


# --- Kepala (helm / topi). Pusat kepala di (0, -0.17, 1.76). ------------------

# Semua helm terbuka di depan supaya wajah kurir tetap terlihat.

def buat_helm_standar():
    c = new_collection("helm_standar")
    dome(c, "cangkang", 0.205, (0, -0.17, 1.79), "cat_helm", scale=(1, 1.06, 1),
         keep=lambda x, y, z: z > -0.07 and not (y > 0.1 and z < 0.06))
    box(c, "visor", (0.27, 0.11, 0.03), (0, 0.03, 1.86), "visor", rot=(-12, 0, 0))
    return c


def buat_helm_retro():
    c = new_collection("helm_retro")
    dome(c, "cangkang", 0.195, (0, -0.18, 1.8), "cat_helm", scale=(1, 1.05, 0.92),
         keep=lambda x, y, z: z > -0.02)
    box(c, "tali_kacamata", (0.37, 0.33, 0.035), (0, -0.17, 1.86), "hitam")
    for side, x in (("k", -0.07), ("n", 0.07)):
        cylinder(c, f"kacamata_{side}", 0.05, 0.05, (x, 0.02, 1.88), "kaca", rot=(80, 0, 0), verts=12)
    return c


def buat_helm_fullface():
    c = new_collection("helm_fullface")
    dome(c, "cangkang", 0.22, (0, -0.17, 1.77), "cat_helm", scale=(1, 1.08, 1),
         keep=lambda x, y, z: z > -0.19 and not (y > 0.06 and -0.13 < z < 0.07))
    box(c, "visor_atas", (0.3, 0.08, 0.06), (0, 0.06, 1.88), "visor", rot=(-20, 0, 0))
    return c


def buat_topi():
    c = new_collection("topi")
    dome(c, "kubah", 0.195, (0, -0.17, 1.8), "cat_helm", keep=lambda x, y, z: z > 0.0)
    box(c, "lidah", (0.26, 0.2, 0.025), (0, 0.05, 1.81), "cat_helm", rot=(-8, 0, 0))
    sphere(c, "kancing", 0.025, (0, -0.17, 1.985), "cat_helm", segments=8, rings=4)
    return c


# --- Spion (kiri & kanan sekaligus) -------------------------------------------

def buat_spion_bulat():
    c = new_collection("spion_bulat")
    for side, x in (("k", -1), ("n", 1)):
        cylinder(c, f"tangkai_{side}", 0.015, 0.25, (x * 0.34, 0.6, 1.45), "hitam", verts=6)
        cylinder(c, f"kaca_{side}", 0.07, 0.03, (x * 0.36, 0.6, 1.58), "hitam", rot=(90, 0, 0), verts=12)
        cylinder(c, f"cermin_{side}", 0.055, 0.032, (x * 0.36, 0.59, 1.58), "kaca", rot=(90, 0, 0), verts=12)
    return c


def buat_spion_kotak():
    c = new_collection("spion_kotak")
    for side, x in (("k", -1), ("n", 1)):
        cylinder(c, f"tangkai_{side}", 0.015, 0.25, (x * 0.34, 0.6, 1.45), "hitam", verts=6)
        box(c, f"kaca_{side}", (0.15, 0.03, 0.09), (x * 0.37, 0.6, 1.58), "hitam")
        box(c, f"cermin_{side}", (0.13, 0.032, 0.07), (x * 0.37, 0.59, 1.58), "kaca")
    return c


def buat_spion_tanduk():
    c = new_collection("spion_tanduk")
    for side, x in (("k", -1), ("n", 1)):
        cylinder(c, f"tangkai_{side}", 0.015, 0.42, (x * 0.44, 0.6, 1.5), "abu", rot=(0, x * 35, 0), verts=6)
        box(c, f"kaca_{side}", (0.17, 0.03, 0.07), (x * 0.56, 0.6, 1.67), "hitam")
        box(c, f"cermin_{side}", (0.15, 0.032, 0.05), (x * 0.56, 0.59, 1.67), "kaca")
    return c


# --- Tas antar ------------------------------------------------------------------

def buat_tas_kotak():
    c = new_collection("tas_kotak")
    box(c, "tas", (0.56, 0.5, 0.5), (0, -0.62, 1.17), "cat_tas")
    box(c, "tas_garis", (0.58, 0.52, 0.09), (0, -0.62, 1.2), "krem")
    box(c, "tas_tutup", (0.6, 0.54, 0.05), (0, -0.62, 1.44), "kuning")
    return c


def buat_tas_termos():
    c = new_collection("tas_termos")
    cylinder(c, "badan", 0.28, 0.5, (0, -0.62, 1.17), "cat_tas", verts=14)
    cylinder(c, "tutup", 0.3, 0.06, (0, -0.62, 1.45), "krem", verts=14)
    box(c, "pegangan", (0.3, 0.04, 0.06), (0, -0.62, 1.52), "hitam")
    return c


# --- Aksesoris motor ----------------------------------------------------------

def buat_kaca_bening():
    c = new_collection("kaca_bening")
    box(c, "kaca", (0.5, 0.03, 0.4), (0, 0.68, 1.48), "kaca", rot=(-20, 0, 0))
    return c


def buat_kaca_tinggi():
    c = new_collection("kaca_tinggi")
    box(c, "kaca", (0.56, 0.03, 0.72), (0, 0.7, 1.62), "kaca", rot=(-15, 0, 0))
    box(c, "bingkai", (0.58, 0.04, 0.05), (0, 0.69, 1.27), "hitam")
    return c


def buat_knalpot_racing():
    c = new_collection("knalpot_racing")
    cylinder(c, "pipa", 0.07, 0.62, (0.26, -0.42, 0.42), "cat_knalpot", rot=(80, 0, 0), verts=10)
    cylinder(c, "ujung", 0.09, 0.16, (0.26, -0.76, 0.48), "hitam", rot=(80, 0, 0), verts=10)
    return c


def buat_lampu_sorot():
    c = new_collection("lampu_sorot")
    box(c, "batang", (0.42, 0.04, 0.04), (0, 0.66, 1.24), "hitam")
    for side, x in (("k", -0.16), ("n", 0.16)):
        cylinder(c, f"lampu_{side}", 0.07, 0.1, (x, 0.7, 1.24), "kuning", rot=(90, 0, 0), verts=10)
    return c


# --- Warga & kendaraan kota (NPC) ---------------------------------------------
# Material "baju" dan "cat_mobil" diwarnai acak oleh game supaya kota terlihat ramai.

def buat_warga_badan():
    """Warga gaya chibi (tinggi +-1,7 m, kepala besar). Kaki & lengan terpisah supaya bisa melangkah.
    Pinggul di z 0.62 (x +-0.1), bahu di z 1.15 (x +-0.26)."""
    c = new_collection("warga_badan")
    box(c, "badan", (0.44, 0.3, 0.56), (0, 0, 0.93), "baju")
    box(c, "celana_atas", (0.4, 0.28, 0.14), (0, 0, 0.67), "biru_celana")
    cylinder(c, "leher", 0.06, 0.1, (0, 0, 1.25), "kulit")
    wajah(c, (0, 0, 1.47), 0.21, hair="jambul")
    return c


def buat_warga_kaki():
    """Satu kaki, pangkal paha di titik asal (game memasang di pinggul, z 0.62)."""
    c = new_collection("warga_kaki")
    limb(c, "kaki", (0, 0, 0), (0, 0.01, -0.5), 0.085, "biru_celana")
    box(c, "sepatu", (0.14, 0.24, 0.1), (0, 0.04, -0.565), "hitam")
    return c


def buat_warga_lengan():
    """Satu lengan, bahu di titik asal (game memasang di bahu, z 1.15)."""
    c = new_collection("warga_lengan")
    limb(c, "lengan", (0, 0, 0), (0, 0, -0.38), 0.068, "baju")
    sphere(c, "tangan", 0.062, (0, 0, -0.45), "kulit", segments=10, rings=6)
    return c

def buat_gerobak():
    """Gerobak dagang yang didorong warga dari belakang (pegangan di -Y)."""
    c = new_collection("gerobak")
    box(c, "bak", (0.9, 1.4, 0.6), (0, 0.4, 0.75), "kayu")
    box(c, "etalase", (0.85, 0.9, 0.5), (0, 0.5, 1.3), "kaca")
    box(c, "atap", (1.1, 1.6, 0.06), (0, 0.4, 1.75), "baju")
    for i, (x, y) in enumerate(((-0.45, 0.0), (0.45, 0.0), (-0.45, 0.9), (0.45, 0.9))):
        cylinder(c, f"tiang_{i}", 0.025, 0.5, (x, y, 1.5), "kayu_gelap", verts=6)
    for i, x in enumerate((-0.5, 0.5)):
        cylinder(c, f"roda_{i}", 0.25, 0.08, (x, 0.4, 0.25), "hitam", rot=(0, 90, 0), verts=12)
        box(c, f"pegangan_{i}", (0.05, 0.7, 0.05), (x * 0.8, -0.55, 0.95), "kayu_gelap", rot=(-15, 0, 0))
    return c


def _roda_mobil(c, y_front, y_back, width, r=0.32):
    for i, (x, y) in enumerate(((-width, y_front), (width, y_front), (-width, y_back), (width, y_back))):
        cylinder(c, f"roda_{i}", r, 0.22, (x, y, r), "hitam", rot=(0, 90, 0), verts=12)
        cylinder(c, f"velg_{i}", r * 0.5, 0.24, (x, y, r), "abu", rot=(0, 90, 0), verts=8)


def buat_mobil():
    """Mobil kecil 1,7 x 3,6 m."""
    c = new_collection("mobil")
    _roda_mobil(c, 1.15, -1.15, 0.78)
    box(c, "bodi", (1.7, 3.6, 0.7), (0, 0, 0.7), "cat_mobil")
    box(c, "kabin", (1.5, 1.9, 0.6), (0, -0.25, 1.35), "cat_mobil")
    box(c, "kaca_depan", (1.42, 0.06, 0.48), (0, 0.72, 1.33), "kaca", rot=(-25, 0, 0))
    box(c, "kaca_belakang", (1.42, 0.06, 0.45), (0, -1.21, 1.33), "kaca", rot=(20, 0, 0))
    box(c, "kaca_samping", (1.54, 1.5, 0.4), (0, -0.25, 1.38), "kaca")
    for side, x in (("k", -0.6), ("n", 0.6)):
        box(c, f"lampu_{side}", (0.3, 0.06, 0.15), (x, 1.81, 0.8), "kuning")
        box(c, f"lampu_rem_{side}", (0.3, 0.06, 0.15), (x, -1.81, 0.8), "lampu_rem")
    box(c, "bumper_depan", (1.72, 0.12, 0.18), (0, 1.82, 0.45), "abu_gelap")
    box(c, "bumper_belakang", (1.72, 0.12, 0.18), (0, -1.82, 0.45), "abu_gelap")
    return c


def buat_angkot():
    """Minibus kota 1,7 x 4,2 m, pintu samping terbuka, list garis di samping."""
    c = new_collection("angkot")
    _roda_mobil(c, 1.4, -1.35, 0.78)
    box(c, "bodi", (1.7, 4.2, 1.6), (0, 0, 1.25), "cat_mobil")
    box(c, "list_samping", (1.72, 4.0, 0.14), (0, 0, 1.0), "krem")
    box(c, "kaca_depan", (1.5, 0.06, 0.6), (0, 2.12, 1.65), "kaca", rot=(-10, 0, 0))
    box(c, "jendela_samping", (1.72, 2.6, 0.5), (0, -0.4, 1.7), "kaca")
    box(c, "atap_rak", (1.4, 2.4, 0.08), (0, -0.3, 2.1), "abu_gelap")
    box(c, "papan_trayek", (0.9, 0.06, 0.2), (0, 2.12, 2.0), "kuning")
    for side, x in (("k", -0.6), ("n", 0.6)):
        box(c, f"lampu_{side}", (0.3, 0.06, 0.15), (x, 2.11, 0.75), "kuning")
        box(c, f"lampu_rem_{side}", (0.25, 0.06, 0.2), (x, -2.11, 0.8), "lampu_rem")
    box(c, "bumper_depan", (1.72, 0.12, 0.2), (0, 2.13, 0.45), "abu_gelap")
    return c


# --- Perabot kota -------------------------------------------------------------

def buat_tiang_lampu():
    """Lampu jalan 4,5 m, kepala lampu menjorok ke arah +X (ke jalan)."""
    c = new_collection("tiang_lampu")
    cylinder(c, "dasar", 0.18, 0.3, (0, 0, 0.15), "abu_gelap", verts=8)
    cylinder(c, "tiang", 0.08, 4.4, (0, 0, 2.3), "abu_gelap", verts=8)
    box(c, "lengan", (1.2, 0.08, 0.08), (0.55, 0, 4.4), "abu_gelap")
    box(c, "kap", (0.5, 0.3, 0.12), (1.05, 0, 4.36), "abu_gelap")
    box(c, "lampu", (0.42, 0.24, 0.06), (1.05, 0, 4.28), "lampu_jalan")
    return c


def buat_pot_tanaman():
    c = new_collection("pot_tanaman")
    cylinder(c, "pot", 0.28, 0.45, (0, 0, 0.22), "genteng", verts=8)
    ico(c, "daun", 0.38, (0, 0, 0.7), "daun_muda", scale=(1, 1, 0.85))
    return c


def buat_pagar():
    """Satu ruas pagar 2 m searah sumbu X."""
    c = new_collection("pagar")
    for i, x in enumerate((-1.0, 0.0, 1.0)):
        box(c, f"tiang_{i}", (0.1, 0.1, 1.0), (x, 0, 0.5), "krem")
    for i, z in enumerate((0.35, 0.8)):
        box(c, f"palang_{i}", (2.0, 0.05, 0.08), (0, 0, z), "krem")
    return c


def buat_papan_menu():
    """Papan menu berdiri (A-frame) di depan warung."""
    c = new_collection("papan_menu")
    box(c, "papan_depan", (0.7, 0.05, 1.0), (0, 0.18, 0.55), "kayu_gelap", rot=(-12, 0, 0))
    box(c, "papan_belakang", (0.7, 0.05, 1.0), (0, -0.18, 0.55), "kayu_gelap", rot=(12, 0, 0))
    box(c, "tulisan", (0.55, 0.06, 0.6), (0, 0.2, 0.6), "papan_tulis", rot=(-12, 0, 0))
    box(c, "judul", (0.55, 0.065, 0.12), (0, 0.22, 0.85), "oranye", rot=(-12, 0, 0))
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
    builders = [
        buat_motor_matic, buat_motor_bebek, buat_motor_listrik,
        buat_roda_standar, buat_roda_bebek, buat_roda_listrik, buat_kurir, buat_kurir_kepala,
        buat_helm_standar, buat_helm_retro, buat_helm_fullface, buat_topi,
        buat_spion_bulat, buat_spion_kotak, buat_spion_tanduk,
        buat_tas_kotak, buat_tas_termos,
        buat_kaca_bening, buat_kaca_tinggi, buat_knalpot_racing, buat_lampu_sorot,
        buat_warga_badan, buat_warga_kaki, buat_warga_lengan, buat_gerobak, buat_mobil, buat_angkot,
        buat_tiang_lampu, buat_pot_tanaman, buat_pagar, buat_papan_menu,
        buat_warung, buat_rumah, buat_jalan, buat_pohon,
    ]
    # Tingkat tumpul per aset: (lebar bevel m, segmen). Karakter paling bulat;
    # perabot kecil yang dipasang ratusan kali tetap tajam supaya ringan.
    gaya = {
        "kurir": (0.04, 3), "kurir_kepala": (0.03, 3), "warga_badan": (0.05, 3),
        "warga_kaki": (0.04, 3), "warga_lengan": (0.04, 3),
        "helm_standar": (0.02, 3), "helm_retro": (0.02, 3), "helm_fullface": (0.02, 3), "topi": (0.01, 2),
        "tas_kotak": (0.05, 3), "tas_termos": (0.03, 2),
        "motor_matic": (0.04, 2), "motor_bebek": (0.04, 2), "motor_listrik": (0.04, 2),
        "roda_standar": (0.02, 2), "roda_bebek": (0.02, 2), "roda_listrik": (0.02, 2),
        "spion_bulat": (0.01, 2), "spion_kotak": (0.01, 2), "spion_tanduk": (0.01, 2),
        "kaca_bening": (0.01, 2), "kaca_tinggi": (0.01, 2), "knalpot_racing": (0.02, 2), "lampu_sorot": (0.01, 2),
        "gerobak": (0.04, 2), "mobil": (0.14, 2), "angkot": (0.14, 2),
        "warung": (0.08, 1), "rumah": (0.08, 1),
    }
    for i, build in enumerate(builders):
        name = build.__name__.replace("buat_", "")
        STYLE["w"], STYLE["seg"] = gaya.get(name, (0.0, 0))
        coll = build()
        obj = join_collection(coll)
        export_glb(obj)
        obj.location.x = (i % 7) * 14.0  # dijejer rapi di file .blend
        obj.location.y = (i // 7) * 14.0
    bpy.ops.wm.save_as_mainfile(filepath=BLEND_PATH)
    print("[Qanterin] tersimpan:", BLEND_PATH)


main()
