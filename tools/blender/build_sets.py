"""مجسمات المراحل 2-6: python tools/blender/build_sets.py [اسم ...]

الأثاث المنجّد يُنعَّم بـ Bevel ثم Subdivision، والصلب بحواف Bevel. وجه القطعة باتجاه +z.
"""
import math, os, random, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_models as core
from build_models import (B, mat, image, box, tube, lathe, obj, pillow, leaf, leaves_mat, bush, pot, book,
                          black, black_metal, led, weave_normal, wood_image, curtain, BOOK_COLORS)


# ------------------------------------------------------------ خامات
def fabric(name, color):
    return mat(name, color, 0.9, normal=weave_normal())


def oak():
    return mat("oak", (1, 1, 1), 0.48, texture=wood_image())


def walnut():
    return mat("walnut", (0.34, 0.22, 0.14), 0.42)


def white():
    return mat("lacquer", (0.90, 0.89, 0.86), 0.3)


def steel():
    return mat("steel", (0.70, 0.71, 0.72), 0.3, 0.9)


def brass():
    return mat("brass", (0.82, 0.64, 0.34), 0.28, 0.9)


def seam():
    return mat("seam", (0.05, 0.05, 0.055), 0.8)


def marble():
    rng = np.random.RandomState(5)
    y, x = np.mgrid[0:512, 0:512]
    warp = np.array(Image.fromarray((rng.rand(16, 16) * 255).astype(np.uint8)).resize((512, 512), Image.BICUBIC), float) / 255
    vein = (1 - np.abs(np.sin((x + y * 0.4) / 512 * math.pi * 3 + warp * 7))) ** 14
    base = np.array([232, 229, 222], float) - vein[..., None] * np.array([80, 78, 74])
    return mat("marble", (1, 1, 1), 0.25, texture=image("marble", np.clip(base, 0, 255).astype(np.uint8)))


def screen(name, top, bottom, power=0.9):
    """شاشة مضيئة بصورة تجريدية"""
    y = np.linspace(0, 1, 160)[:, None, None]
    img = np.array(top) * (1 - y) + np.array(bottom) * y
    img = np.repeat(img, 256, 1)
    xx = np.arange(256)[None, :]
    yy = np.arange(160)[:, None]
    for k in range(3):
        wave = 80 + k * 22 + np.sin(xx / (30.0 + k * 9) + k * 2) * 18
        img[yy > wave] *= 0.72
    m = mat(name, (0.02, 0.02, 0.025), 0.12)
    bsdf = m.node_tree.nodes["Principled BSDF"]
    t = m.node_tree.nodes.new("ShaderNodeTexImage")
    t.image = image(name, np.clip(img, 0, 255).astype(np.uint8))
    m.node_tree.links.new(t.outputs["Color"], bsdf.inputs["Emission Color"])
    bsdf.inputs["Emission Strength"].default_value = power
    return m


def flat_screen(pos, w, h, material):
    x, y, z = pos
    obj("screen", [(x - w / 2, y - h / 2, z), (x + w / 2, y - h / 2, z), (x + w / 2, y + h / 2, z), (x - w / 2, y + h / 2, z)],
        [(0, 1, 2, 3)], material, False, [(0, 0), (1, 0), (1, 1), (0, 1)])


def soft(size, pos, material, radius=0.05, rot_y=0.0):
    """كتلة منجّدة: Bevel يحدد الشكل ثم Subdivision ينعّمه"""
    o = box(size, pos, material, radius, 3, rot_y)
    o.modifiers.remove(o.modifiers["wn"])
    sub = o.modifiers.new("sub", "SUBSURF")
    sub.levels = sub.render_levels = 1
    return o


def cyl(radius, height, pos, material, sides=24, bevel=0.006):
    x, y, z = pos
    r, b = radius, min(bevel, radius * 0.4, height * 0.4)
    lathe([(0.0, 0.0), (r - b, 0.0), (r, b), (r, height - b), (r - b, height), (0.0, height)], (x, y, z), material, sides)


# ------------------------------------------------------------ غرفة النوم
def m_nightstand():
    w, h, d = 0.45, 0.5, 0.44
    for sx in (-1, 1):
        for sz in (-1, 1):
            tube([(sx * 0.19, 0.0, sz * 0.18), (sx * 0.17, 0.1, sz * 0.16)], 0.012, black_metal(), 10, 0.018)
    box((w, h - 0.09, d - 0.02), (0, (h - 0.09) / 2 + 0.09, -0.01), oak(), 0.012)
    box((w + 0.005, 0.025, d), (0, h - 0.012, 0), walnut(), 0.008)
    for y in (0.19, 0.36):
        box((w - 0.04, 0.15, 0.018), (0, y, d / 2 - 0.012), oak(), 0.006)
        box((0.13, 0.014, 0.018), (0, y + 0.035, d / 2 + 0.002), brass(), 0.005)


def m_table_lamp():
    lathe([(0.0, 0.0), (0.075, 0.0), (0.085, 0.02), (0.07, 0.09), (0.028, 0.16), (0.012, 0.19), (0.0, 0.19)],
          (0, 0, 0), mat("ceramic", (0.80, 0.74, 0.64), 0.35))
    cyl(0.006, 0.08, (0, 0.18, 0), brass(), 10)
    shade = mat("shade", (0.96, 0.90, 0.78), 0.9, emit=(1.0, 0.62, 0.28), emit_power=0.9, double=True)
    lathe([(0.12, 0.23), (0.082, 0.41)], (0, 0, 0), shade)


def m_double_bed():
    W, L = 1.78, 2.14
    frame = fabric("bed_linen", (0.50, 0.44, 0.38))
    for sx in (-1, 1):
        for sz in (-1, 1):
            box((0.07, 0.08, 0.07), (sx * 0.78, 0.04, sz * 0.94), walnut(), 0.012)
    soft((W, 0.24, L - 0.06), (0, 0.2, 0.02), frame, 0.06)
    # إضاءة مخفية تحت السرير
    for sx in (-1, 1):
        box((0.014, 0.014, L - 0.3), (sx * (W / 2 - 0.09), 0.075, 0), led(), 0.003, 1)
    box((W - 0.3, 0.014, 0.014), (0, 0.075, L / 2 - 0.12), led(), 0.003, 1)
    # لوح رأس منجّد بقنوات
    box((W + 0.02, 1.05, 0.05), (0, 0.55, -L / 2 + 0.025), frame, 0.02)
    for i in range(6):
        x = -W / 2 + (i + 0.5) * W / 6
        soft((W / 6 - 0.006, 0.62, 0.08), (x, 0.76, -L / 2 + 0.07), frame, 0.035)
    soft((W - 0.08, 0.2, L - 0.16), (0, 0.41, 0.04), fabric("sheet", (0.86, 0.84, 0.80)), 0.08)
    cover = fabric("quilt", (0.62, 0.60, 0.57))
    soft((W - 0.04, 0.09, L * 0.66), (0, 0.515, L * 0.16), cover, 0.045)
    for sx in (-1, 1):
        soft((0.05, 0.22, L * 0.66), (sx * (W / 2 - 0.035), 0.42, L * 0.16), cover, 0.024)
    soft((W, 0.04, 0.42), (0, 0.575, L * 0.33), fabric("throw", (0.45, 0.25, 0.16)), 0.018)
    for i, sx in enumerate((-1, 1)):
        pillow((sx * 0.42, 0.66, -0.76), 0.7, 0.2, 0.42, fabric("sheet", (0.86, 0.84, 0.80)), math.radians(38), i)
        pillow((sx * 0.36, 0.67, -0.52), 0.46, 0.15, 0.32, fabric("cushion", (0.34, 0.37, 0.33)), math.radians(55), i + 4)


def m_curtain():
    cloth = mat("drape", (0.66, 0.56, 0.45), 0.9, normal=weave_normal(), double=True)
    curtain(0.54, 2.28, cloth, 5, 0.035, 3)
    box((0.6, 0.022, 0.022), (0, 2.31, 0), brass(), 0.008)
    for x in (-0.3, 0.3):
        cyl(0.02, 0.03, (x, 2.295, 0), brass(), 12)


def rug(W, D, colors, border):
    """سجادة منسوجة: سطح محبوك بنقش وحواف وأهداب"""
    rng = np.random.RandomState(8)
    px, pz = 512, int(512 * D / W)
    img = np.ones((pz, px, 3)) * np.array(colors[0], float)
    y, x = np.mgrid[0:pz, 0:px]
    img[(np.abs((x % 96) - 48) + np.abs((y % 96) - 48)) < 26] = colors[1]
    for m, t in ((22, border), (34, colors[1])):
        edge = (x > m) & (x < px - m) & (y > m) & (y < pz - m)
        edge &= ~((x > m + 6) & (x < px - m - 6) & (y > m + 6) & (y < pz - m - 6))
        img[edge] = t
    img += (rng.rand(pz, px, 1) - 0.5) * 34
    tex = image("rugtex", np.clip(img, 0, 255).astype(np.uint8))
    m = mat("woven", rough=0.92, texture=tex, normal=weave_normal())
    o = box((W - 0.06, 0.016, D), (0, 0.008, 0), m, 0.006, 2)
    layer = o.data.uv_layers[0]
    for loop in o.data.loops:
        co = o.data.vertices[loop.vertex_index].co
        layer.data[loop.index].uv = (co.x / (W - 0.06) + 0.5, co.y / D + 0.5)
    fringe = mat("fringe", tuple(c / 255 for c in colors[0]), 0.95)
    for sx in (-1, 1):
        for i in range(int(D / 0.02)):
            z = -D / 2 + 0.01 + i * 0.02
            tube([(sx * (W / 2 - 0.035), 0.008, z), (sx * W / 2, 0.003, z + rng.uniform(-0.005, 0.005))], 0.0028, fringe, 4)


def m_rug_big():
    rug(2.4, 1.7, ((196, 184, 164), (164, 146, 122)), (104, 86, 70))


# ------------------------------------------------------------ المعيشة
def upholstered(W, D, seats, cloth):
    arm = 0.17
    for sx in (-1, 1):
        for sz in (-1, 1):
            tube([(sx * (W / 2 - 0.08), 0.0, sz * (D / 2 - 0.09)), (sx * (W / 2 - 0.1), 0.11, sz * (D / 2 - 0.11))],
                 0.016, walnut(), 10, 0.027)
    soft((W - 0.02, 0.2, D - 0.04), (0, 0.21, 0.0), cloth, 0.05)
    soft((W - 0.04, 0.46, 0.2), (0, 0.52, -D / 2 + 0.11), cloth, 0.08)
    for sx in (-1, 1):
        soft((arm, 0.34, D - 0.02), (sx * (W / 2 - arm / 2), 0.44, 0), cloth, 0.075)
    sw = (W - arm * 2) / seats
    for i in range(seats):
        x = -W / 2 + arm + sw * (i + 0.5)
        soft((sw - 0.008, 0.17, D - 0.24), (x, 0.385, 0.1), cloth, 0.065)
        soft((sw - 0.02, 0.36, 0.17), (x, 0.65, -D / 2 + 0.27), cloth, 0.075)


def m_sofa():
    cloth = fabric("sofa_grey", (0.54, 0.52, 0.49))
    upholstered(2.1, 0.9, 3, cloth)
    pillow((-0.6, 0.62, -0.08), 0.38, 0.13, 0.36, fabric("rust", (0.62, 0.31, 0.17)), math.radians(72), 2)
    pillow((0.62, 0.62, -0.08), 0.38, 0.13, 0.36, fabric("sage", (0.36, 0.43, 0.34)), math.radians(72), 5)


def m_armchair():
    upholstered(0.85, 0.84, 1, fabric("boucle", (0.72, 0.66, 0.57)))
    pillow((0.0, 0.62, -0.06), 0.36, 0.12, 0.32, fabric("rust", (0.62, 0.31, 0.17)), math.radians(72), 8)


def m_coffee_table():
    W, H, D = 1.0, 0.4, 0.6
    box((W, 0.035, D), (0, H - 0.018, 0), marble(), 0.016)
    for sx in (-1, 1):
        x = sx * (W / 2 - 0.1)
        for sz in (-1, 1):
            tube([(x, 0.012, sz * 0.22), (x, H - 0.035, sz * 0.22)], 0.014, black_metal(), 10)
        tube([(x, 0.014, -0.22), (x, 0.014, 0.22)], 0.014, black_metal(), 10)
    box((W - 0.28, 0.018, D - 0.2), (0, 0.14, 0), oak(), 0.006)
    for i, h in enumerate((0.028, 0.022)):
        box((0.24 - i * 0.03, h, 0.17), (-0.2, 0.149 + h / 2 + i * 0.028, 0.02), mat("mag%d" % i, BOOK_COLORS[i * 3], 0.6), 0.003, rot_y=i * 0.2)


def m_tv_unit():
    W, H, D = 1.6, 0.45, 0.42
    for sx in (-1, 1):
        for sz in (-1, 1):
            tube([(sx * 0.7, 0.0, sz * 0.14), (sx * 0.68, 0.1, sz * 0.13)], 0.014, black_metal(), 10, 0.022)
    box((W, H - 0.1, D), (0, (H - 0.1) / 2 + 0.1, 0), walnut(), 0.014)
    for i in range(3):
        box((W / 3 - 0.02, H - 0.15, 0.012), ((i - 1) * W / 3, (H - 0.1) / 2 + 0.1, D / 2), black(), 0.005)
    box((W - 0.2, 0.01, 0.012), (0, 0.094, D / 2 - 0.05), led(), 0.003, 1)


def m_tv_float():
    W, H, D = 1.8, 0.34, 0.4
    box((W, H, D), (0, H / 2, 0), oak(), 0.016)
    box((W + 0.004, 0.02, D + 0.004), (0, H - 0.01, 0), white(), 0.008)
    for i in range(3):
        box((W / 3 - 0.014, H - 0.06, 0.012), ((i - 1) * W / 3, H / 2 - 0.01, D / 2), oak(), 0.005)
        box((0.14, 0.008, 0.008), ((i - 1) * W / 3, H - 0.075, D / 2 + 0.008), seam(), 0.002)
    box((W - 0.16, 0.012, 0.016), (0, -0.008, -D / 2 + 0.08), led(), 0.003, 1)


def m_tv():
    W = 1.1
    box((0.42, 0.016, 0.17), (0, 0.008, 0), black_metal(), 0.006)
    box((0.07, 0.1, 0.025), (0, 0.06, -0.02), black_metal(), 0.008)
    box((W, 0.62, 0.035), (0, 0.39, -0.01), black_metal(), 0.008)
    flat_screen((0, 0.39, 0.009), W - 0.025, 0.595, screen("tv_img", (44, 66, 104), (214, 140, 96), 0.55))


def m_lamp():
    cyl(0.16, 0.025, (0, 0, 0), black_metal(), 32)
    cyl(0.013, 1.32, (0, 0.02, 0), brass(), 12)
    shade = mat("shade", (0.96, 0.90, 0.78), 0.9, emit=(1.0, 0.62, 0.28), emit_power=0.9, double=True)
    lathe([(0.178, 1.28), (0.12, 1.58)], (0, 0, 0), shade)


def m_wardrobe():
    W, H, D = 1.4, 2.2, 0.6
    body = oak()
    for x in (-W / 2 + 0.015, 0.0, W / 2 - 0.015):
        box((0.03, H, D), (x, H / 2, 0), body, 0.006)
    for y in (0.015, H - 0.015):
        box((W, 0.03, D), (0, y, 0), body, 0.006)
    box((W - 0.03, H - 0.03, 0.02), (0, H / 2, -D / 2 + 0.012), walnut(), 0.003)
    # القسم الأيسر: باب مغلق، والأيمن: مفتوح بإضاءة داخلية
    box((W / 2 - 0.025, H - 0.07, 0.022), (-W / 4, H / 2, D / 2 - 0.012), white(), 0.008)
    box((0.016, 0.42, 0.02), (-0.06, 1.1, D / 2 + 0.008), brass(), 0.006)
    for y in (0.35, 0.65, 1.85):
        box((W / 2 - 0.035, 0.024, D - 0.04), (W / 4, y, 0), body, 0.005)
    box((W / 2 - 0.08, 0.012, 0.016), (W / 4, 1.83, D / 2 - 0.07), led(), 0.003, 1)
    tube([(0.04, 1.74, 0), (W / 2 - 0.04, 1.74, 0)], 0.011, steel(), 10)
    rng = random.Random(4)
    for i in range(8):
        x = 0.11 + i * 0.072
        color = [(0.86, 0.84, 0.80), (0.30, 0.34, 0.40), (0.55, 0.40, 0.30), (0.16, 0.17, 0.19)][i % 4]
        tube([(x, 1.74, 0), (x, 1.69, 0)], 0.003, steel(), 6)
        soft((0.045, rng.uniform(0.7, 0.92), 0.4), (x, 1.25, 0), fabric("cloth%d" % (i % 4), color), 0.02)
    for i, y in enumerate((0.03, 0.362, 0.662)):
        for k in range(2):
            soft((0.24, 0.1 + 0.03 * (i == 0), 0.34), (0.19 + k * 0.32, y + 0.065 + 0.015 * (i == 0), 0), fabric("cloth%d" % ((i + k) % 4), BOOK_COLORS[(i + k * 3) % 7]), 0.03)


# ------------------------------------------------------------ المكتب والألعاب
def m_monitor():
    box((0.26, 0.014, 0.17), (0, 0.007, 0), black_metal(), 0.006)
    box((0.045, 0.17, 0.025), (0, 0.09, -0.05), black_metal(), 0.008)
    box((0.78, 0.35, 0.028), (0, 0.29, -0.025), black_metal(), 0.007)
    flat_screen((0, 0.293, -0.008), 0.755, 0.32, screen("mon_img", (30, 24, 72), (30, 170, 190), 0.9))


def m_keyboard():
    box((0.46, 0.022, 0.17), (0, 0.011, 0), black_metal(), 0.008)
    key = mat("keycap", (0.20, 0.21, 0.24), 0.45)
    accent = mat("keycap_accent", (0.92, 0.45, 0.14), 0.45)
    for row in range(4):
        for col in range(12):
            box((0.03, 0.012, 0.028), (-0.198 + col * 0.036, 0.028, -0.052 + row * 0.035), accent if (row, col) in ((0, 0), (3, 11)) else key, 0.004, 2)
    box((0.42, 0.005, 0.005), (0, 0.006, 0.086), led(), 0.001, 1)


def m_pc():
    W, H, D = 0.25, 0.5, 0.5
    for sx in (-1, 1):
        for sz in (-1, 1):
            box((0.04, 0.025, 0.04), (sx * 0.09, 0.012, sz * 0.21), black_metal(), 0.008)
    box((W, H - 0.03, D), (0, H / 2 + 0.01, 0), black(), 0.022)
    glass = mat("glass", (0.30, 0.34, 0.40), 0.06, alpha=0.35)
    box((0.004, H - 0.1, D - 0.1), (-W / 2 - 0.003, H / 2 + 0.01, 0), glass, 0.001, 1)
    for y in (0.14, 0.27, 0.4):
        ring = [(math.cos(i / 24 * math.tau) * 0.052, y + math.sin(i / 24 * math.tau) * 0.052, D / 2 + 0.004) for i in range(25)]
        tube(ring, 0.006, led(), 8)
        cyl(0.016, 0.012, (0, y - 0.006, D / 2), black_metal(), 14, 0.003)


def m_gdesk():
    W, H, D = 1.8, 0.75, 0.7
    box((W, 0.038, D), (0, H - 0.019, 0), black(), 0.014)
    box((0.86, 0.004, 0.34), (-0.05, H + 0.002, 0.12), fabric("mousepad", (0.13, 0.14, 0.18)), 0.0015, 1)
    for sx in (-1, 1):
        x = sx * (W / 2 - 0.12)
        tube([(x, 0.03, -0.26), (x, H - 0.04, -0.1)], 0.028, black_metal(), 12)
        tube([(x, 0.03, 0.26), (x, H - 0.04, -0.1)], 0.028, black_metal(), 12)
        box((0.07, 0.04, 0.64), (x, 0.022, 0), black_metal(), 0.012)
    box((W - 0.3, 0.1, 0.02), (0, H - 0.1, -0.2), black_metal(), 0.008)
    box((W - 0.06, 0.012, 0.012), (0, H - 0.045, -D / 2 + 0.004), led(), 0.003, 1)


def m_gdesk_side():
    """الذراع الجانبي لمكتب الزاوية"""
    W, H, D = 1.0, 0.75, 0.55
    box((W, 0.038, D), (0, H - 0.019, 0), black(), 0.014)
    box((0.4, H - 0.04, D - 0.04), (W / 2 - 0.2, (H - 0.04) / 2, 0), black(), 0.012)
    for y in (0.14, 0.36, 0.58):
        box((0.37, 0.2, 0.012), (W / 2 - 0.2, y, D / 2 - 0.02), black(), 0.006)
        box((0.14, 0.012, 0.012), (W / 2 - 0.2, y + 0.06, D / 2 - 0.008), steel(), 0.004)
    box((0.06, H - 0.04, D - 0.1), (-W / 2 + 0.05, (H - 0.04) / 2, 0), black_metal(), 0.014)


def m_speaker():
    box((0.13, 0.22, 0.13), (0, 0.11, 0), black(), 0.022)
    for y, r in ((0.075, 0.043), (0.165, 0.022)):
        ring = [(math.cos(i / 20 * math.tau) * r, y + math.sin(i / 20 * math.tau) * r, 0.067) for i in range(21)]
        tube(ring, 0.006, black_metal(), 8)
    box((0.07, 0.006, 0.004), (0, 0.018, 0.066), led(), 0.001, 1)


def m_gchair():
    fab = fabric("gfab", (0.14, 0.15, 0.18))
    accent = fabric("gaccent", (0.90, 0.40, 0.12))
    for i in range(5):
        a = math.tau * i / 5
        tube([(0, 0.11, 0), (math.sin(a) * 0.29, 0.07, math.cos(a) * 0.29)], 0.022, black_metal(), 10, 0.016)
        cyl(0.028, 0.05, (math.sin(a) * 0.29, 0.0, math.cos(a) * 0.29), black(), 14)
    cyl(0.032, 0.32, (0, 0.1, 0), steel(), 16)
    soft((0.52, 0.12, 0.5), (0, 0.47, 0), fab, 0.055)
    soft((0.46, 0.76, 0.11), (0, 0.93, -0.23), fab, 0.055)
    soft((0.3, 0.14, 0.09), (0, 1.2, -0.17), accent, 0.04)
    for sx in (-1, 1):
        soft((0.09, 0.62, 0.14), (sx * 0.21, 0.88, -0.215), accent, 0.04)
        soft((0.09, 0.09, 0.46), (sx * 0.22, 0.52, 0.02), accent, 0.04)
        tube([(sx * 0.3, 0.43, -0.02), (sx * 0.3, 0.66, -0.02)], 0.018, black_metal(), 10)
        soft((0.07, 0.04, 0.3), (sx * 0.3, 0.68, 0.0), black(), 0.018)


def m_led_panel():
    """ألواح إضاءة سداسية على الجدار"""
    centres = [(-0.27, 0.16), (-0.09, 0.26), (0.09, 0.16), (0.27, 0.26), (-0.09, 0.47)]
    colors = [(1.0, 0.45, 0.12), (0.15, 0.7, 1.0), (0.75, 0.25, 1.0), (1.0, 0.45, 0.12), (0.15, 0.7, 1.0)]
    for i, ((cx, cy), c) in enumerate(zip(centres, colors)):
        glow = mat("hex%d" % (i % 3), c, 0.4, emit=c, emit_power=1.6)
        for r, z, m in ((0.102, 0.012, black_metal()), (0.088, 0.02, glow)):
            pts = [(cx + math.cos(k * math.pi / 3) * r, cy + math.sin(k * math.pi / 3) * r, z) for k in range(6)]
            back = [(x, y, 0.0) for x, y, _ in pts]
            faces = [tuple(range(6))] + [(k, k + 6, (k + 1) % 6 + 6, (k + 1) % 6) for k in range(6)]
            obj("hex", pts + back, faces, m, False)


def m_collect_shelf():
    W, D = 1.2, 0.22
    for y in (0.0, 0.34):
        box((W, 0.028, D), (0, y + 0.014, 0), black(), 0.008)
        box((W - 0.08, 0.008, 0.012), (0, y - 0.003, D / 2 - 0.03), led(), 0.002, 1)
    for sx in (-1, 1):
        box((0.028, 0.34, D), (sx * (W / 2 - 0.014), 0.17, 0), black(), 0.008)
    rng = random.Random(6)
    colors = [(0.90, 0.40, 0.12), (0.15, 0.60, 0.85), (0.88, 0.86, 0.82), (0.55, 0.25, 0.75)]
    for row, y in enumerate((0.028, 0.368)):
        x = -0.52
        i = row
        while x < 0.5:
            c = colors[i % 4]
            m = mat("toy%d" % (i % 4), c, 0.32)
            kind = i % 3
            if kind == 0:  # مجسم صغير
                cyl(0.03, 0.02, (x, y, 0), black_metal(), 14)
                lathe([(0.0, 0.02), (0.035, 0.02), (0.02, 0.09), (0.0, 0.1)], (x, y, 0), m, 16)
                lathe([(0.0, 0.095), (0.026, 0.11), (0.03, 0.13), (0.02, 0.155), (0.0, 0.16)], (x, y, 0), m, 16)
                x += 0.11
            elif kind == 1:  # علب ألعاب
                for k in range(4):
                    book((x + k * 0.028, y, 0), 0.024, rng.uniform(0.17, 0.2), 0.14, BOOK_COLORS[(i + k) % 7])
                x += 0.17
            else:
                box((0.09, 0.09, 0.09), (x + 0.02, y + 0.045, 0), m, 0.022)
                x += 0.15
            i += 1


# ------------------------------------------------------------ المطبخ
def m_island():
    W, H, D = 1.8, 0.95, 0.85
    box((W - 0.1, H - 0.05, D - 0.32), (0, (H - 0.05) / 2, -0.12), mat("cab_green", (0.24, 0.31, 0.27), 0.42), 0.012)
    for x in (-W / 2 + 0.05, W / 2 - 0.05):
        box((0.05, H - 0.04, D - 0.02), (x, (H - 0.04) / 2, 0), oak(), 0.01)
    box((W, 0.045, D), (0, H - 0.022, 0), marble(), 0.016)
    for i in range(3):
        x = (i - 1) * 0.56
        box((0.54, H - 0.16, 0.012), (x, (H - 0.05) / 2, -D / 2 + 0.03), mat("cab_green", (0, 0, 0), 1), 0.005)
        box((0.16, 0.012, 0.016), (x, H - 0.16, -D / 2 + 0.018), brass(), 0.005)
    for i in range(22):
        box((0.035, H - 0.16, 0.022), (-0.74 + i * 0.0705, (H - 0.05) / 2, 0.055), oak(), 0.008)
    box((W - 0.16, 0.01, 0.012), (0, 0.04, 0.06), led(), 0.003, 1)


def m_counter():
    """وحدة مطبخ جدارية: خزائن سفلية وسطح رخام وموقد ومغسلة ورفوف علوية"""
    W, D = 2.4, 0.6
    green = mat("cab_green", (0.24, 0.31, 0.27), 0.42)
    box((W, 0.08, D - 0.08), (0, 0.04, -0.04), seam(), 0.006)
    box((W, 0.8, D - 0.03), (0, 0.48, -0.015), green, 0.01)
    for i in range(4):
        x = -W / 2 + (i + 0.5) * W / 4
        box((W / 4 - 0.012, 0.76, 0.016), (x, 0.48, D / 2 - 0.022), green, 0.006)
        box((0.16, 0.012, 0.018), (x, 0.8, D / 2 - 0.006), brass(), 0.005)
    box((W + 0.01, 0.04, D), (0, 0.9, 0), marble(), 0.014)
    box((W, 0.55, 0.02), (0, 1.19, -D / 2 + 0.012), marble(), 0.004)
    box((0.56, 0.008, 0.42), (-0.55, 0.925, 0.02), mat("hob", (0.11, 0.118, 0.133), 0.12), 0.003, 1)
    for x, z, r in ((-0.69, -0.07, 0.07), (-0.41, -0.07, 0.055), (-0.69, 0.12, 0.055), (-0.41, 0.12, 0.07)):
        tube([(x + math.cos(i / 20 * math.tau) * r, 0.931, z + math.sin(i / 20 * math.tau) * r) for i in range(21)], 0.003, steel(), 6)
    box((0.5, 0.006, 0.38), (0.62, 0.924, 0.02), steel(), 0.002, 1)
    box((0.42, 0.004, 0.3), (0.62, 0.928, 0.02), mat("basin", (0.36, 0.37, 0.39), 0.3, 0.9), 0.001, 1)
    tube([(0.62, 0.92, -0.2), (0.62, 1.18, -0.2), (0.62, 1.22, -0.13), (0.62, 1.2, -0.06), (0.62, 1.14, -0.05)], 0.014, brass(), 10)
    box((W, 0.032, 0.26), (0, 1.5, -D / 2 + 0.13), oak(), 0.008)
    box((W - 0.1, 0.01, 0.012), (0, 1.482, -D / 2 + 0.22), led(), 0.003, 1)
    x = -1.05
    for i in range(9):
        c = [(0.90, 0.88, 0.83), (0.66, 0.44, 0.30), (0.24, 0.31, 0.27)][i % 3]
        cyl(0.045 + 0.012 * (i % 2), 0.11 + 0.035 * (i % 3), (x, 1.516, -0.17), mat("jar%d" % (i % 3), c, 0.3), 18, 0.014)
        x += 0.26


def m_fridge():
    W, H, D = 0.72, 1.9, 0.7
    silver = mat("fridge", (0.74, 0.75, 0.77), 0.35, 0.35)
    box((W, H - 0.04, D - 0.04), (0, H / 2 + 0.02, -0.02), silver, 0.022)
    for y, h in ((0.36, 0.64), (1.31, 1.2)):
        box((W - 0.008, h, 0.04), (0, y + 0.02, D / 2 - 0.028), silver, 0.014)
    for y0, y1 in ((0.45, 0.63), (0.85, 1.35)):
        tube([(-0.27, y0, D / 2 - 0.008), (-0.27, y0 + 0.02, D / 2 + 0.028), (-0.27, y1 - 0.02, D / 2 + 0.028), (-0.27, y1, D / 2 - 0.008)], 0.012, black_metal(), 10)
    box((0.16, 0.24, 0.006), (0.14, 1.35, D / 2 - 0.006), mat("dispenser", (0.11, 0.118, 0.133), 0.15), 0.002, 1)


def m_bar_stool():
    for sx in (-1, 1):
        for sz in (-1, 1):
            tube([(sx * 0.17, 0.0, sz * 0.17), (sx * 0.12, 0.66, sz * 0.12)], 0.014, black_metal(), 10, 0.018)
    ring = [(math.cos(i / 28 * math.tau) * 0.205, 0.24, math.sin(i / 28 * math.tau) * 0.205) for i in range(29)]
    tube(ring, 0.009, brass(), 8)
    cyl(0.17, 0.03, (0, 0.655, 0), oak(), 32, 0.008)
    soft((0.34, 0.07, 0.34), (0, 0.72, 0), fabric("cognac", (0.62, 0.36, 0.20)), 0.033)


def m_pendant():
    """ثلاث مصابيح معلقة فوق الجزيرة (نقطة الأصل أسفل الأغطية، والسلك إلى السقف)"""
    glow = mat("led_warm", (1.0, 0.8, 0.55), 0.5, emit=(1.0, 0.55, 0.22), emit_power=4.0)
    box((1.3, 0.03, 0.09), (0, 0.835, 0), brass(), 0.01)
    for x in (-0.5, 0.0, 0.5):
        tube([(x, 0.82, 0), (x, 0.24, 0)], 0.004, black_metal(), 6)
        lathe([(0.135, 0.02), (0.115, 0.1), (0.07, 0.17), (0.02, 0.21), (0.014, 0.25), (0.0, 0.25)], (x, 0, 0), mat("dome", (0.11, 0.118, 0.133), 0.35, 0.6, double=True))
        cyl(0.05, 0.035, (x, 0.04, 0), glow, 18, 0.015)


def m_fruit_bowl():
    lathe([(0.0, 0.0), (0.07, 0.0), (0.075, 0.012), (0.14, 0.07), (0.148, 0.075), (0.135, 0.072), (0.07, 0.022), (0.0, 0.018)],
          (0, 0, 0), mat("ceramic", (0.80, 0.74, 0.64), 0.35))
    rng = random.Random(2)
    fruit = [(0.90, 0.45, 0.10), (0.72, 0.14, 0.12), (0.80, 0.70, 0.18), (0.40, 0.58, 0.18)]
    spots = [(-0.055, 0.055, -0.02), (0.05, 0.055, -0.04), (0.02, 0.055, 0.05), (-0.04, 0.055, 0.055), (0.0, 0.105, 0.0), (0.065, 0.06, 0.035)]
    for i, (x, y, z) in enumerate(spots):
        r = rng.uniform(0.032, 0.04)
        profile = [(math.sin(k / 10 * math.pi) * r, -math.cos(k / 10 * math.pi) * r) for k in range(11)]
        lathe(profile, (x, y, z), mat("fruit%d" % (i % 4), fruit[i % 4], 0.42), 18)


# ------------------------------------------------------------ عناصر متكررة (MultiMesh)
def m_stair_tread():
    """درجة سلم بعرض 1م وعمق 0.26م، أعلى سطحها عند y=0"""
    box((1.0, 0.055, 0.27), (0, -0.0275, 0), oak(), 0.018, 3)


def m_wood_slat():
    """لوح جداري بارتفاع 1م (يُمدد في اللعبة)"""
    box((0.065, 1.0, 0.028), (0, 0.5, 0.014), oak(), 0.01, 3)


core.MODELS.clear()
core.MODELS.update({name[2:]: fn for name, fn in globals().items() if name.startswith("m_")})

if __name__ == "__main__":
    for n in sys.argv[1:] or list(core.MODELS):
        core.export(n)
