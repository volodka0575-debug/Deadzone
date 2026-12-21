extends Node3D
const Sfx = preload("res://scripts/sfx.gd")
const Zombie = preload("res://scripts/zombie.gd")
const Tex = preload("res://scripts/tex.gd")
const Models = preload("res://scripts/models.gd")
const G = 60
const C = 2.0
const S = 14.0
const DIRS = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const NAMES = {Vector2i(0, 0): "Дом", Vector2i(1, 0): "Оружейная", Vector2i(4, 1): "Аптека", Vector2i(1, 4): "Склад", Vector2i(4, 5): "Школа", Vector2i(3, 3): "Подстанция", Vector2i(5, 3): "Радиоцентр"}
const RND_NAMES = ["Магазин", "Кафе", "Жилой дом", "Офис", "Автосервис", "Банк", "Гостиница", "Пекарня", "Прачечная"]
const STYLE = {"Дом": 0, "Гостиница": 0, "Жилой дом": 0, "Магазин": 1, "Аптека": 1, "Кафе": 1, "Банк": 1, "Пекарня": 1, "Прачечная": 1, "Оружейная": 1, "Склад": 2, "Автосервис": 2, "Подстанция": 2, "Радиоцентр": 3, "Школа": 3, "Офис": 3}
const FLOORS = {"Аптека": 1, "Склад": 1, "Школа": 2, "Подстанция": 1, "Радиоцентр": 2, "Дом": 1, "Оружейная": 1}
const COLS = [Color(0.75, 0.62, 0.5), Color(0.62, 0.66, 0.7), Color(0.82, 0.72, 0.58), Color(0.68, 0.5, 0.5), Color(0.55, 0.68, 0.6), Color(0.78, 0.78, 0.72)]
var g
var blk = PackedByteArray()
var zs = []
var items = []
var lamps = []
var bulbs = []
var chunks = {}
var deco = {}
var mats = {}
var meshes = {}
var rng = RandomNumberGenerator.new()
var start = Vector3.ZERO
var sub_pos = Vector3.ZERO
var radio_pos = Vector3.ZERO
var heli_pos = Vector3.ZERO
var pf = PackedInt32Array()
var pf_t = 0.0
var near_d = 99.0
var clean_t = 0.0
var blade = null

# ---------- basics ----------
func cw(x, z):
    return Vector3((x + 0.5) * C, 0.0, (z + 0.5) * C)

func cc(v):
    return clampi(int(floor(v / C)), 0, G - 1)

func is_blk(x, z):
    if x < 0 or z < 0 or x >= G or z >= G:
        return true
    return blk[z * G + x] == 1

func blocked(p):
    return is_blk(int(floor(p.x / C)), int(floor(p.z / C)))

func clear(a, b):
    var d = b - a
    d.y = 0.0
    var l = d.length()
    if l < 0.01:
        return true
    d /= l
    var s = 1.0
    while s < l:
        if blocked(a + d * s):
            return false
        s += 1.0
    return true

# ---------- meshes / materials ----------
func mat(c, glow = false, tx = "", ts = 1.0):
    return Tex.mat(c, tx, ts, glow)

func bm(size):
    var k = "b" + str(size)
    if not meshes.has(k):
        var b = BoxMesh.new()
        b.size = size
        meshes[k] = b
    return meshes[k]

func cylm(rt, rb, h):
    var k = "c" + str(rt) + str(rb) + str(h)
    if not meshes.has(k):
        var c = CylinderMesh.new()
        c.top_radius = rt
        c.bottom_radius = rb
        c.height = h
        c.radial_segments = 10
        c.rings = 1
        meshes[k] = c
    return meshes[k]

func capm(r, h):
    var k = "p" + str(r) + str(h)
    if not meshes.has(k):
        var c = CapsuleMesh.new()
        c.radius = r
        c.height = maxf(h, r * 2.0 + 0.01)
        c.radial_segments = 10
        c.rings = 4
        meshes[k] = c
    return meshes[k]

func sphm(r):
    var k = "s" + str(r)
    if not meshes.has(k):
        var s = SphereMesh.new()
        s.radius = r
        s.height = r * 2.0
        s.radial_segments = 10
        s.rings = 5
        meshes[k] = s
    return meshes[k]

func part(par, mesh, pos, col, glow = false, rot = Vector3.ZERO, tx = "", ts = 1.0):
    var m = MeshInstance3D.new()
    m.mesh = mesh
    m.material_override = mat(col, glow, tx, ts)
    m.position = pos
    m.rotation_degrees = rot
    m.visibility_range_end = 70.0
    par.add_child(m)
    return m

func box(par, pos, size, col, glow = false, yaw = 0.0, tx = "", ts = 1.0):
    return part(par, bm(size), pos, col, glow, Vector3(0, yaw, 0), tx, ts)

func dec(grp, p, yaw, col, roll = 0.0):
    var k = grp + "|" + str(clampi(int(p.x / (10.0 * C)), 0, 5)) + "|" + str(clampi(int(p.z / (10.0 * C)), 0, 5))
    if not deco.has(k):
        deco[k] = {"xf": [], "col": []}
    var b = Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3(0, 0, 1), deg_to_rad(roll))
    deco[k]["xf"].append(Transform3D(b, p))
    deco[k]["col"].append(col)

func dmesh(grp):
    match grp:
        "win", "winlit":
            if not meshes.has("quad"):
                var q = QuadMesh.new()
                q.size = Vector2(1.2, 1.4)
                meshes["quad"] = q
            return meshes["quad"]
        "plank":
            return bm(Vector3(1.5, 0.16, 0.08))
        "dash":
            return bm(Vector3(0.22, 0.03, 1.6))
    return bm(Vector3(1.6, 0.03, 0.22))

func flush_deco():
    var mt = {}
    for k in deco:
        var grp = k.split("|")[0]
        if not mt.has(grp):
            var m = StandardMaterial3D.new()
            m.vertex_color_use_as_albedo = true
            m.roughness = 0.4
            match grp:
                "win":
                    m.albedo_texture = Tex.get_tex("window")
                "winlit":
                    m.albedo_texture = Tex.get_tex("window_lit")
                    m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
                "plank":
                    m.albedo_texture = Tex.get_tex("crate")
            mt[grp] = m
        var d = deco[k]
        var mm = MultiMesh.new()
        mm.transform_format = MultiMesh.TRANSFORM_3D
        mm.use_colors = true
        mm.mesh = dmesh(grp)
        mm.instance_count = d["xf"].size()
        for i in range(d["xf"].size()):
            mm.set_instance_transform(i, d["xf"][i])
            mm.set_instance_color(i, d["col"][i])
        var mi = MultiMeshInstance3D.new()
        mi.multimesh = mm
        mi.material_override = mt[grp]
        add_child(mi)

@warning_ignore("integer_division")
func wall(x, z, col = Color(0.6, 0.58, 0.55), tx = "concrete"):
    if is_blk(x, z):
        return
    blk[z * G + x] = 1
    var k = str(mini(x / 10, 5)) + "," + str(mini(z / 10, 5)) + "," + tx
    if not chunks.has(k):
        chunks[k] = {"tx": tx, "cells": []}
    chunks[k]["cells"].append([Vector2i(x, z), col])

func build_walls():
    var mesh = bm(Vector3(C, 3.2, C))
    var wmats = {}
    for k in chunks:
        var tx = chunks[k]["tx"]
        if not wmats.has(tx):
            var wm = StandardMaterial3D.new()
            wm.vertex_color_use_as_albedo = true
            wm.roughness = 1.0
            wm.albedo_texture = Tex.get_tex(tx)
            wm.uv1_triplanar = true
            wm.uv1_scale = Vector3(0.5, 0.5, 0.5)
            wmats[tx] = wm
        var cells = chunks[k]["cells"]
        var mm = MultiMesh.new()
        mm.transform_format = MultiMesh.TRANSFORM_3D
        mm.use_colors = true
        mm.mesh = mesh
        mm.instance_count = cells.size()
        for i in range(cells.size()):
            var c = cells[i][0]
            mm.set_instance_transform(i, Transform3D(Basis(), Vector3((c.x + 0.5) * C, 1.6, (c.y + 0.5) * C)))
            mm.set_instance_color(i, cells[i][1])
        var mi = MultiMeshInstance3D.new()
        mi.multimesh = mm
        mi.material_override = wmats[tx]
        add_child(mi)

func sidep(x0, z0, side, t, out, y):
    match side:
        0:
            return Vector3(x0 * C + t, y, z0 * C - out)
        1:
            return Vector3(x0 * C + t, y, z0 * C + S + out)
        2:
            return Vector3(x0 * C - out, y, z0 * C + t)
    return Vector3(x0 * C + S + out, y, z0 * C + t)

func faceyaw(side):
    return [180.0, 0.0, -90.0, 90.0][side]

func sideyaw(side):
    return 0.0 if side < 2 else 90.0

func sideout(side):
    return [Vector3(0, 0, -1), Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(1, 0, 0)][side]

func facade(x0, z0, door, col, fl, label, wtx):
    var cx = (x0 + 3.5) * C
    var cz = (z0 + 3.5) * C
    var top = 3.5 + (fl - 1) * 3.2
    box(self, Vector3(cx, 3.35, cz), Vector3(S + 0.4, 0.3, S + 0.4), col.darkened(0.3), false, 0.0, "concrete", 0.4)
    if fl > 1:
        box(self, Vector3(cx, 3.5 + (fl - 1) * 1.6, cz), Vector3(S + 0.1, (fl - 1) * 3.2, S + 0.1), col, false, 0.0, wtx, 0.5)
        for f in range(1, fl):
            box(self, Vector3(cx, 3.5 + (f - 1) * 3.2 + 0.1, cz), Vector3(S + 0.3, 0.2, S + 0.3), col.darkened(0.3), false, 0.0, "concrete", 0.4)
    var pc = col.darkened(0.35)
    box(self, Vector3(cx, top + 0.35, z0 * C), Vector3(S + 0.3, 0.7, 0.3), pc, false, 0.0, "concrete", 0.5)
    box(self, Vector3(cx, top + 0.35, z0 * C + S), Vector3(S + 0.3, 0.7, 0.3), pc, false, 0.0, "concrete", 0.5)
    box(self, Vector3(x0 * C, top + 0.35, cz), Vector3(0.3, 0.7, S + 0.3), pc, false, 0.0, "concrete", 0.5)
    box(self, Vector3(x0 * C + S, top + 0.35, cz), Vector3(0.3, 0.7, S + 0.3), pc, false, 0.0, "concrete", 0.5)
    box(self, Vector3(cx + rng.randf_range(-4, 4), top + 0.7, cz + rng.randf_range(-4, 4)), Vector3(1.6, 1.0, 1.2), Color(0.5, 0.5, 0.5))
    box(self, Vector3(cx + rng.randf_range(-4, 4), top + 0.9, cz + rng.randf_range(-4, 4)), Vector3(0.8, 1.4, 0.8), Color(0.2, 0.15, 0.13))
    if fl > 1:
        part(self, cylm(1.0, 1.0, 1.8), Vector3(cx + 3.0, top + 1.2, cz + 2.0), Color(0.3, 0.2, 0.15))
    for side in range(4):
        for k in range(5):
            var t = (k + 1.0) * S / 6.0
            for f in range(fl):
                if f == 0 and side == door and t > 3.2 and t < 8.8:
                    continue
                var y = 1.9 if f == 0 else 1.9 + f * 3.2 + 0.3
                var p = sidep(x0, z0, side, t, 0.05 if f == 0 else 0.1, y)
                var r = rng.randf()
                if r < 0.1:
                    dec("winlit", p, faceyaw(side), Color(1.0, 0.85, 0.6))
                else:
                    dec("win", p, faceyaw(side), Color(1, 1, 1))
                    if r < 0.3:
                        var o = sideout(side) * 0.1
                        dec("plank", p + o + Vector3(0, 0.3, 0), sideyaw(side), Color(0.9, 0.75, 0.55), 10.0)
                        dec("plank", p + o + Vector3(0, -0.25, 0), sideyaw(side), Color(0.8, 0.65, 0.45), -9.0)
    # door frame, leaves, lintel, sign
    var yaw = sideyaw(door)
    var o2 = sideout(door)
    box(self, sidep(x0, z0, door, 4.1, 0.1, 1.6), Vector3(0.3, 3.2, 0.5) if door < 2 else Vector3(0.5, 3.2, 0.3), Color(0.12, 0.09, 0.07))
    box(self, sidep(x0, z0, door, 7.9, 0.1, 1.6), Vector3(0.3, 3.2, 0.5) if door < 2 else Vector3(0.5, 3.2, 0.3), Color(0.12, 0.09, 0.07))
    box(self, sidep(x0, z0, door, 6.0, 0.05, 2.95), Vector3(4.2, 0.7, 0.5) if door < 2 else Vector3(0.5, 0.7, 4.2), col.darkened(0.15))
    for sgn in [-1.0, 1.0]:
        var pv = Node3D.new()
        pv.position = sidep(x0, z0, door, 6.0 + sgn * 1.9, 0.15, 1.2)
        pv.rotation_degrees.y = yaw + sgn * 70.0
        add_child(pv)
        box(pv, Vector3(-sgn * 0.9, 0, 0), Vector3(1.8, 2.4, 0.08), Color(0.2, 0.14, 0.1))
    box(self, sidep(x0, z0, door, 6.0, 0.35, 3.0), Vector3(4.4, 0.8, 0.1) if door < 2 else Vector3(0.1, 0.8, 4.4), Color(0.06, 0.06, 0.07))
    var lb = Label3D.new()
    lb.text = label
    lb.font_size = 64
    lb.pixel_size = 0.01
    lb.outline_size = 8
    lb.modulate = Color(1.0, 0.9, 0.6)
    lb.position = sidep(x0, z0, door, 6.0, 0.45, 3.0)
    lb.rotation_degrees.y = [180.0, 0.0, -90.0, 90.0][door]
    add_child(lb)
    if rng.randf() < 0.6:
        var side2 = (door + 1) % 4
        box(self, sidep(x0, z0, side2, rng.randf_range(2.5, 11.5), 0.03, 1.2), Vector3(0.9, 0.6, 0.03) if side2 < 2 else Vector3(0.03, 0.6, 0.9), Color(0.3, 0.02, 0.02))

# ---------- props ----------
func blood(p):
    var m = MeshInstance3D.new()
    var pm = PlaneMesh.new()
    var sz = rng.randf_range(1.2, 2.6)
    pm.size = Vector2(sz, sz)
    m.mesh = pm
    m.material_override = Tex.mat(Color(1, 1, 1), "blood", 1.0, false, true, 0.0, false)
    m.position = p + Vector3(0, 0.045, 0)
    m.rotation_degrees.y = rng.randf_range(0, 360)
    add_child(m)
    return m

func tree(p):
    var n = Node3D.new()
    n.position = p
    add_child(n)
    var bark = Tex.mat(Color(0.8, 0.7, 0.6), "bark", 1.0)
    Models.mi(n, Models.lathe(Models.P([0, 0, 0.3, 0, 0.26, 0.4, 0.17, 1.5, 0.12, 3.4, 0, 3.4]), 8), Vector3.ZERO, bark)
    for i in range(6):
        var br = Node3D.new()
        br.position = Vector3(0, 2.0 + i * 0.3, 0)
        br.rotation_degrees = Vector3(0, rng.randf() * 360.0, 55 + rng.randf() * 15)
        n.add_child(br)
        var ln = 1.8 - i * 0.15
        Models.mi(br, Models.lathe(Models.P([0.06, 0, 0.03, ln * 0.6, 0, ln]), 6), Vector3.ZERO, bark)

func car(cx, cz, along_z):
    var p
    if along_z:
        p = Vector3((cx + 0.5) * C, 0, (cz + 1.0) * C)
        blk[cz * G + cx] = 1
        blk[(cz + 1) * G + cx] = 1
    else:
        p = Vector3((cx + 1.0) * C, 0, (cz + 0.5) * C)
        blk[cz * G + cx] = 1
        blk[cz * G + cx + 1] = 1
    var n = Node3D.new()
    n.position = p
    n.rotation_degrees = Vector3(0, 0 if along_z else 90, rng.randf_range(-3, 3))
    add_child(n)
    var cols = [Color(0.85, 0.3, 0.3), Color(0.35, 0.5, 0.8), Color(0.7, 0.7, 0.7), Color(0.85, 0.75, 0.3), Color(0.3, 0.6, 0.45)]
    var rusty = rng.randf() < 0.35
    var bc = Color(0.9, 0.9, 0.9) if rusty else cols[rng.randi_range(0, 4)]
    var tx = "rust" if rusty else "metal"
    var body = Tex.mat(bc, tx, 0.7)
    var roof = Tex.mat(bc.darkened(0.15), tx, 0.7)
    var glass = Tex.mat(Color(0.03, 0.05, 0.07, 0.85), "", 1.0, false, true)
    var tire = Tex.mat(Color(0.6, 0.6, 0.6), "leather", 3.0)
    var hub = Tex.mat(Color(0.7, 0.7, 0.72), "metal", 3.0)
    var tail = Tex.mat(Color(1, 0.05, 0.05), "", 1.0, true)
    Models.bx(n, Vector3(1.8, 0.65, 3.9), Vector3(0, 0.6, 0), body)
    Models.bx(n, Vector3(1.6, 0.5, 2.0), Vector3(0, 1.15, 0.2), roof)
    Models.bx(n, Vector3(1.64, 0.34, 1.7), Vector3(0, 1.17, 0.2), glass)
    Models.bx(n, Vector3(1.85, 0.12, 0.2), Vector3(0, 0.35, 1.95), hub)
    Models.bx(n, Vector3(1.85, 0.12, 0.2), Vector3(0, 0.35, -1.95), hub)
    for sx in [-0.9, 0.9]:
        for sz in [-1.2, 1.2]:
            Models.mi(n, Models.lathe(Models.P([0, -0.12, 0.3, -0.12, 0.35, -0.08, 0.35, 0.08, 0.3, 0.12, 0, 0.12]), 10), Vector3(sx, 0.35, sz), tire, Vector3(0, 0, 90))
            Models.mi(n, Models.lathe(Models.P([0, -0.13, 0.17, -0.13, 0.17, 0.13, 0, 0.13]), 8), Vector3(sx, 0.35, sz), hub, Vector3(0, 0, 90))
    Models.bx(n, Vector3(0.35, 0.15, 0.06), Vector3(-0.6, 0.7, 1.96), tail)
    Models.bx(n, Vector3(0.35, 0.15, 0.06), Vector3(0.6, 0.7, 1.96), tail)

func furn(cell, style):
    blk[cell.y * G + cell.x] = 1
    var p = cw(cell.x, cell.y)
    var n = Node3D.new()
    n.position = p
    n.rotation_degrees.y = 90.0 * rng.randi_range(0, 3)
    add_child(n)
    var wood = Tex.mat(Color(0.85, 0.7, 0.55), "wood_floor", 1.5)
    var dwood = Tex.mat(Color(0.6, 0.5, 0.4), "wood_floor", 1.5)
    var crate = Tex.mat(Color(1, 1, 1), "crate", 1.0)
    var metal = Tex.mat(Color(0.5, 0.52, 0.55), "metal", 1.0)
    var fab = Tex.mat(Color(0.5, 0.55, 0.7), "cloth", 3.0)
    var kinds = [[0, 2, 3], [1, 1, 3, 4], [4, 4, 1, 2], [0, 3, 1, 4]][style]
    match kinds[rng.randi_range(0, kinds.size() - 1)]:
        0:
            Models.bx(n, Vector3(1.6, 0.08, 1.1), Vector3(0, 0.8, 0), wood)
            for sx in [-0.7, 0.7]:
                for sz in [-0.45, 0.45]:
                    Models.bx(n, Vector3(0.08, 0.8, 0.08), Vector3(sx, 0.4, sz), dwood)
            Models.bx(n, Vector3(0.4, 0.05, 0.4), Vector3(0.0, 0.5, 0.8), wood)
            Models.bx(n, Vector3(0.4, 0.5, 0.05), Vector3(0.0, 0.8, 0.98), wood)
        1:
            Models.bx(n, Vector3(1.7, 2.1, 0.55), Vector3(0, 1.05, 0), dwood)
            for k in range(3):
                Models.bx(n, Vector3(1.5, 0.3, 0.04), Vector3(0, 0.5 + k * 0.6, -0.29), Tex.mat(Color(rng.randf_range(0.5, 1.0), rng.randf_range(0.3, 0.8), rng.randf_range(0.3, 0.7)), "cloth", 4.0))
        2:
            Models.bx(n, Vector3(1.1, 0.5, 1.9), Vector3(0, 0.25, 0), metal)
            Models.bx(n, Vector3(1.0, 0.12, 1.4), Vector3(0, 0.55, 0.2), fab)
            Models.bx(n, Vector3(0.7, 0.12, 0.35), Vector3(0, 0.6, -0.75), Tex.mat(Color(0.95, 0.95, 0.95), "cloth", 3.0))
        3:
            Models.bx(n, Vector3(1.8, 1.0, 0.7), Vector3(0, 0.5, 0), wood)
            Models.bx(n, Vector3(1.9, 0.06, 0.8), Vector3(0, 1.03, 0), metal)
            Models.bx(n, Vector3(0.4, 0.3, 0.3), Vector3(0.5, 1.2, 0), Tex.mat(Color(0.2, 0.2, 0.22), "plastic", 3.0))
        4:
            Models.bx(n, Vector3(0.9, 0.9, 0.9), Vector3(0, 0.45, 0), crate)
            Models.bx(n, Vector3(0.7, 0.6, 0.7), Vector3(0.1, 1.2, 0), crate, Vector3(0, 20, 0))
            Models.bx(n, Vector3(0.6, 0.7, 0.6), Vector3(-0.8, 0.35, 0.5), crate)

func street_props():
    for bx in range(6):
        for bz in range(6):
            var ox = bx * 10
            var oz = bz * 10
            box(self, Vector3((ox + 6.5) * C, 0.06, (oz + 6.5) * C), Vector3(S + 3.0, 0.12, S + 3.0), Color(0.75, 0.75, 0.72), false, 0.0, "concrete", 0.4)
            for k in range(4):
                dec("dash", Vector3((ox + 1.5) * C, 0.04, (oz + 4.0 + k * 1.6) * C), 0.0, Color(0.8, 0.7, 0.2))
                dec("dashx", Vector3((ox + 4.0 + k * 1.6) * C, 0.04, (oz + 1.5) * C), 0.0, Color(0.8, 0.7, 0.2))
            var hy = Models.make_hydrant()
            hy.position = cw(ox + 2, oz + 3) + Vector3(0.6, 0, 0)
            add_child(hy)
            for k in range(3):
                var q = cw(ox + rng.randi_range(0, 2), oz + rng.randi_range(0, 9))
                part(self, sphm(0.3), q + Vector3(rng.randf_range(-0.6, 0.6), 0.2, rng.randf_range(-0.6, 0.6)), Color(0.15, 0.15, 0.17), false, Vector3.ZERO, "plastic", 3.0)
            if rng.randf() < 0.5:
                blood(cw(ox + rng.randi_range(0, 2), oz + rng.randi_range(3, 9)))
            if bx > 0 and rng.randf() < 0.4:
                var tz = oz + rng.randi_range(4, 8)
                if not is_blk(ox + 2, tz):
                    blk[tz * G + ox + 2] = 1
                    tree(cw(ox + 2, tz))
            if bx > 0 and rng.randf() < 0.4:
                var cz = oz + rng.randi_range(3, 8)
                if not is_blk(ox + 1, cz) and not is_blk(ox + 1, cz + 1):
                    car(ox + 1, cz, true)
            if bz > 0 and rng.randf() < 0.4:
                var cx2 = ox + rng.randi_range(3, 8)
                if not is_blk(cx2, oz + 1) and not is_blk(cx2 + 1, oz + 1):
                    car(cx2, oz + 1, false)

func lot(x0, z0):
    var tried = 0
    var made = 0
    while made < 3 and tried < 12:
        tried += 1
        var x = x0 + rng.randi_range(0, 5)
        var z = z0 + rng.randi_range(0, 5)
        if is_blk(x, z) or is_blk(x + 1, z) or x >= G - 2 or z >= G - 2:
            continue
        car(x, z, false)
        made += 1
    for k in range(3):
        var x = x0 + rng.randi_range(0, 6)
        var z = z0 + rng.randi_range(0, 6)
        if not is_blk(x, z) and x < G - 1 and z < G - 1:
            blk[z * G + x] = 1
            tree(cw(x, z))
    blood(cw(x0 + 3, z0 + 3))

# ---------- level ----------
func build(main):
    g = main
    blk.resize(G * G)
    blk.fill(0)
    rng.seed = 1337
    var names = ["brick", "plaster", "concrete", "asphalt", "wood_floor", "tile", "metal", "rust", "plastic", "paper", "crate", "olive", "warning", "cloth", "skin", "leather", "label_bottle", "label_battery", "window", "window_lit", "bark", "screen", "blood"]
    for i in range(names.size()):
        Tex.get_tex(names[i])
        g.load_p = 0.3 * i / names.size()
        await get_tree().process_frame
    var we = WorldEnvironment.new()
    var env = Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color(0.015, 0.02, 0.035)
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.35, 0.4, 0.6)
    env.ambient_light_energy = 0.3
    env.fog_enabled = true
    env.fog_light_color = Color(0.03, 0.035, 0.05)
    env.fog_density = 0.028
    we.environment = env
    add_child(we)
    var moon = DirectionalLight3D.new()
    moon.rotation_degrees = Vector3(-55, 30, 0)
    moon.light_energy = 0.35
    moon.light_color = Color(0.55, 0.65, 1.0)
    add_child(moon)
    for bx in range(6):
        for bz in range(6):
            box(self, Vector3((bx * 10 + 5) * C, -0.25, (bz * 10 + 5) * C), Vector3(10 * C, 0.5, 10 * C), Color(1, 1, 1), false, 0.0, "asphalt", 0.3)
    for i in range(G):
        wall(i, 0)
        wall(i, G - 1)
        wall(0, i)
        wall(G - 1, i)
    var roles = {Vector2i(0, 0): "start", Vector2i(1, 0): "pistol", Vector2i(4, 1): "fuse", Vector2i(1, 4): "fuse", Vector2i(4, 5): "fuse", Vector2i(3, 3): "sub", Vector2i(5, 3): "radio"}
    var notes_at = [Vector2i(0, 1), Vector2i(2, 0), Vector2i(2, 2), Vector2i(5, 1), Vector2i(2, 4), Vector2i(3, 5)]
    for bx in range(6):
        for bz in range(6):
            var key = Vector2i(bx, bz)
            var x0 = bx * 10 + 3
            var z0 = bz * 10 + 3
            if key == Vector2i(0, 2):
                heli_pos = cw(x0 + 3, z0 + 3)
                box(self, heli_pos + Vector3(0, 0.05, 0), Vector3(10, 0.1, 10), Color(0.6, 0.6, 0.65), false, 0.0, "concrete", 0.3)
                box(self, heli_pos + Vector3(-1.5, 0.12, 0), Vector3(0.5, 0.05, 4), Color(1, 0.9, 0.1), true)
                box(self, heli_pos + Vector3(1.5, 0.12, 0), Vector3(0.5, 0.05, 4), Color(1, 0.9, 0.1), true)
                box(self, heli_pos + Vector3(0, 0.12, 0), Vector3(3, 0.05, 0.5), Color(1, 0.9, 0.1), true)
                continue
            var role = roles.get(key, "")
            var ni = notes_at.find(key)
            if role != "" or ni >= 0 or rng.randf() < 0.72:
                building(bx, bz, x0, z0, role, ni)
            else:
                lot(x0, z0)
        g.load_p = 0.3 + 0.07 * (bx + 1)
        await get_tree().process_frame
    street_props()
    await get_tree().process_frame
    for bx in range(6):
        for bz in range(6):
            var lp = cw(bx * 10 + 1, bz * 10 + 1)
            Models.mi(self, Models.lathe(Models.P([0, 0, 0.12, 0, 0.1, 0.3, 0.06, 0.5, 0.06, 4.8, 0.03, 5.0, 0, 5.0]), 8), lp, Tex.mat(Color(0.5, 0.52, 0.55), "metal", 1.0))
            if (bx + bz) % 2 == 0:
                var bu = box(self, lp + Vector3(0, 5.0, 0), Vector3(0.5, 0.25, 0.5), Color(1, 0.85, 0.5), true)
                bu.visible = false
                bulbs.append(bu)
                var l = OmniLight3D.new()
                l.omni_range = 14.0
                l.light_energy = 1.3
                l.light_color = Color(1, 0.82, 0.5)
                l.position = lp + Vector3(0, 4.8, 0)
                l.visible = false
                add_child(l)
                lamps.append(l)
    build_walls()
    await get_tree().process_frame
    flush_deco()
    g.load_p = 0.8
    await get_tree().process_frame
    pf = field(cc(start.x), cc(start.z))
    for i in range(38):
        spawn(0, rand_free(28.0, start))
        if i % 8 == 0:
            g.load_p = 0.8 + 0.005 * i
            await get_tree().process_frame
    for i in range(3):
        spawn(1, rand_free(40.0, start))

func cell_taken(x, z):
    for it in items:
        if cc(it["n"].position.x) == x and cc(it["n"].position.z) == z:
            return true
    for zb in zs:
        if is_instance_valid(zb) and cc(zb.position.x) == x and cc(zb.position.z) == z:
            return true
    return false

func building(bx, bz, x0, z0, role, note):
    var key = Vector2i(bx, bz)
    var label = NAMES.get(key, RND_NAMES[rng.randi_range(0, RND_NAMES.size() - 1)])
    var style = STYLE[label]
    var fl = FLOORS.get(label, 1 if rng.randf() < 0.55 else (2 if rng.randf() < 0.65 else 3))
    var col = COLS[rng.randi_range(0, COLS.size() - 1)]
    var wtx = "brick" if rng.randf() < 0.5 else "plaster"
    var door = rng.randi_range(0, 3)
    while (bx == 5 and door == 3) or (bz == 5 and door == 1):
        door = rng.randi_range(0, 3)
    for i in range(7):
        for j in range(7):
            if not (i == 0 or j == 0 or i == 6 or j == 6):
                continue
            var gap = (door == 0 and j == 0 and (i == 2 or i == 3)) or (door == 1 and j == 6 and (i == 2 or i == 3)) or (door == 2 and i == 0 and (j == 2 or j == 3)) or (door == 3 and i == 6 and (j == 2 or j == 3))
            if not gap:
                wall(x0 + i, z0 + j, col, wtx)
    if rng.randf() < 0.5:
        for j in range(1, 6):
            if j != 3:
                wall(x0 + 3, z0 + j, col, wtx)
    var floor_col = [Color(0.2, 0.14, 0.09), Color(0.24, 0.24, 0.23), Color(0.17, 0.17, 0.16), Color(0.22, 0.2, 0.15)][style]
    box(self, Vector3((x0 + 3.5) * C, 0.05, (z0 + 3.5) * C), Vector3(5 * C, 0.1, 5 * C), Color(0.9, 0.9, 0.9), false, 0.0, ["wood_floor", "tile", "concrete", "tile"][style], 0.5)
    facade(x0, z0, door, col, fl, label, wtx)
    if rng.randf() < 0.5:
        var il = OmniLight3D.new()
        il.omni_range = 9.0
        il.light_energy = 0.6
        il.light_color = Color(1, 0.85, 0.6)
        il.position = Vector3((x0 + 3.5) * C, 2.7, (z0 + 3.5) * C)
        add_child(il)
    var cells = []
    for i in range(1, 6):
        for j in range(1, 6):
            if not is_blk(x0 + i, z0 + j):
                cells.append(Vector2i(x0 + i, z0 + j))
    cells.shuffle()
    var back = Vector2i(x0 + 5, z0 + 5)
    var mid = Vector2i(x0 + 3, z0 + 3)
    var used = 1
    match role:
        "start":
            start = cw(mid.x, mid.y)
            add_item("battery", cw(cells[0].x, cells[0].y))
            add_item("bottle", cw(cells[1].x, cells[1].y))
            used = 2
        "pistol":
            add_item("pistol", cw(back.x, back.y))
            add_item("ammo", cw(cells[0].x, cells[0].y))
            spawn(0, cw(cells[1].x, cells[1].y))
        "fuse":
            add_item("fuse", cw(back.x, back.y))
            spawn(0, cw(cells[0].x, cells[0].y))
            spawn(0, cw(cells[1].x, cells[1].y))
            if label == "Школа":
                spawn(2, cw(cells[2].x, cells[2].y))
        "sub":
            sub_pos = cw(mid.x, mid.y)
            add_item("sub", sub_pos)
            spawn(0, cw(cells[0].x, cells[0].y))
        "radio":
            radio_pos = cw(mid.x, mid.y)
            add_item("radio", radio_pos)
            spawn(2, cw(cells[0].x, cells[0].y))
            spawn(0, cw(cells[1].x, cells[1].y))
        _:
            if rng.randf() < 0.6:
                for k in range(rng.randi_range(1, 3)):
                    spawn(0, cw(cells[k].x, cells[k].y))
    if note >= 0:
        add_item("note", cw(cells[used].x, cells[used].y), note)
        used += 1
    if role != "start":
        for k in range(rng.randi_range(1, 3)):
            var r = rng.randf()
            var kind = "medkit" if r < 0.2 else ("battery" if r < 0.5 else ("ammo" if r < 0.8 else "bottle"))
            var c = cells[cells.size() - 1 - k]
            add_item(kind, cw(c.x, c.y))
    # furniture along walls, away from the door
    var dcell = [Vector2i(x0 + 3, z0 + 1), Vector2i(x0 + 3, z0 + 5), Vector2i(x0 + 1, z0 + 3), Vector2i(x0 + 5, z0 + 3)][door]
    var cand = []
    for i in range(1, 6):
        for j in range(1, 6):
            if not (i == 1 or i == 5 or j == 1 or j == 5):
                continue
            var c = Vector2i(x0 + i, z0 + j)
            if is_blk(c.x, c.y):
                continue
            if absi(c.x - dcell.x) <= 2 and absi(c.y - dcell.y) <= 2:
                continue
            if c == back or cell_taken(c.x, c.y):
                continue
            cand.append(c)
    cand.shuffle()
    for k in range(mini(cand.size(), rng.randi_range(3, 6))):
        furn(cand[k], style)
    if rng.randf() < 0.7:
        blood(cw(x0 + rng.randi_range(2, 4), z0 + rng.randi_range(2, 4)))

func add_item(k, pos, note = 0):
    var n = Node3D.new()
    n.position = pos
    add_child(n)
    var model
    match k:
        "medkit":
            model = Models.make_medkit()
        "battery":
            model = Models.make_battery()
        "ammo":
            model = Models.make_ammo()
        "bottle":
            model = Models.make_bottle()
        "fuse":
            model = Models.make_fuse()
        "note":
            model = Models.make_note()
        "pistol":
            model = Models.make_pistol()
            model.position.y = 0.06
        "sub":
            model = Models.make_sub()
        _:
            model = Models.make_radio()
    n.add_child(model)
    if k != "sub" and k != "radio":
        var yw = randf() * 360.0
        model.rotation_degrees = Vector3(0, yw, 90 if k == "pistol" else 0)
        var hc = {"medkit": Color(1, 0.3, 0.3), "battery": Color(0.3, 0.7, 1), "ammo": Color(1, 0.8, 0.2), "bottle": Color(0.3, 1, 0.4), "fuse": Color(0.2, 1, 1), "note": Color(1, 1, 0.6), "pistol": Color(1, 1, 1)}
        var c = hc[k]
        c.a = 0.28
        var halo = MeshInstance3D.new()
        halo.mesh = cylm(0.45, 0.45, 0.01)
        halo.material_override = Tex.mat(c, "", 1.0, true, true)
        halo.position = Vector3(0, 0.02, 0)
        n.add_child(halo)
    if k == "fuse":
        var l = OmniLight3D.new()
        l.omni_range = 7.0
        l.light_energy = 1.2
        l.light_color = Color(0.3, 1.0, 1.0)
        l.position = Vector3(0, 0.6, 0)
        n.add_child(l)
    var it = {"n": n, "k": k, "id": note}
    items.append(it)
    return it

func spawn(kind, pos):
    var z = Zombie.new()
    add_child(z)
    z.init(kind, self, g)
    z.position = pos
    zs.append(z)
    return z

func rand_free(min_d, from):
    for i in range(300):
        var x = randi_range(2, G - 3)
        var z = randi_range(2, G - 3)
        if is_blk(x, z):
            continue
        var p = cw(x, z)
        if p.distance_to(from) >= min_d:
            return p
    return cw(G - 3, G - 3)

func field(sx, sz):
    var d = PackedInt32Array()
    d.resize(G * G)
    d.fill(1000000)
    var q = [sz * G + sx]
    d[sz * G + sx] = 0
    var h = 0
    while h < q.size():
        var c = q[h]
        h += 1
        var x = c % G
        var z = (c - x) / G
        for dd in DIRS:
            var nx = x + dd.x
            var nz = z + dd.y
            if is_blk(nx, nz):
                continue
            var n = nz * G + nx
            if d[n] != 1000000:
                continue
            d[n] = d[c] + 1
            q.append(n)
    return d

func flow_dir(f, p):
    if f.size() == 0:
        return Vector3.ZERO
    var x = cc(p.x)
    var z = cc(p.z)
    var best = f[z * G + x]
    var bx = -1
    var bz = -1
    for dd in DIRS:
        var nx = x + dd.x
        var nz = z + dd.y
        if is_blk(nx, nz):
            continue
        var v = f[nz * G + nx]
        if v < best:
            best = v
            bx = nx
            bz = nz
    if bx < 0:
        return Vector3.ZERO
    var t = cw(bx, bz) - p
    t.y = 0.0
    return t.normalized()

func noise(p, r, f):
    for z in zs:
        if is_instance_valid(z):
            z.hear(p, r, f if f != null else pf)

func noise_at(p, r):
    noise(p, r, field(cc(p.x), cc(p.z)))

func alive():
    var n = 0
    for z in zs:
        if is_instance_valid(z) and not z.dead:
            n += 1
    return n

func power_on():
    for l in lamps:
        l.visible = true
    for b in bulbs:
        b.visible = true
    Sfx.play2d(self, "siren", 0.0)
    var f = field(cc(sub_pos.x), cc(sub_pos.z))
    noise(sub_pos, 90.0, f)
    for i in range(6):
        var z = spawn(1, rand_free(30.0, g.player.position))
        z.hear(sub_pos, 999.0, f)

func wave():
    for i in range(4):
        if alive() < 70:
            var z = spawn(0, rand_free(26.0, g.player.position))
            z.state = 2
            z.lose = 12.0
    if alive() < 70:
        var r = spawn(1, rand_free(26.0, g.player.position))
        r.state = 2
        r.lose = 12.0

func heli():
    var h = Node3D.new()
    h.position = heli_pos + Vector3(0, 5, 0)
    add_child(h)
    box(h, Vector3.ZERO, Vector3(1.6, 1.4, 4), Color(0.12, 0.14, 0.12))
    box(h, Vector3(0, 0.2, 3), Vector3(0.3, 0.3, 3), Color(0.12, 0.14, 0.12))
    blade = Node3D.new()
    blade.position = Vector3(0, 1, 0)
    h.add_child(blade)
    box(blade, Vector3.ZERO, Vector3(10, 0.06, 0.4), Color(0.2, 0.2, 0.2))
    box(blade, Vector3.ZERO, Vector3(0.4, 0.06, 10), Color(0.2, 0.2, 0.2))
    var s = SpotLight3D.new()
    s.rotation_degrees = Vector3(-90, 0, 0)
    s.spot_range = 20.0
    s.spot_angle = 35.0
    s.light_energy = 6.0
    h.add_child(s)

func tick(dt):
    pf_t -= dt
    if pf_t <= 0.0:
        pf_t = 0.4
        var p = g.player.position
        pf = field(cc(p.x), cc(p.z))
    near_d = 99.0
    for z in zs:
        if is_instance_valid(z) and not z.dead and z.state == 2:
            near_d = minf(near_d, z.position.distance_to(g.player.position))
    if blade != null:
        blade.rotate_y(dt * 25.0)
    clean_t -= dt
    if clean_t <= 0.0:
        clean_t = 5.0
        zs = zs.filter(func(z): return is_instance_valid(z))
