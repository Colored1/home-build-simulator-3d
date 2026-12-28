"""يولّد مجسمات GLB: python tools/blender/build_models.py [اسم ...]  (يحتاج bpy و numpy و pillow)

كل الإحداثيات هنا بنظام Godot: ‏x يمين، y أعلى، z للأمام (وجه القطعة).
"""
import math, os, random, sys, tempfile
import bpy, bmesh
import numpy as np
from mathutils import Vector, noise
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT = os.path.join(ROOT, "assets", "models")
TMP = tempfile.mkdtemp()


def B(p):
    """من إحداثيات Godot إلى Blender"""
    return Vector((p[0], -p[2], p[1]))


# ------------------------------------------------------------ الخامات والصور
_mats, _imgs = {}, {}


def image(name, array, non_color=False):
    if name not in _imgs:
        path = os.path.join(TMP, name + ".png")
        Image.fromarray(array).save(path)
        img = bpy.data.images.load(path)
        img.pack()
        if non_color:
            img.colorspace_settings.name = "Non-Color"
        _imgs[name] = img
    return _imgs[name]


def normal_from_height(h, strength):
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * strength
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * strength
    n = np.dstack([-dx, dy, np.ones_like(h)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    return ((n * 0.5 + 0.5) * 255).astype(np.uint8)


def weave_normal():
    y, x = np.mgrid[0:256, 0:256]
    h = (np.sin(x * math.pi / 3) * np.sin(y * math.pi / 3)) * 0.5
    h += np.random.RandomState(1).rand(256, 256) * 0.6
    return image("weave_n", normal_from_height(h, 0.7), True)


def wood_image():
    rng = np.random.RandomState(3)
    y, x = np.mgrid[0:256, 0:256]
    ring = np.sin(x * 0.19 + np.sin(y * 0.025) * 3) * 0.5 + rng.rand(256) [None, :] * 0.6
    base = np.array([196, 150, 98], float)
    return image("wood", np.clip(base * (0.9 + ring[..., None] * 0.12), 0, 255).astype(np.uint8))


def mat(name, color=(1, 1, 1), rough=0.5, metal=0.0, emit=None, emit_power=0.0, alpha=1.0,
        texture=None, normal=None, double=False):
    if name in _mats:
        return _mats[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nodes, links = m.node_tree.nodes, m.node_tree.links
    bsdf = nodes["Principled BSDF"]
    linear = tuple((c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4) for c in color)
    bsdf.inputs["Base Color"].default_value = (*linear, 1)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if texture:
        t = nodes.new("ShaderNodeTexImage")
        t.image = texture
        links.new(t.outputs["Color"], bsdf.inputs["Base Color"])
    if normal:
        t = nodes.new("ShaderNodeTexImage")
        t.image = normal
        nm = nodes.new("ShaderNodeNormalMap")
        links.new(t.outputs["Color"], nm.inputs["Color"])
        links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    if emit:
        bsdf.inputs["Emission Color"].default_value = (*emit, 1)
        bsdf.inputs["Emission Strength"].default_value = emit_power
    if alpha < 1:
        bsdf.inputs["Alpha"].default_value = alpha
        m.surface_render_method = "BLENDED"
    m.use_backface_culling = not double
    _mats[name] = m
    return m


def black():
    return mat("black_wood", (0.11, 0.118, 0.133), 0.45)


def black_metal():
    return mat("black_metal", (0.11, 0.118, 0.133), 0.36, 0.9)


def led():
    return mat("led_warm", (1.0, 0.8, 0.55), 0.5, emit=(1.0, 0.55, 0.22), emit_power=4.0)


# ------------------------------------------------------------ الأشكال
def obj(name, verts, faces, material, smooth=True, uvs=None, uv_scale=4.0):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([B(v) for v in verts], [], faces)
    mesh.update()
    layer = mesh.uv_layers.new()
    if uvs:
        for loop in mesh.loops:
            layer.data[loop.index].uv = uvs[loop.vertex_index]
    else:  # إسقاط مكعبي
        for poly in mesh.polygons:
            n = poly.normal
            axis = max(range(3), key=lambda i: abs(n[i]))
            a, b = [(1, 2), (0, 2), (0, 1)][axis]
            for li in poly.loop_indices:
                co = mesh.vertices[mesh.loops[li].vertex_index].co
                layer.data[li].uv = (co[a] * uv_scale, co[b] * uv_scale)
    mesh.materials.append(material)
    for p in mesh.polygons:
        p.use_smooth = smooth
    o = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(o)
    return o


def box(size, pos, material, bevel=0.006, segments=3, rot_y=0.0):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1)
    w, h, d = size
    for v in bm.verts:
        v.co = Vector((v.co.x * w, v.co.y * d, v.co.z * h))
    if bevel > 0:
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=min(bevel, min(size) * 0.45), segments=segments,
                        affect="EDGES", profile=0.5)
    mesh = bpy.data.meshes.new("box")
    bm.to_mesh(mesh)
    bm.free()
    layer = mesh.uv_layers.new()
    for poly in mesh.polygons:
        axis = max(range(3), key=lambda i: abs(poly.normal[i]))
        a, b = [(1, 2), (0, 2), (0, 1)][axis]
        for li in poly.loop_indices:
            co = mesh.vertices[mesh.loops[li].vertex_index].co
            layer.data[li].uv = (co[a] * 4, co[b] * 4)
    mesh.materials.append(material)
    for p in mesh.polygons:
        p.use_smooth = True
    o = bpy.data.objects.new("box", mesh)
    bpy.context.collection.objects.link(o)
    o.location = B(pos)
    o.rotation_euler.z = rot_y
    # حواف ناعمة وأسطح مسطحة
    mod = o.modifiers.new("wn", "WEIGHTED_NORMAL")
    mod.keep_sharp = True
    return o


def tube(points, radius, material, sides=8, end_radius=None):
    """أنبوب يمر بالنقاط (أرجل، أسلاك، أغصان)"""
    pts = [Vector(p) for p in points]
    verts, faces = [], []
    n = len(pts)
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]).normalized()
        a = d.orthogonal().normalized()
        if i and verts:
            prev = Vector(verts[-sides]) - pts[i - 1]
            a = (prev - d * prev.dot(d)).normalized()
        b = d.cross(a)
        r = radius if end_radius is None else radius + (end_radius - radius) * i / (n - 1)
        for k in range(sides):
            t = 2 * math.pi * k / sides
            verts.append(tuple(p + (a * math.cos(t) + b * math.sin(t)) * r))
    for i in range(n - 1):
        for k in range(sides):
            j = (k + 1) % sides
            faces.append((i * sides + k, i * sides + j, (i + 1) * sides + j, (i + 1) * sides + k))
    faces.append(tuple(reversed(range(sides))))
    faces.append(tuple(range((n - 1) * sides, n * sides)))
    return obj("tube", verts, faces, material)


def lathe(profile, pos, material, sides=32):
    """جسم دوراني من مقطع [(نصف قطر، ارتفاع)]: أصص، أكواب، أغطية مصابيح"""
    verts, faces = [], []
    for r, y in profile:
        for k in range(sides):
            t = 2 * math.pi * k / sides
            verts.append((pos[0] + r * math.cos(t), pos[1] + y, pos[2] + r * math.sin(t)))
    for i in range(len(profile) - 1):
        for k in range(sides):
            j = (k + 1) % sides
            faces.append((i * sides + k, (i + 1) * sides + k, (i + 1) * sides + j, i * sides + j))
    o = obj("lathe", verts, faces, material)
    o.data.set_sharp_from_angle(angle=math.radians(40))
    return o


def grid_faces(nu, nv, offset=0, flip=False):
    faces = []
    for i in range(nu):
        for j in range(nv):
            a = offset + i * (nv + 1) + j
            f = (a, a + nv + 1, a + nv + 2, a + 1)
            faces.append(tuple(reversed(f)) if flip else f)
    return faces


def pillow(center, width, height, depth, material, tilt=0.0, seed=0):
    nu, nv = 36, 24
    verts, faces = [], []
    c, s = math.cos(tilt), math.sin(tilt)
    for side in (1, -1):
        offset = len(verts)
        for i in range(nu + 1):
            u = i / nu * 2 - 1
            for j in range(nv + 1):
                v = j / nv * 2 - 1
                puff = max(0, 1 - abs(u) ** 3.2) ** 0.42 * max(0, 1 - abs(v) ** 3.2) ** 0.42
                wrinkle = noise.noise(Vector((u * 2.3 + seed, v * 2.3, side))) * 0.016
                wrinkle += noise.noise(Vector((u * 6 + seed, v * 3, side * 3))) * 0.005
                x = u * width / 2 * (1 - 0.06 * v * v)
                z = v * depth / 2 * (1 - 0.08 * u * u)
                y = side * puff * height / 2 + wrinkle * puff
                y, z = y * c - z * s, y * s + z * c
                verts.append((center[0] + x, center[1] + y, center[2] + z))
        faces += grid_faces(nu, nv, offset, flip=side < 0)
    o = obj("pillow", verts, faces, material)
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.002)
    bm.to_mesh(o.data)
    bm.free()
    return o


def leaf(base, direction, length, material, roll=0.0):
    """ورقة على شكل قلب مطوية قليلاً من الوسط"""
    d = Vector(direction).normalized()
    side = d.cross(Vector((0, 1, 0)))
    if side.length < 0.05:
        side = d.cross(Vector((1, 0, 0)))
    side.normalize()
    up = side.cross(d).normalized()
    side = side * math.cos(roll) + up * math.sin(roll)
    up = side.cross(d).normalized()
    outline = [(0.0, 0.0), (0.12, 0.36), (0.35, 0.46), (0.62, 0.34), (0.85, 0.15), (1.0, 0.0)]
    base = Vector(base)
    verts = []
    for t, w in outline:
        mid = base + d * t * length + up * (-t * t * length * 0.18)
        verts += [tuple(mid + side * w * length + up * w * length * 0.22), tuple(mid),
                  tuple(mid - side * w * length + up * w * length * 0.22)]
    faces = []
    for i in range(len(outline) - 1):
        a = i * 3
        faces += [(a, a + 3, a + 4, a + 1), (a + 1, a + 4, a + 5, a + 2)]
    return obj("leaf", verts, faces, material)


def leaves_mat(i):
    colors = [(0.20, 0.36, 0.16), (0.27, 0.45, 0.20), (0.15, 0.28, 0.13)]
    return mat("leaf%d" % (i % 3), colors[i % 3], 0.55, double=True)


def vine(start, length, rng, spread=0.06, leaf_size=0.055, bias=(0, 0, 0)):
    p = Vector(start)
    pts = [tuple(p)]
    steps = int(length / 0.045)
    for i in range(steps):
        p = p + Vector((rng.uniform(-spread, spread) * 0.4 + bias[0], -0.045, rng.uniform(-spread, spread) * 0.4 + bias[2]))
        pts.append(tuple(p))
        for _ in range(2 if i % 2 else 1):
            d = (rng.uniform(-1, 1), rng.uniform(-0.7, 0.3), rng.uniform(-0.2, 1))
            leaf(p, d, leaf_size * rng.uniform(0.65, 1.15), leaves_mat(rng.randrange(3)), rng.uniform(-0.6, 0.6))
    tube(pts, 0.0022, mat("stem", (0.24, 0.32, 0.14), 0.7), 5)


def bush(center, radius, count, rng, leaf_size=0.06):
    for i in range(count):
        d = Vector((rng.uniform(-1, 1), rng.uniform(0.0, 1.2), rng.uniform(-1, 1))).normalized()
        p = Vector(center) + d * radius * rng.uniform(0.25, 1.0)
        tube([center, tuple(p)], 0.0018, mat("stem", (0.24, 0.32, 0.14), 0.7), 4)
        leaf(p, (d.x, d.y * 0.4, d.z), leaf_size * rng.uniform(0.7, 1.2), leaves_mat(i), rng.uniform(-0.8, 0.8))


def pot(pos, r, h, material):
    lathe([(0.0, 0.0), (r * 0.74, 0.0), (r * 0.8, 0.006), (r, h), (r * 0.93, h + 0.004),
           (r * 0.9, h - 0.01), (0.0, h - 0.015)], pos, material)


def book(pos, w, h, d, color, lean=0.0):
    """كتاب واقف: غلاف + ورق + شريط على الكعب (الكعب باتجاه +z)"""
    name = "book_%02d%02d%02d" % tuple(int(c * 99) for c in color)
    cover = mat(name, color, 0.62)
    o = box((w, h, d), (pos[0], pos[1] + h / 2, pos[2]), cover, 0.003, 2)
    o.rotation_euler.y = lean
    paper = mat("paper", (0.87, 0.84, 0.77), 0.9)
    box((w - 0.006, 0.002, d - 0.012), (pos[0], pos[1] + h + 0.0004, pos[2] - 0.004), paper, 0)
    band = mat("band_light", (0.80, 0.77, 0.70), 0.6) if sum(color) < 1.4 else mat("band_dark", (0.16, 0.15, 0.15), 0.6)
    for y, bh in ((h * 0.78, 0.012), (h * 0.3, 0.04)):
        box((w * 0.55, bh, 0.002), (pos[0], pos[1] + y, pos[2] + d / 2 + 0.0004), band, 0)


BOOK_COLORS = [(0.90, 0.88, 0.83), (0.13, 0.13, 0.13), (0.55, 0.53, 0.50), (0.78, 0.72, 0.62),
               (0.24, 0.23, 0.24), (0.68, 0.66, 0.64), (0.10, 0.11, 0.14)]


def card(pos, w, h, kind, seed, tilt=0.0):
    """صورة ملصقة: إطار أبيض وداخله منظر أحادي اللون مولّد"""
    name = "card_%s_%d" % (kind, seed)
    rng = random.Random(seed)
    img = Image.new("L", (128, 160), 232)
    d = ImageDraw.Draw(img)
    if kind == "photo":
        d.rectangle((9, 9, 119, 130), fill=175)
        for k in range(3):
            base = 70 + k * 22
            pts = [(9, 130)] + [(9 + i * 22, base + rng.randint(-24, 24)) for i in range(6)] + [(119, 130)]
            d.polygon(pts, fill=130 - k * 40)
    else:
        for i in range(7):
            d.line((24, 40 + i * 13, 24 + rng.randint(40, 80), 40 + i * 13), fill=90, width=4)
    m = mat(name, rough=0.7, texture=image(name, np.array(img.convert("RGB"))))
    x, y, z = pos
    c, s = math.cos(tilt), math.sin(tilt)
    corners = [(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2)]
    verts = [(x + a * c - b * s, y + a * s + b * c, z) for a, b in corners]
    obj(name, verts, [(0, 1, 2, 3)], m, False, [(0, 0), (1, 0), (1, 1), (0, 1)])


def frame(pos, w, h, picture):
    x, y, z = pos
    b = 0.018
    for sx in (-1, 1):
        box((b, h, 0.025), (x + sx * (w - b) / 2, y, z), black_metal(), 0.002)
    for sy in (-1, 1):
        box((w, b, 0.025), (x, y + sy * (h - b) / 2, z), black_metal(), 0.002)
    verts = [(x - w / 2 + b, y - h / 2 + b, z), (x + w / 2 - b, y - h / 2 + b, z),
             (x + w / 2 - b, y + h / 2 - b, z), (x - w / 2 + b, y + h / 2 - b, z)]
    obj("art", verts, [(0, 1, 2, 3)], picture, False, [(0, 0), (1, 0), (1, 1), (0, 1)])


def leaf_art():
    img = Image.new("RGB", (384, 544), (238, 235, 228))
    d = ImageDraw.Draw(img)
    d.line((192, 450, 192, 120), fill=(38, 38, 36), width=6)

    def blade(x, y, angle, length):
        pts = []
        for side in (1, -1):
            for i in range(13):
                t = i / 12 if side == 1 else 1 - i / 12
                w = math.sin(math.pi * t) * length * 0.2 * side
                pts.append((x + math.cos(angle) * t * length - math.sin(angle) * w,
                            y + math.sin(angle) * t * length + math.cos(angle) * w))
        d.polygon(pts, fill=(38, 40, 37))

    for i, y in enumerate((390, 320, 250, 185)):
        for side in (-1, 1):
            blade(192, y, -math.pi / 2 + side * 0.85, 92 - i * 9)
    blade(192, 135, -math.pi / 2, 80)
    return mat("leaf_art", rough=0.75, texture=image("leaf_art", np.array(img)))


# ------------------------------------------------------------ القطع
def m_bed():
    W, L = 1.06, 2.1
    dark = black()
    seam = mat("seam", (0.07, 0.074, 0.085), 0.9)
    # القاعدة مع تجويفين مفتوحين قرب القدم في الجهة اليسرى المحلية
    box((W, 0.05, L), (0, 0.025, 0), dark)
    box((W, 0.05, L), (0, 0.375, 0), dark)
    box((0.03, 0.3, L), (W / 2 - 0.015, 0.2, 0), dark, 0.003)
    box((W, 0.3, 0.03), (0, 0.2, L / 2 - 0.015), dark, 0.003)
    box((0.03, 0.3, L), (-W / 2 + 0.3, 0.2, 0), dark, 0)
    for z in (0.02, 0.52, 1.02):
        box((0.3, 0.3, 0.03), (-W / 2 + 0.15, 0.2, min(z, L / 2 - 0.015)), dark, 0.003)
    for z0, z1 in ((-1.03, -0.52), (-0.51, 0.0)):
        box((0.028, 0.285, z1 - z0), (-W / 2 + 0.014, 0.205, (z0 + z1) / 2), dark, 0.005)
        box((0.004, 0.012, 0.16), (-W / 2 - 0.001, 0.31, (z0 + z1) / 2), seam, 0.001)
    for i, (h, color) in enumerate(((0.035, 0), (0.03, 2), (0.028, 1))):
        y = 0.052 + sum((0.035, 0.03, 0.028)[:i])
        box((0.21, h, 0.27), (-W / 2 + 0.15, y + h / 2, 0.27), mat("stack%d" % i, BOOK_COLORS[color], 0.6), 0.004, rot_y=0.05 * i)
    box((0.22, 0.17, 0.33), (-W / 2 + 0.15, 0.137, 0.76), mat("box_fabric", (0.09, 0.09, 0.095), 0.85), 0.012)
    box((0.005, 0.03, 0.09), (-W / 2 + 0.038, 0.16, 0.76), mat("label", (0.75, 0.73, 0.68), 0.6), 0.001)
    # لوح الرأس
    box((W + 0.02, 0.98, 0.055), (0, 0.49, -L / 2 - 0.0275), dark, 0.008)
    box((W - 0.12, 0.012, 0.008), (0, 0.012, L / 2 + 0.004), led(), 0.002, 1)
    # المرتبة
    sheet = mat("sheet", (0.83, 0.81, 0.78), 0.85, normal=weave_normal())
    box((W - 0.04, 0.17, L - 0.03), (0, 0.485, 0), sheet, 0.05, 5)
    duvet()
    grey = mat("pillow_grey", (0.55, 0.52, 0.49), 0.9, normal=weave_normal())
    charcoal = mat("pillow_black", (0.17, 0.17, 0.18), 0.85, normal=weave_normal())
    pillow((-0.03, 0.80, -0.915), 0.76, 0.15, 0.40, grey, math.radians(64), 1)
    pillow((0.07, 0.755, -0.73), 0.62, 0.17, 0.38, charcoal, math.radians(48), 7)


def duvet():
    """لحاف بمحاكاة قماش حقيقية: يسقط فوق المرتبة ويتجعد من تلقاء نفسه"""
    nu, nv = 58, 70
    W, z0, z1 = 1.34, -0.55, 1.12
    rng = random.Random(5)
    verts = []
    for i in range(nu + 1):
        x = (i / nu - 0.5) * W
        for j in range(nv + 1):
            z = z0 + (z1 - z0) * j / nv
            y = 0.62 + noise.noise(Vector((x * 4.5, z * 4.5, 0.3))) * 0.03 + rng.uniform(-0.002, 0.002)
            verts.append((x, y, z))
    o = obj("duvet", verts, grid_faces(nu, nv, flip=False),
            mat("duvet", (0.17, 0.17, 0.18), 0.68, normal=weave_normal(), double=False), True, uv_scale=6)
    colliders = [box((1.02, 0.17, 2.07), (0, 0.485, 0), black(), 0.05, 4),
                 box((1.06, 0.4, 2.1), (0, 0.2, 0), black(), 0.01, 1)]
    for c in colliders:
        c.modifiers.new("col", "COLLISION")
        c.collision.thickness_outer = 0.006
        c.collision.cloth_friction = 12
    cloth = o.modifiers.new("cloth", "CLOTH")
    s = cloth.settings
    s.quality = 7
    s.mass = 0.35
    s.tension_stiffness = s.compression_stiffness = 12
    s.shear_stiffness = 6
    s.bending_stiffness = 1.4
    cloth.collision_settings.distance_min = 0.006
    cloth.collision_settings.use_self_collision = False
    scene = bpy.context.scene
    cloth.point_cache.frame_end = 45
    for f in range(1, 46):
        scene.frame_set(f)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.modifier_apply(modifier="cloth")
    scene.frame_set(1)
    for c in colliders:
        bpy.data.objects.remove(c)
    normals = [v.normal.copy() for v in o.data.vertices]
    out = 1.0 if sum(n.z for n in normals) > 0 else -1.0  # Blender: المحور Z للأعلى
    for v, n in zip(o.data.vertices, normals):
        a = noise.noise(Vector((v.co.x * 7, v.co.y * 4.5, v.co.z * 6)))
        b = noise.noise(Vector((v.co.x * 17 + 5, v.co.y * 12, v.co.z * 15)))
        crease = 1.0 - abs(noise.noise(Vector((v.co.x * 3.5 + v.co.y * 2.5, v.co.y * 7, 2.0))))
        v.co += n * out * (0.016 + a * 0.011 + b * 0.004 + crease ** 6 * 0.012)
    solid = o.modifiers.new("thick", "SOLIDIFY")
    solid.thickness = 0.028
    solid.offset = 1.0
    o.modifiers.new("smooth", "SMOOTH").iterations = 1
    # الطية العلوية المقلوبة
    box((0.98, 0.035, 0.16), (0, 0.615, z0 + 0.1), mat("duvet", (0, 0, 0), 1), 0.017, 4)


def m_desk():
    W, H, D = 1.76, 0.75, 0.6
    dark = black()
    seam = mat("seam", (0.07, 0.074, 0.085), 0.9)
    box((W, 0.04, D), (0, H - 0.02, 0), dark, 0.005)
    box((0.04, H - 0.04, D - 0.02), (W / 2 - 0.02, (H - 0.04) / 2, -0.01), dark)
    cx = -W / 2 + 0.24
    box((0.46, H - 0.04, D - 0.05), (cx, (H - 0.04) / 2, -0.025), dark)
    for i, y in enumerate((0.55, 0.33, 0.11)):
        box((0.44, 0.21, 0.025), (cx, y + 0.0, D / 2 - 0.035), dark, 0.004)
        box((0.16, 0.012, 0.004), (cx, y + 0.075, D / 2 - 0.021), seam, 0.001)
    box((W - 0.54, 0.3, 0.02), (0.22, H - 0.2, -D / 2 + 0.02), dark, 0.003)


def m_chair():
    """كرسي بقشرة بيضاء منحنية وأرجل خشبية ودعامات سلكية"""
    white = mat("shell", (0.90, 0.89, 0.86), 0.34, double=False)
    # (z, y, نصف العرض، تقعر الحواف)
    profile = [(0.235, 0.425, 0.17, 0.0), (0.215, 0.452, 0.205, 0.01), (0.13, 0.455, 0.225, 0.028),
               (0.0, 0.44, 0.225, 0.045), (-0.11, 0.447, 0.212, 0.058), (-0.175, 0.49, 0.195, 0.058),
               (-0.208, 0.57, 0.18, 0.045), (-0.232, 0.67, 0.18, 0.04), (-0.258, 0.77, 0.17, 0.036),
               (-0.272, 0.825, 0.135, 0.022), (-0.276, 0.845, 0.075, 0.008)]
    nv = 14
    verts = []
    for k, (z, y, hw, cup) in enumerate(profile):
        back = min(1.0, max(0.0, (k - 3) / 3))
        for j in range(nv + 1):
            u = j / nv * 2 - 1
            curve = cup * abs(u) ** 2.4
            verts.append((u * hw, y + curve * (1 - back) , z + curve * back * 1.3))
    o = obj("shell", verts, grid_faces(len(profile) - 1, nv), white)
    solid = o.modifiers.new("thick", "SOLIDIFY")
    solid.thickness = 0.016
    solid.offset = 0
    sub = o.modifiers.new("sub", "SUBSURF")
    sub.levels = sub.render_levels = 2
    wood = mat("chair_wood", rough=0.4, texture=wood_image())
    metal = black_metal()
    tops = [(-0.11, 0.40, 0.09), (0.11, 0.40, 0.09), (-0.11, 0.40, -0.09), (0.11, 0.40, -0.09)]
    feet = [(-0.23, 0.0, 0.22), (0.23, 0.0, 0.22), (-0.23, 0.0, -0.24), (0.23, 0.0, -0.24)]
    mids = []
    for t, f in zip(tops, feet):
        tube([t, f], 0.019, wood, 14, 0.011)
        tube([f, (f[0], 0.008, f[2])], 0.012, metal, 8)
        mids.append(Vector(t).lerp(Vector(f), 0.52))
    for a, b in ((0, 1), (2, 3), (0, 2), (1, 3), (0, 3), (1, 2)):
        tube([tuple(mids[a]), (tops[b][0] * 0.95, 0.395, tops[b][2] * 0.95)], 0.0045, metal, 6)
        tube([tuple(mids[b]), (tops[a][0] * 0.95, 0.395, tops[a][2] * 0.95)], 0.0045, metal, 6)
    box((0.27, 0.025, 0.23), (0, 0.405, 0), metal, 0.008)


def m_rug():
    rng = random.Random(11)
    W, D = 1.55, 0.9
    base = mat("rug_base", (0.56, 0.54, 0.51), 1.0)
    box((W - 0.03, 0.008, D - 0.03), (0, 0.004, 0), base, 0.003, 1)
    tones = [mat("tuft%d" % i, c, 1.0, double=True) for i, c in
             enumerate(((0.66, 0.64, 0.61), (0.53, 0.51, 0.49), (0.76, 0.74, 0.70), (0.45, 0.43, 0.41)))]
    data = [([], []) for _ in tones]
    nx, nz = 115, 68
    for i in range(nx):
        for j in range(nz):
            x = -W / 2 + (i + rng.uniform(0.1, 0.9)) * W / nx
            z = -D / 2 + (j + rng.uniform(0.1, 0.9)) * D / nz
            verts, faces = data[rng.choices(range(4), (5, 3, 2, 1))[0]]
            a = rng.uniform(0, math.tau)
            h = rng.uniform(0.016, 0.03)
            lean = (rng.uniform(-0.014, 0.014), rng.uniform(-0.014, 0.014))
            k = len(verts)
            r = 0.0072
            for t in range(3):
                verts.append((x + r * math.cos(a + t * 2.094), 0.007, z + r * math.sin(a + t * 2.094)))
            verts.append((x + lean[0], 0.007 + h, z + lean[1]))
            faces += [(k, k + 1, k + 3), (k + 1, k + 2, k + 3), (k + 2, k, k + 3)]
    for m, (verts, faces) in zip(tones, data):
        o = obj("tufts", verts, faces, m, True)
        # إضاءة ناعمة مثل الوبر: كل العموديات تميل للأعلى
        normals = [(Vector((v.co.x * 0, 0, 1))) for v in o.data.vertices]
        o.data.normals_split_custom_set_from_vertices(normals)


def shelf_board(length):
    box((length, 0.04, 0.24), (0, 0.02, 0), black(), 0.004)
    box((length - 0.1, 0.008, 0.012), (0, -0.003, -0.085), led(), 0.002)


def m_shelf():
    rng = random.Random(21)
    shelf_board(1.4)
    x = -0.68
    while x < 0.02:
        w = rng.uniform(0.022, 0.042)
        h = rng.uniform(0.19, 0.27)
        book((x + w / 2, 0.04, 0.0), w - 0.002, h, rng.uniform(0.14, 0.17), rng.choice(BOOK_COLORS))
        x += w
    y = 0.04
    for i, h in enumerate((0.034, 0.028, 0.03)):
        box((0.24 - i * 0.02, h, 0.17), (0.2, y + h / 2, 0.0), mat("stack%d" % i, BOOK_COLORS[(i * 2 + 1) % 7], 0.6), 0.004, rot_y=0.06 * (i - 1))
        y += h
    pot((0.43, 0.04, 0.0), 0.038, 0.08, mat("pot_black", (0.08, 0.08, 0.085), 0.35))
    for i in range(14):
        a, t = rng.uniform(0, 6.28), rng.uniform(0, 0.03)
        tube([(0.43, 0.11, 0), (0.43 + math.cos(a) * t * 2, 0.24 + rng.uniform(-0.04, 0.04), math.sin(a) * t * 2)],
             0.0016, mat("stick", (0.20, 0.16, 0.11), 0.8), 4)
    pot((0.55, 0.04, 0.0), 0.047, 0.085, mat("pot_black", (0, 0, 0)))
    bush((0.55, 0.12, 0.0), 0.085, 60, rng, 0.042)


def m_shelf_decor():
    rng = random.Random(8)
    shelf_board(1.4)
    pot_mat = mat("pot_black", (0.08, 0.08, 0.085), 0.35)
    pot((-0.5, 0.04, 0.0), 0.095, 0.16, pot_mat)
    bush((-0.5, 0.19, 0.0), 0.15, 110, rng, 0.065)
    for off, ln in ((0.0, 0.85), (0.07, 0.55), (-0.08, 0.35)):
        bpy_start = (-0.45 + off, 0.2, 0.1)
        tube([(-0.5 + off * 0.5, 0.2, 0.03), bpy_start, (bpy_start[0], 0.03, 0.14)], 0.0022, mat("stem", (0.24, 0.32, 0.14)), 5)
        vine((bpy_start[0], 0.04, 0.14), ln, rng, 0.05, 0.05)
    frame((-0.16, 0.155, 0.02), 0.19, 0.23, mat("frame_photo", rough=0.6, texture=image("frame_photo", mountain_picture())))
    lid = mat("box_lid", (0.11, 0.11, 0.115), 0.6)
    for x, w, h in ((0.19, 0.27, 0.13), (0.5, 0.21, 0.11)):
        box((w, h, 0.19), (x, 0.04 + h / 2, 0), mat("box_fabric", (0.09, 0.09, 0.095), 0.85), 0.008)
        box((w + 0.008, 0.028, 0.198), (x, 0.04 + h - 0.012, 0), lid, 0.005)
        box((0.07, 0.022, 0.004), (x, 0.04 + h * 0.45, 0.096), mat("label", (0.75, 0.73, 0.68), 0.6), 0.001)


def mountain_picture():
    img = Image.new("L", (192, 232), 236)
    d = ImageDraw.Draw(img)
    d.rectangle((24, 28, 168, 204), fill=190)
    d.polygon([(24, 204), (24, 160), (80, 82), (122, 150), (142, 122), (168, 165), (168, 204)], fill=85)
    d.polygon([(64, 104), (80, 82), (94, 105), (82, 100), (76, 110)], fill=225)
    return np.array(img.convert("RGB"))


def m_pegboard():
    W, H = 1.05, 0.56
    y, x = np.mgrid[0:H * 1000 // 1, 0:W * 1000 // 1]
    holes = ((x % 35 - 17.5) ** 2 + (y % 35 - 17.5) ** 2) < 36
    tex = np.where(holes[..., None], 4, 30).astype(np.uint8).repeat(3, axis=2)
    face = mat("pegboard", rough=0.45, metal=0.2, texture=image("pegboard", tex))
    box((W, H, 0.022), (0, H / 2, -0.012), black_metal(), 0.004)
    obj("holes", [(-W / 2 + 0.01, 0.01, 0.0), (W / 2 - 0.01, 0.01, 0.0), (W / 2 - 0.01, H - 0.01, 0.0), (-W / 2 + 0.01, H - 0.01, 0.0)],
        [(0, 1, 2, 3)], face, False, [(0, 0), (1, 0), (1, 1), (0, 1)])
    clip = black_metal()
    for pos, w, h, kind, seed, tilt in (((0.02, 0.20, 0.004), 0.17, 0.24, "note", 1, 0.02),
                                         ((0.24, 0.40, 0.004), 0.10, 0.13, "photo", 2, -0.04),
                                         ((0.40, 0.29, 0.004), 0.08, 0.10, "photo", 3, 0.03),
                                         ((0.23, 0.17, 0.005), 0.13, 0.20, "note", 4, 0.0),
                                         ((0.39, 0.13, 0.004), 0.09, 0.11, "photo", 5, -0.02)):
        card(pos, w, h, kind, seed, tilt)
        box((0.028, 0.012, 0.008), (pos[0], pos[1] + h / 2, 0.008), clip, 0.002)
    rng = random.Random(4)
    pot((-0.3, 0.09, 0.062), 0.06, 0.095, mat("pot_black", (0.08, 0.08, 0.085), 0.35))
    bush((-0.3, 0.18, 0.062), 0.11, 70, rng, 0.048)
    vine((-0.23, 0.18, 0.11), 0.28, rng, 0.04, 0.038)


def m_wall_art():
    frame((0, 0.31, 0.0), 0.44, 0.62, leaf_art())
    box((0.43, 0.61, 0.008), (0, 0.31, -0.012), black_metal(), 0)


def m_desk_lamp():
    metal = black_metal()
    lathe([(0, 0), (0.088, 0), (0.09, 0.012), (0.07, 0.022), (0, 0.022)], (0, 0, 0), metal)
    tube([(0, 0.02, 0), (0, 0.22, 0), (0.005, 0.33, 0), (0.05, 0.40, 0), (0.12, 0.43, 0), (0.19, 0.415, 0)], 0.008, metal, 10)
    lathe([(0.012, 0.11), (0.035, 0.10), (0.085, 0.0)], (0.2, 0.31, 0), mat("lampshade", (0.07, 0.07, 0.075), 0.4, 0.6, double=True))
    lathe([(0.0, 0.035), (0.04, 0.03), (0.0, 0.012)], (0.2, 0.31, 0), led())


def m_laptop():
    alu = mat("aluminium", (0.66, 0.67, 0.69), 0.32, 0.85)
    box((0.34, 0.008, 0.235), (0, 0.004, 0), alu, 0.004)
    box((0.34, 0.006, 0.235), (0, 0.0118, 0), alu, 0.0028)
    box((0.07, 0.002, 0.006), (0, 0.008, 0.118), mat("seam", (0.07, 0.074, 0.085)), 0.0008)


def m_pot_small():
    rng = random.Random(2)
    pot((0, 0, 0), 0.052, 0.095, mat("pot_grey", (0.33, 0.33, 0.34), 0.5))
    for i in range(120):
        a, r = rng.uniform(0, 6.28), rng.uniform(0, 0.038)
        x, z = math.cos(a) * r, math.sin(a) * r
        leaf((x, 0.088, z), (x * 14 + rng.uniform(-.2, .2), 1.0, z * 14 + rng.uniform(-.2, .2)),
             rng.uniform(0.05, 0.095), leaves_mat(rng.randrange(3)), rng.uniform(-1.5, 1.5))


def m_pencil_cup():
    rng = random.Random(6)
    metal = black_metal()
    lathe([(0.0, 0.004), (0.04, 0.004), (0.042, 0.0), (0.042, 0.006)], (0, 0, 0), metal)
    for i in range(28):
        a = math.tau * i / 28
        p = (0.042 * math.cos(a), 0, 0.042 * math.sin(a))
        tube([p, (p[0], 0.105, p[2])], 0.0014, metal, 4)
    for y in (0.035, 0.07, 0.105):
        tube([(0.042 * math.cos(math.tau * i / 28), y, 0.042 * math.sin(math.tau * i / 28)) for i in range(29)], 0.002, metal, 4)
    for i in range(7):
        a = rng.uniform(0, 6.28)
        col = ((0.08, 0.08, 0.08), (0.75, 0.73, 0.68), (0.45, 0.34, 0.2))[i % 3]
        tube([(math.cos(a) * 0.012, 0.008, math.sin(a) * 0.012), (math.cos(a) * 0.035, 0.17 + rng.uniform(-.02, .025), math.sin(a) * 0.035)],
             0.0038, mat("pencil%d" % (i % 3), col, 0.5), 6)


def m_books():
    x = -0.085
    for i, (w, h, c) in enumerate(((0.05, 0.23, 4), (0.035, 0.25, 3), (0.028, 0.225, 0), (0.04, 0.245, 2))):
        book((x + w / 2, 0.0, 0), w - 0.003, h, 0.17, BOOK_COLORS[c])
        x += w
    box((0.012, 0.13, 0.12), (x + 0.012, 0.065, 0), black_metal(), 0.002)


def m_hanging_plant():
    rng = random.Random(14)
    pot_y = 0.62
    pot((0, pot_y, 0), 0.095, 0.14, mat("pot_white", (0.74, 0.72, 0.68), 0.45))
    cord = mat("cord", (0.16, 0.13, 0.10), 0.9)
    for a in (0.3, 2.4, 4.5):
        tube([(math.cos(a) * 0.092, pot_y + 0.13, math.sin(a) * 0.092), (0, 1.18, 0)], 0.0028, cord, 5)
    tube([(0, 1.18, 0), (0, 1.3, 0)], 0.004, cord, 5)
    bush((0, pot_y + 0.14, 0), 0.14, 100, rng, 0.06)
    for x, z, ln in ((-0.1, 0.02, 0.62), (0.09, 0.05, 0.45), (0.0, 0.1, 0.7), (-0.05, 0.09, 0.32), (0.11, -0.02, 0.25)):
        tube([(x * 0.5, pot_y + 0.14, z * 0.5), (x, pot_y + 0.15, z), (x * 1.15, pot_y + 0.08, z * 1.15)], 0.0022, mat("stem", (0.24, 0.32, 0.14)), 5)
        vine((x * 1.15, pot_y + 0.08, z * 1.15), ln, rng, 0.04, 0.05)


def m_plant():
    rng = random.Random(31)
    pot((0, 0, 0), 0.17, 0.3, mat("pot_white", (0.74, 0.72, 0.68), 0.45))
    trunk = mat("stick", (0.20, 0.16, 0.11), 0.8)
    for i in range(16):
        a = i * 2.4
        top = (math.cos(a) * (0.05 + i * 0.006), 0.45 + i * 0.033, math.sin(a) * (0.05 + i * 0.006))
        tube([(0, 0.27, 0), (top[0] * 0.3, top[1] * 0.75, top[2] * 0.3), top], 0.004, trunk, 5)
        for k in range(5):
            d = (math.cos(a + k * 1.3), rng.uniform(-0.1, 0.8), math.sin(a + k * 1.3))
            leaf(top, d, rng.uniform(0.09, 0.14), leaves_mat(k), rng.uniform(-0.5, 0.5))


# ------------------------------------------------------------ ثوابت الغرفة
def curtain(width, height, material, waves, depth, seed, gather=1.0):
    nu, nv = int(waves * 14), 30
    verts = []
    for i in range(nu + 1):
        u = i / nu
        for j in range(nv + 1):
            v = j / nv
            fold = math.sin(u * waves * math.tau + noise.noise(Vector((u * 5, v, seed))) * 1.6)
            z = fold * depth * (0.55 + 0.45 * (1 - v)) + noise.noise(Vector((u * 9, v * 3, seed))) * 0.012
            x = (u - 0.5) * width * (1 - 0.05 * math.sin(v * math.pi) * gather)
            verts.append((x, v * height, z))
    return obj("curtain", verts, grid_faces(nu, nv, flip=True), material, True)


def m_curtain_dark():
    curtain(0.52, 2.3, mat("curtain_dark", (0.14, 0.135, 0.135), 0.85, normal=weave_normal(), double=True), 5, 0.04, 1)
    box((0.56, 0.02, 0.02), (0, 2.31, 0), black_metal(), 0.004)


def m_curtain_sheer():
    curtain(0.52, 2.28, mat("sheer", (0.96, 0.96, 0.95), 0.9, emit=(0.5, 0.52, 0.54), emit_power=0.35, alpha=0.42, double=True), 6, 0.025, 4)


def m_city_view():
    W, H = 768, 960
    rng = random.Random(9)
    y = np.linspace(0, 1, H)[:, None]
    sky = np.array([214, 224, 232]) * (1 - y) + np.array([244, 244, 240]) * y
    img = Image.fromarray(np.repeat(sky[:, None, :], W, 1).reshape(H, W, 3).astype(np.uint8))
    d = ImageDraw.Draw(img)
    for layer, (base, color, hmin, hmax) in enumerate(((650, (184, 194, 204), 30, 130), (700, (160, 170, 178), 20, 170), (760, (178, 176, 170), 15, 90))):
        x = 0
        while x < W:
            w, h = rng.randint(22, 58), rng.randint(hmin, hmax)
            d.rectangle((x, base - h, x + w, base + 80), fill=color)
            for wy in range(base - h + 6, base, 11):
                d.line((x + 4, wy, x + w - 4, wy), fill=tuple(c - 18 for c in color), width=2)
            x += w + rng.randint(0, 12)
    for _ in range(2600):
        cx, cy = rng.randint(0, W), rng.randint(720, H)
        r = rng.randint(7, 20)
        g = rng.randint(-22, 22)
        d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=(96 + g, 128 + g, 92 + g))
    img = img.filter(ImageFilter.GaussianBlur(1.4))
    m = mat("city", (0, 0, 0), 1.0, texture=None)
    bsdf = m.node_tree.nodes["Principled BSDF"]
    t = m.node_tree.nodes.new("ShaderNodeTexImage")
    t.image = image("city", np.array(img))
    m.node_tree.links.new(t.outputs["Color"], bsdf.inputs["Emission Color"])
    bsdf.inputs["Emission Strength"].default_value = 1.0
    obj("view", [(-0.5, 0, 0), (0.5, 0, 0), (0.5, 1, 0), (-0.5, 1, 0)], [(0, 1, 2, 3)], m, False, [(0, 0), (1, 0), (1, 1), (0, 1)])


def m_sockets():
    plate = mat("socket_white", (0.92, 0.91, 0.89), 0.3)
    hole = mat("seam", (0.07, 0.074, 0.085))
    for i in range(4):
        x = -0.135 + i * 0.09
        box((0.086, 0.086, 0.012), (x, 0, 0.006), plate, 0.005)
        if i < 2:
            box((0.028, 0.044, 0.006), (x, 0, 0.013), plate, 0.002)
        else:
            for dx, dy in ((-0.014, 0), (0.014, 0), (0, 0.018)):
                box((0.007, 0.016, 0.003), (x + dx, dy - 0.004, 0.013), hole, 0.001)


MODELS = {name[2:]: fn for name, fn in globals().items() if name.startswith("m_")}


def export(name):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _mats.clear()
    _imgs.clear()
    random.seed(1)
    MODELS[name]()
    path = os.path.join(OUT, name + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=True, export_yup=True,
                              export_animations=False, export_image_format="AUTO")
    tris = sum(len(p.vertices) - 2 for o in bpy.context.scene.objects if o.type == "MESH"
               for p in o.evaluated_get(bpy.context.evaluated_depsgraph_get()).data.polygons)
    print("MODEL %-14s tris=%-7d %4d KB" % (name, tris, os.path.getsize(path) // 1024), flush=True)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for n in sys.argv[1:] or MODELS:
        export(n)
