extends RefCounted
# Item models built from lathe meshes and boxes, with procedural textures
const Tex = preload("res://scripts/tex.gd")
static var cache = {}

static func boxm(size):
    var k = "b" + str(size)
    if not cache.has(k):
        var b = BoxMesh.new()
        b.size = size
        cache[k] = b
    return cache[k]

static func sph(r):
    var k = "s" + str(r)
    if not cache.has(k):
        var s = SphereMesh.new()
        s.radius = r
        s.height = r * 2.0
        s.radial_segments = 10
        s.rings = 5
        cache[k] = s
    return cache[k]

static func P(a):
    var out = []
    for i in range(0, a.size(), 2):
        out.append(Vector2(a[i], a[i + 1]))
    return out

static func lathe(pts, seg = 14):
    var k = "l" + str(pts) + str(seg)
    if cache.has(k):
        return cache[k]
    var n = pts.size()
    var vs = PackedVector3Array()
    var ns = PackedVector3Array()
    var uvs = PackedVector2Array()
    var idx = PackedInt32Array()
    for i in range(n):
        var t = pts[mini(i + 1, n - 1)] - pts[maxi(i - 1, 0)]
        var nl = Vector2(t.y, -t.x).normalized()
        for j in range(seg + 1):
            var ang = TAU * j / seg
            var dir = Vector3(cos(ang), 0, sin(ang))
            vs.append(Vector3(dir.x * pts[i].x, pts[i].y, dir.z * pts[i].x))
            ns.append(Vector3(dir.x * nl.x, nl.y, dir.z * nl.x))
            uvs.append(Vector2(float(j) / seg, float(i) / (n - 1)))
    for i in range(n - 1):
        for j in range(seg):
            var a0 = i * (seg + 1) + j
            var b0 = (i + 1) * (seg + 1) + j
            idx.append_array(PackedInt32Array([a0, a0 + 1, b0, b0, a0 + 1, b0 + 1]))
    var arr = []
    arr.resize(Mesh.ARRAY_MAX)
    arr[Mesh.ARRAY_VERTEX] = vs
    arr[Mesh.ARRAY_NORMAL] = ns
    arr[Mesh.ARRAY_TEX_UV] = uvs
    arr[Mesh.ARRAY_INDEX] = idx
    var m = ArrayMesh.new()
    m.add_surface_from_primitive_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
    cache[k] = m
    return m

static func mi(par, mesh, pos, mat, rot = Vector3.ZERO):
    var m = MeshInstance3D.new()
    m.mesh = mesh
    m.material_override = mat
    m.position = pos
    m.rotation_degrees = rot
    m.visibility_range_end = 70.0
    par.add_child(m)
    return m

static func bx(par, size, pos, mat, rot = Vector3.ZERO):
    return mi(par, boxm(size), pos, mat, rot)

static func pl(par, size, pos, mat, rot = Vector3.ZERO):
    var k = "pl" + str(size)
    if not cache.has(k):
        var p = PlaneMesh.new()
        p.size = size
        cache[k] = p
    return mi(par, cache[k], pos, mat, rot)

static func make_medkit():
    var r = Node3D.new()
    var wh = Tex.mat(Color(0.95, 0.95, 0.97), "plastic", 2.0, false, false, 0.25)
    var rd = Tex.mat(Color(0.85, 0.08, 0.08), "", 1.0, false, false, 0.5)
    var gy = Tex.mat(Color(0.5, 0.5, 0.55), "metal", 3.0)
    bx(r, Vector3(0.36, 0.14, 0.14), Vector3(0, 0.07, 0), wh)
    bx(r, Vector3(0.37, 0.09, 0.15), Vector3(0, 0.185, 0), wh)
    bx(r, Vector3(0.12, 0.004, 0.04), Vector3(0, 0.232, 0.01), rd)
    bx(r, Vector3(0.04, 0.004, 0.12), Vector3(0, 0.232, 0.01), rd)
    bx(r, Vector3(0.1, 0.03, 0.004), Vector3(0, 0.19, -0.077), rd)
    bx(r, Vector3(0.03, 0.08, 0.004), Vector3(0, 0.19, -0.077), rd)
    bx(r, Vector3(0.1, 0.015, 0.02), Vector3(0, 0.24, 0.055), gy)
    bx(r, Vector3(0.03, 0.05, 0.01), Vector3(-0.12, 0.14, -0.075), gy)
    bx(r, Vector3(0.03, 0.05, 0.01), Vector3(0.12, 0.14, -0.075), gy)
    return r

static func make_battery():
    var r = Node3D.new()
    var dark = Tex.mat(Color(0.12, 0.12, 0.13), "metal", 3.0, false, false, 0.15)
    var lab = Tex.mat(Color(1, 1, 1), "label_battery", 1.0, false, false, 0.45, false)
    var gold = Tex.mat(Color(0.95, 0.75, 0.25), "metal", 3.0, false, false, 0.4)
    mi(r, lathe(P([0, 0, 0.085, 0, 0.09, 0.012, 0.09, 0.30, 0.085, 0.312, 0, 0.312])), Vector3.ZERO, dark)
    mi(r, lathe(P([0.0915, 0.04, 0.0915, 0.28])), Vector3.ZERO, lab)
    mi(r, lathe(P([0, 0.31, 0.035, 0.31, 0.035, 0.345, 0.028, 0.352, 0, 0.352]), 10), Vector3.ZERO, gold)
    return r

static func make_ammo():
    var r = Node3D.new()
    var ol = Tex.mat(Color(1, 1, 1), "olive", 2.5, false, false, 0.25)
    var dk = Tex.mat(Color(0.1, 0.12, 0.08), "metal", 2.0)
    var mt = Tex.mat(Color(0.6, 0.6, 0.62), "metal", 3.0)
    var brass = Tex.mat(Color(0.9, 0.7, 0.25), "metal", 3.0, false, false, 0.3)
    bx(r, Vector3(0.4, 0.14, 0.18), Vector3(0, 0.07, 0), ol)
    bx(r, Vector3(0.41, 0.07, 0.19), Vector3(0, 0.175, 0), ol)
    bx(r, Vector3(0.42, 0.012, 0.2), Vector3(0, 0.14, 0), dk)
    bx(r, Vector3(0.12, 0.012, 0.012), Vector3(0, 0.225, 0), mt)
    bx(r, Vector3(0.012, 0.03, 0.012), Vector3(-0.06, 0.21, 0), mt)
    bx(r, Vector3(0.012, 0.03, 0.012), Vector3(0.06, 0.21, 0), mt)
    bx(r, Vector3(0.04, 0.05, 0.012), Vector3(0, 0.16, -0.098), mt)
    bx(r, Vector3(0.012, 0.1, 0.19), Vector3(-0.13, 0.07, 0), dk)
    bx(r, Vector3(0.012, 0.1, 0.19), Vector3(0.13, 0.07, 0), dk)
    for k in range(3):
        mi(r, lathe(P([0, 0, 0.01, 0, 0.01, 0.03, 0.0085, 0.037, 0.004, 0.048, 0, 0.05]), 8), Vector3(0.27, 0.01, -0.06 + k * 0.05), brass, Vector3(0, 20.0 * k, 90))
    return r

static func make_bottle():
    var r = Node3D.new()
    var glass = Tex.mat(Color(0.3, 0.8, 0.4, 0.5), "", 1.0, false, true, 0.4)
    var liq = Tex.mat(Color(0.8, 0.55, 0.1), "", 1.0, false, false, 0.6)
    var lab = Tex.mat(Color(1, 1, 1), "label_bottle", 1.0, false, false, 0.3, false)
    var cork = Tex.mat(Color(0.7, 0.55, 0.35), "crate", 6.0)
    mi(r, lathe(P([0, 0.01, 0.039, 0.01, 0.043, 0.02, 0.043, 0.17, 0, 0.17]), 10), Vector3.ZERO, liq)
    mi(r, lathe(P([0, 0, 0.04, 0, 0.045, 0.01, 0.045, 0.18, 0.038, 0.24, 0.02, 0.29, 0.02, 0.36, 0.023, 0.365, 0.023, 0.38, 0, 0.38]), 12), Vector3.ZERO, glass)
    mi(r, lathe(P([0.0455, 0.05, 0.0455, 0.13]), 12), Vector3.ZERO, lab)
    mi(r, lathe(P([0, 0.38, 0.017, 0.38, 0.017, 0.4, 0, 0.4]), 8), Vector3.ZERO, cork)
    return r

static func make_fuse():
    var r = Node3D.new()
    var cer = Tex.mat(Color(0.85, 0.8, 0.7), "plastic", 3.0, false, false, 0.2)
    var brass = Tex.mat(Color(0.9, 0.7, 0.25), "metal", 3.0, false, false, 0.35)
    var cyan = Tex.mat(Color(0.2, 1.0, 1.0), "", 1.0, true)
    mi(r, lathe(P([0, 0, 0.07, 0, 0.07, 0.1, 0, 0.1]), 12), Vector3.ZERO, brass)
    mi(r, lathe(P([0, 0.5, 0.07, 0.5, 0.07, 0.6, 0, 0.6]), 12), Vector3.ZERO, brass)
    mi(r, lathe(P([0.055, 0.1, 0.055, 0.5]), 12), Vector3.ZERO, cer)
    for y in [0.14, 0.46]:
        mi(r, lathe(P([0, y, 0.066, y, 0.066, y + 0.02, 0, y + 0.02]), 12), Vector3.ZERO, cer)
    mi(r, lathe(P([0.057, 0.22, 0.057, 0.38]), 12), Vector3.ZERO, cyan)
    return r

static func make_pistol():
    var r = Node3D.new()
    var sl = Tex.mat(Color(0.35, 0.36, 0.4), "metal", 5.0)
    var fr = Tex.mat(Color(0.12, 0.12, 0.13), "plastic", 6.0)
    var gr = Tex.mat(Color(0.5, 0.45, 0.4), "leather", 8.0)
    bx(r, Vector3(0.035, 0.04, 0.2), Vector3(0, 0.055, -0.09), sl)
    for k in range(5):
        bx(r, Vector3(0.037, 0.035, 0.005), Vector3(0, 0.058, 0.0 + k * 0.014 - 0.0), fr)
    mi(r, lathe(P([0.011, 0, 0.011, 0.03]), 8), Vector3(0, 0.052, -0.18), sl, Vector3(-90, 0, 0))
    bx(r, Vector3(0.03, 0.025, 0.19), Vector3(0, 0.02, -0.085), fr)
    bx(r, Vector3(0.022, 0.006, 0.05), Vector3(0, -0.005, -0.06), fr)
    bx(r, Vector3(0.022, 0.03, 0.006), Vector3(0, 0.008, -0.085), fr)
    bx(r, Vector3(0.008, 0.02, 0.008), Vector3(0, 0.012, -0.045), sl)
    bx(r, Vector3(0.034, 0.1, 0.055), Vector3(0, -0.04, 0.0), gr, Vector3(15, 0, 0))
    bx(r, Vector3(0.03, 0.01, 0.05), Vector3(0, -0.095, 0.012), sl, Vector3(15, 0, 0))
    bx(r, Vector3(0.006, 0.01, 0.008), Vector3(0, 0.079, -0.18), fr)
    bx(r, Vector3(0.02, 0.01, 0.008), Vector3(0, 0.078, 0.0), fr)
    bx(r, Vector3(0.01, 0.02, 0.01), Vector3(0, 0.07, 0.1), sl)
    var mf = mi(r, sph(0.05), Vector3(0, 0.052, -0.24), Tex.mat(Color(1, 0.8, 0.3), "", 1.0, true))
    mf.visible = false
    r.set_meta("muzzle", mf)
    return r

static func make_bat():
    var r = Node3D.new()
    var wood = Tex.mat(Color(0.95, 0.8, 0.6), "wood_floor", 3.0, false, false, 0.1)
    var tape = Tex.mat(Color(0.12, 0.12, 0.12), "cloth", 6.0)
    var mt = Tex.mat(Color(0.6, 0.6, 0.62), "metal", 3.0)
    mi(r, lathe(P([0, 0, 0.022, 0, 0.024, 0.02, 0.016, 0.05, 0.015, 0.25, 0.02, 0.4, 0.03, 0.6, 0.036, 0.8, 0.034, 0.88, 0.026, 0.91, 0, 0.92]), 10), Vector3.ZERO, wood)
    mi(r, lathe(P([0.0165, 0.05, 0.0165, 0.28]), 10), Vector3.ZERO, tape)
    for k in range(6):
        var pv = Node3D.new()
        pv.position = Vector3(0, 0.6 + (k % 3) * 0.07, 0)
        pv.rotation_degrees.y = k * 60.0
        r.add_child(pv)
        mi(pv, lathe(P([0.004, 0, 0.004, 0.04, 0, 0.045]), 5), Vector3(0.03, 0, 0), mt, Vector3(0, 0, -90))
    return r

static func make_flashlight():
    var r = Node3D.new()
    var body = Tex.mat(Color(0.2, 0.2, 0.22), "metal", 6.0)
    var rub = Tex.mat(Color(0.05, 0.05, 0.05), "leather", 8.0)
    var lens = Tex.mat(Color(1, 0.95, 0.7), "", 1.0, true)
    var piv = Node3D.new()
    piv.rotation_degrees.x = -90.0
    r.add_child(piv)
    mi(piv, lathe(P([0, 0, 0.022, 0, 0.026, 0.01, 0.026, 0.16, 0.032, 0.19, 0.052, 0.25, 0.052, 0.28, 0, 0.28]), 12), Vector3.ZERO, body)
    for k in range(4):
        var y = 0.04 + k * 0.028
        mi(piv, lathe(P([0, y, 0.0285, y, 0.0285, y + 0.01, 0, y + 0.01]), 12), Vector3.ZERO, rub)
    bx(piv, Vector3(0.012, 0.025, 0.012), Vector3(0.028, 0.12, 0), rub)
    var ln = mi(piv, lathe(P([0.046, 0.281, 0, 0.281]), 12), Vector3.ZERO, lens)
    r.set_meta("lens", ln)
    return r

static func make_note():
    var r = Node3D.new()
    var pp = Tex.mat(Color(1, 1, 1), "paper", 1.0, false, false, 0.5, false)
    var wd = Tex.mat(Color(0.9, 0.75, 0.2), "crate", 6.0)
    pl(r, Vector2(0.3, 0.21), Vector3(0, 0.006, 0), pp, Vector3(0, randf() * 40.0 - 20.0, 0))
    mi(r, lathe(P([0, 0, 0.004, 0, 0.004, 0.15, 0.0025, 0.16, 0, 0.17]), 6), Vector3(0.12, 0.006, 0.12), wd, Vector3(0, 30, 90))
    return r

static func make_sub():
    var r = Node3D.new()
    var cab = Tex.mat(Color(0.7, 0.78, 0.7), "metal", 1.0)
    var dk = Tex.mat(Color(0.12, 0.12, 0.13), "metal", 1.0)
    var wn = Tex.mat(Color(1, 1, 1), "warning", 3.0, false, false, 0.3)
    var conc = Tex.mat(Color(0.7, 0.7, 0.68), "concrete", 0.5)
    var cer = Tex.mat(Color(0.5, 0.3, 0.2), "plastic", 3.0)
    var red = Tex.mat(Color(1, 0.1, 0.1), "", 1.0, true)
    var grn = Tex.mat(Color(0.2, 1, 0.3), "", 1.0, true)
    bx(r, Vector3(1.9, 0.15, 0.9), Vector3(0, 0.075, 0), conc)
    bx(r, Vector3(1.7, 2.1, 0.7), Vector3(0, 1.2, 0), cab)
    for sz in [-1.0, 1.0]:
        bx(r, Vector3(0.8, 1.9, 0.03), Vector3(-0.42, 1.2, 0.36 * sz), cab)
        bx(r, Vector3(0.8, 1.9, 0.03), Vector3(0.42, 1.2, 0.36 * sz), cab)
        bx(r, Vector3(0.02, 1.9, 0.04), Vector3(0, 1.2, 0.37 * sz), dk)
        bx(r, Vector3(0.03, 0.2, 0.05), Vector3(-0.06, 1.2, 0.39 * sz), dk)
        bx(r, Vector3(0.03, 0.2, 0.05), Vector3(0.06, 1.2, 0.39 * sz), dk)
        bx(r, Vector3(0.5, 0.5, 0.01), Vector3(0.42, 1.7, 0.38 * sz), wn)
        for k in range(6):
            bx(r, Vector3(0.7, 0.02, 0.01), Vector3(-0.42, 0.45 + k * 0.05, 0.38 * sz), dk)
        mi(r, sph(0.03), Vector3(-0.6, 1.8, 0.38 * sz), red)
        mi(r, sph(0.03), Vector3(-0.45, 1.8, 0.38 * sz), grn)
    for i in range(3):
        var x = -0.5 + 0.5 * i
        mi(r, lathe(P([0, 2.25, 0.07, 2.25, 0.07, 2.3, 0.05, 2.3, 0.05, 2.33, 0.07, 2.33, 0.07, 2.38, 0.05, 2.38, 0.05, 2.41, 0.07, 2.41, 0.07, 2.46, 0.03, 2.5, 0, 2.5]), 8), Vector3(x, 0, 0), cer)
        mi(r, lathe(P([0.025, 2.5, 0.025, 3.1]), 6), Vector3(x, 0, 0), dk)
    return r

static func make_radio():
    var r = Node3D.new()
    var desk = Tex.mat(Color(0.5, 0.55, 0.5), "metal", 1.0)
    var dk = Tex.mat(Color(0.1, 0.1, 0.11), "metal", 2.0)
    var mt = Tex.mat(Color(0.7, 0.7, 0.72), "metal", 4.0, false, false, 0.2)
    var scr = Tex.mat(Color(1, 1, 1), "screen", 1.0, true, false, 0.0, false)
    var tw = Tex.mat(Color(0.8, 0.8, 0.8), "rust", 1.0)
    var red = Tex.mat(Color(1, 0.1, 0.1), "", 1.0, true)
    bx(r, Vector3(1.5, 0.85, 0.7), Vector3(0, 0.425, 0), desk)
    var pn = Node3D.new()
    pn.position = Vector3(0, 0.95, -0.1)
    pn.rotation_degrees = Vector3(-20, 0, 0)
    r.add_child(pn)
    bx(pn, Vector3(1.4, 0.05, 0.5), Vector3.ZERO, dk)
    pl(pn, Vector2(0.45, 0.3), Vector3(-0.35, 0.03, 0), scr)
    for i in range(6):
        mi(pn, lathe(P([0, 0, 0.04, 0, 0.04, 0.03, 0.03, 0.04, 0, 0.04]), 10), Vector3(0.0 + (i % 3) * 0.14, 0.025, -0.12 + (i / 3) * 0.2), mt)
    for i in range(5):
        bx(pn, Vector3(0.03, 0.03, 0.04), Vector3(0.1 + i * 0.1, 0.03, 0.18), mt)
    for k in range(6):
        bx(r, Vector3(0.5, 0.015, 0.01), Vector3(0.4, 0.2 + k * 0.04, -0.355), dk)
    mi(r, lathe(P([0.03, 0, 0.03, 0.2, 0.04, 0.22, 0, 0.22]), 8), Vector3(0.55, 1.05, 0.15), dk)
    for sx in [-0.35, 0.35]:
        for sz in [-0.35, 0.35]:
            bx(r, Vector3(0.08, 13.0, 0.08), Vector3(sx, 7.0, sz), tw)
    for k in range(9):
        var y = 1.5 + k * 1.4
        bx(r, Vector3(0.8, 0.05, 0.05), Vector3(0, y, -0.35), tw)
        bx(r, Vector3(0.8, 0.05, 0.05), Vector3(0, y, 0.35), tw)
        bx(r, Vector3(0.05, 0.05, 0.8), Vector3(-0.35, y, 0), tw)
        bx(r, Vector3(0.05, 0.05, 0.8), Vector3(0.35, y, 0), tw)
        bx(r, Vector3(0.9, 0.04, 0.04), Vector3(0, y + 0.7, -0.35), tw, Vector3(0, 0, 38 if k % 2 == 0 else -38))
    mi(r, sph(0.25), Vector3(0, 13.8, 0), red)
    return r

static func make_hydrant():
    var r = Node3D.new()
    var rd = Tex.mat(Color(0.8, 0.15, 0.1), "metal", 2.0)
    mi(r, lathe(P([0, 0, 0.14, 0, 0.12, 0.06, 0.1, 0.55, 0.13, 0.58, 0.1, 0.65, 0.07, 0.7, 0, 0.72]), 10), Vector3.ZERO, rd)
    for s in [-1.0, 1.0]:
        mi(r, lathe(P([0.045, 0, 0.045, 0.14, 0, 0.14]), 8), Vector3(0.1 * s, 0.4, 0), rd, Vector3(0, 0, -90 * s))
    return r
