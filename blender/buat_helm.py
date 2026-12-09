"""Helm & topi kurir untuk karakter berkerangka (paket Quaternius).

Jalankan:  blender -b --factory-startup -P blender/buat_helm.py
Hasil:     game/assets/models/pack/helm_terbuka.glb, helm_klasik.glb, helm_full.glb, topi.glb

Ruang model = "kepala satuan": kotak kepala karakter (termasuk rambut) = [-0.5, 0.5] di tiap sumbu,
pusat di titik asal, depan +Y, atas +Z. Di game, model diskalakan & diputar ke kepala tiap kurir
memakai matriks "helm" dari karakter.json (dihitung blender/impor_pack.py per pose naik motor).

Material:
    Q_cat_helm   cangkang (dicat sesuai item Garasi)
    Q_helm_list  list/karet tepi, strip tengah, engsel (abu tua)
    Q_visor      kaca visor gelap transparan
"""
import math
import os

import bmesh
import bpy
from mathutils import Vector

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "game", "assets", "models", "pack")

CENTER = Vector((0.0, -0.04, 0.06))      # pusat cangkang (sedikit ke belakang & atas: rambut)
RADII = Vector((0.6, 0.64, 0.6))         # setengah ukuran cangkang luar


def srgb(h):
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return [x / 12.92 if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c]


def material(name, hexcol, rough=0.35, metal=0.0, alpha=1.0, emit=0.0):
    m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    out = nt.nodes.new("ShaderNodeOutputMaterial")
    b = nt.nodes.new("ShaderNodeBsdfPrincipled")
    nt.links.new(b.outputs["BSDF"], out.inputs["Surface"])
    col = srgb(hexcol) + [1.0]
    b.inputs["Base Color"].default_value = col
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    b.inputs["Alpha"].default_value = alpha
    if emit:
        b.inputs["Emission Color"].default_value = col
        b.inputs["Emission Strength"].default_value = emit
    if alpha < 1.0:
        m.surface_render_method = "BLENDED"
    m.diffuse_color = col
    return m


def reset():
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    for me in list(bpy.data.meshes):
        bpy.data.meshes.remove(me)


def link(name, me):
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    return o


def ellipsoid(name, center, radii, keep, mats, segs=32, rings=18):
    """Bola lonjong; hanya wajah yang keep(p) bernilai True yang disimpan (p relatif pusat, dinormalkan)."""
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=rings, radius=1.0)
    drop = [f for f in bm.faces if not keep(f.calc_center_median())]
    bmesh.ops.delete(bm, geom=drop, context="FACES")
    for v in bm.verts:
        v.co = Vector((v.co.x * radii.x, v.co.y * radii.y, v.co.z * radii.z)) + center
    bm.to_mesh(me)
    bm.free()
    for m in mats:
        me.materials.append(m)
    return link(name, me)


def solidify(o, thickness, rim_index=None):
    mod = o.modifiers.new("tebal", "SOLIDIFY")
    mod.thickness = thickness
    mod.offset = -1.0
    mod.use_rim = True
    if rim_index is not None:
        mod.material_offset_rim = rim_index
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.modifier_apply(modifier=mod.name)


def smooth(o, angle=50):
    for p in o.data.polygons:
        p.use_smooth = True
    try:
        o.data.set_sharp_from_angle(angle=math.radians(angle))
    except AttributeError:
        pass


def set_material(o, index, test):
    """Ganti material wajah yang pusatnya (relatif CENTER, dinormalkan RADII) lolos test."""
    for p in o.data.polygons:
        c = (p.center - CENTER)
        n = Vector((c.x / RADII.x, c.y / RADII.y, c.z / RADII.z))
        if test(n, p) and p.material_index == 0:
            p.material_index = index


def cylinder(name, radius, depth, loc, rot, mat, verts=16):
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=verts, radius1=radius, radius2=radius, depth=depth)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(mat)
    o = link(name, me)
    o.location = loc
    o.rotation_euler = [math.radians(a) for a in rot]
    return o


def half_disc(name, sx, sy, thick, loc, mat, bend=0.0, segs=16):
    """Pelat setengah lingkaran ke arah +Y (pet / lidah topi), tepi samping bisa melengkung ke bawah."""
    me = bpy.data.meshes.new(name)
    bm = bmesh.new()
    top, bot = [], []
    for i in range(segs + 1):
        a = math.pi * i / segs
        x, y = math.cos(a), math.sin(a)
        z = -bend * x * x
        top.append(bm.verts.new((x * sx, y * sy, z + thick / 2)))
        bot.append(bm.verts.new((x * sx, y * sy, z - thick / 2)))
    bm.faces.new(top)
    bm.faces.new(list(reversed(bot)))
    for i in range(segs):
        bm.faces.new((top[i], bot[i], bot[i + 1], top[i + 1]))
    bm.faces.new((top[segs], bot[segs], bot[0], top[0]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bm.to_mesh(me)
    bm.free()
    me.materials.append(mat)
    o = link(name, me)
    o.location = loc
    return o


def join(objs, name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    o.name = name
    return o


def export(o, name):
    bpy.ops.object.select_all(action="DESELECT")
    o.select_set(True)
    path = os.path.join(OUT, name + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, use_selection=True, export_format="GLB",
                              export_apply=True, export_yup=True)
    print("[Helm]", name, len(o.data.polygons), "poligon")


def mats():
    return (material("Q_cat_helm", "ffd21f", 0.3),
            material("Q_helm_list", "2a2d33", 0.6),
            material("Q_visor", "26313d", 0.05, metal=0.4))


# --- desain -------------------------------------------------------------------------------

def helm_terbuka():
    """Helm 3/4 modern: cangkang membungkus belakang & telinga, muka terbuka, visor asap terangkat
    setengah, strip tengah & engsel visor."""
    cat, lis, vis = mats()
    # muka terbuka: buang depan di bawah alis, dengan tepi melengkung ke pipi
    def keep(n):
        if n.z < -0.62:
            return False
        brow = 0.22 - 0.25 * abs(n.x)
        return not (n.y > 0.28 and n.z < brow)
    shell = ellipsoid("cangkang", CENTER, RADII, keep, [cat, lis])
    set_material(shell, 1, lambda n, p: abs(n.x) < 0.09 and n.z > 0.15 and n.y < 0.85)   # strip tengah
    solidify(shell, 0.05, rim_index=1)
    # visor asap dalam posisi terangkat: melengkung di dahi, di atas bukaan muka
    visor = ellipsoid("visor", CENTER + Vector((0, 0.01, 0)), RADII * 1.05,
                      lambda n: n.y > 0.3 and 0.26 < n.z < 0.6 and abs(n.x) < 0.82, [vis])
    solidify(visor, 0.012)
    parts = [shell, visor]
    for sx in (-1, 1):
        parts.append(cylinder("engsel", 0.07, 0.04, CENTER + Vector((sx * RADII.x * 0.98, 0.12, 0.08)),
                              (0, 90, 0), lis))
    o = join(parts, "helm_terbuka")
    smooth(o)
    return o


def helm_klasik():
    """Helm klasik (retro) membulat dengan pet pendek di depan, kacamata goggle di dahi & tali."""
    cat, lis, vis = mats()
    c = CENTER + Vector((0, 0, -0.02))
    r = Vector((0.6, 0.64, 0.56))

    def keep(n):
        if n.z < -0.55:
            return False
        return not (n.y > 0.3 and n.z < 0.18)
    shell = ellipsoid("cangkang", c, r, keep, [cat, lis])
    # tali goggle melingkar
    for p in shell.data.polygons:
        z = (p.center.z - c.z) / r.z
        if 0.28 < z < 0.42:
            p.material_index = 1
    solidify(shell, 0.05, rim_index=1)
    parts = [shell]
    # pet pendek
    pet = half_disc("pet", 0.4, 0.3, 0.03, Vector((0, c.y + r.y * 0.6, c.z + 0.15)), lis, bend=0.05)
    pet.rotation_euler = (math.radians(-10), 0, 0)
    parts.append(pet)
    # goggle di dahi
    for sx in (-1, 1):
        parts.append(cylinder("lensa", 0.13, 0.06, c + Vector((sx * 0.17, r.y * 0.86, 0.38)), (78, 0, 0), vis, 14))
        parts.append(cylinder("bingkai", 0.15, 0.05, c + Vector((sx * 0.17, r.y * 0.83, 0.38)), (78, 0, 0), lis, 14))
    o = join(parts, "helm_klasik")
    smooth(o)
    return o


def helm_full():
    """Helm full-face sporty: dagu tertutup, jendela visor gelap lebar, ventilasi dagu & spoiler."""
    cat, lis, vis = mats()
    r = Vector((0.62, 0.68, 0.66))
    c = CENTER + Vector((0, 0.02, -0.04))

    def keep(n):
        if n.z < -0.72:
            return False
        return not (n.y > 0.3 and -0.22 < n.z < 0.26 and abs(n.x) < 0.72)
    shell = ellipsoid("cangkang", c, r, keep, [cat, lis])
    set_material(shell, 1, lambda n, p: abs(n.x) < 0.08 and n.z > 0.3)
    set_material(shell, 1, lambda n, p: n.y > 0.6 and n.z < -0.4 and abs(n.x) < 0.3)   # ventilasi dagu
    solidify(shell, 0.05, rim_index=1)
    visor = ellipsoid("visor", c + Vector((0, 0.02, 0)), r * 1.03,
                      lambda n: n.y > 0.25 and -0.27 < n.z < 0.32 and abs(n.x) < 0.78, [vis])
    solidify(visor, 0.015)
    vis_mat = material("Q_visor_gelap", "141a22", 0.05, alpha=0.85)
    visor.data.materials[0] = vis_mat
    # spoiler kecil di belakang
    sp = cylinder("spoiler", 0.12, 0.5, c + Vector((0, -r.y * 0.92, 0.32)), (0, 90, 0), lis, 6)
    sp.scale = (0.5, 1.0, 1.0)
    o = join([shell, visor, sp], "helm_full")
    smooth(o)
    return o


def topi():
    """Topi kurir: mahkota 6 panel, lidah melengkung & kancing atas."""
    cat, lis, vis = mats()
    c = CENTER + Vector((0, 0, 0.02))
    r = Vector((0.56, 0.6, 0.55))
    crown = ellipsoid("mahkota", c, r, lambda n: n.z > -0.05, [cat, lis], segs=24, rings=14)
    solidify(crown, 0.03, rim_index=1)
    lidah = half_disc("lidah", 0.46, 0.48, 0.035, Vector((0, c.y + r.y * 0.55, c.z + 0.0)), cat, bend=0.08)
    lidah.rotation_euler = (math.radians(-8), 0, 0)
    kancing = cylinder("kancing", 0.05, 0.04, c + Vector((0, 0, r.z)), (0, 0, 0), cat, 10)
    o = join([crown, lidah, kancing], "topi")
    smooth(o, 60)
    return o


def main():
    os.makedirs(OUT, exist_ok=True)
    for build in (helm_terbuka, helm_klasik, helm_full, topi):
        reset()
        export(build(), build.__name__)
    print("[Helm] selesai")


main()
