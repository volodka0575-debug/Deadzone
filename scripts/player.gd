extends Node3D
const Sfx = preload("res://scripts/sfx.gd")
const Models = preload("res://scripts/models.gd")
var g
var w
var hp = 100.0
var stam = 100.0
var batt = 100.0
var med = 1
var mag = 0
var res = 0
var bottles = 1
var fuses = 0
var has_pistol = false
var pistol_on = false
var torch = true
var sprinting = false
var yaw = 0.0
var pitch = 0.0
var cam
var fl
var mz
var atk_cd = 0.0
var rel_t = 0.0
var stam_lock = 0.0
var step_t = 0.0
var hb_t = 0.0
var bob = 0.0
var mz_t = 0.0
var near = null
var fly = []
# viewmodel
var rig
var rh
var lh
var bat
var pist
var medk
var bott
var flens
var mflash
var swing_t = 0.0
var recoil = 0.0
var heal_t = 0.0
var throw_t = 0.0

func setup(main, world):
    g = main
    w = world
    position = w.start
    cam = Camera3D.new()
    cam.position = Vector3(0, 1.62, 0)
    cam.fov = 75.0
    cam.near = 0.05
    cam.far = 80.0
    add_child(cam)
    cam.current = true
    build_vm()
    mz = OmniLight3D.new()
    mz.omni_range = 9.0
    mz.light_energy = 4.0
    mz.light_color = Color(1.0, 0.8, 0.4)
    mz.visible = false
    cam.add_child(mz)

func build_vm():
    rig = Node3D.new()
    cam.add_child(rig)
    var jacket = w.mat(Color(0.6, 0.7, 0.55), false, "cloth", 3.0)
    var skin = w.mat(Color(0.95, 0.75, 0.6), false, "skin", 4.0)
    rh = Node3D.new()
    rh.position = Vector3(0.3, -0.3, -0.55)
    rig.add_child(rh)
    lh = Node3D.new()
    lh.position = Vector3(-0.3, -0.3, -0.5)
    rig.add_child(lh)
    for h in [rh, lh]:
        Models.mi(h, w.capm(0.05, 0.7), Vector3(0, -0.1, 0.38), jacket, Vector3(110, 0, 0))
        Models.mi(h, w.sphm(0.055), Vector3(0, 0, 0.02), skin)
    bat = Models.make_bat()
    rh.add_child(bat)
    pist = Models.make_pistol()
    pist.scale = Vector3.ONE * 1.4
    rh.add_child(pist)
    mflash = pist.get_meta("muzzle")
    medk = Models.make_medkit()
    medk.position = Vector3(0, 0, -0.05)
    rh.add_child(medk)
    bott = Models.make_bottle()
    bott.position = Vector3(0, -0.05, -0.05)
    rh.add_child(bott)
    var fb = Models.make_flashlight()
    lh.add_child(fb)
    flens = fb.get_meta("lens")
    fl = SpotLight3D.new()
    fl.position = Vector3(0, 0, -0.3)
    fl.spot_range = 30.0
    fl.spot_angle = 40.0
    fl.light_energy = 3.0
    fl.light_color = Color(1.0, 0.95, 0.8)
    lh.add_child(fl)

func vm_update(dt, moving):
    swing_t = maxf(0.0, swing_t - dt)
    recoil = maxf(0.0, recoil - dt * 6.0)
    heal_t = maxf(0.0, heal_t - dt)
    throw_t = maxf(0.0, throw_t - dt)
    var busy = heal_t > 0.0 or throw_t > 0.0
    bat.visible = not pistol_on and not busy
    pist.visible = pistol_on and has_pistol and not busy
    medk.visible = heal_t > 0.0
    bott.visible = throw_t > 0.0
    flens.visible = torch
    var rpos = Vector3(0.3, -0.3, -0.55)
    var rrot = Vector3(-18, 0, 12)
    var lpos = Vector3(-0.3, -0.3, -0.5)
    var lrot = Vector3(0, 0, 0)
    if pistol_on:
        rrot = Vector3(0, 0, 0)
        rpos = Vector3(0.22, -0.26, -0.5)
    if sprinting:
        rrot.x += 35.0
        rpos.y -= 0.1
        lrot.x += 25.0
        lpos.y -= 0.08
    if moving:
        var s = sin(bob)
        rpos.y += s * 0.012
        lpos.y -= s * 0.012
        rpos.x += cos(bob * 0.5) * 0.01
    else:
        rpos.y += sin(g.hurt_a * 0.0 + Time.get_ticks_msec() * 0.002) * 0.004
    if swing_t > 0.0 and not pistol_on:
        var p = 1.0 - swing_t / 0.35
        rrot = Vector3(-30 - 40.0 * sin(p * PI), 40.0 - 90.0 * p, 30.0 - 100.0 * p)
        rpos += Vector3(-0.2 * p, 0.08 * sin(p * PI), -0.12 * sin(p * PI))
    if pistol_on:
        rpos.z += recoil * 0.1
        rrot.x += recoil * 25.0
    if rel_t > 0.0:
        var p2 = clampf((1.6 - rel_t) / 1.6, 0.0, 1.0)
        rrot.x += 40.0 * sin(p2 * PI)
        rrot.z -= 30.0 * sin(p2 * PI)
        rpos.y -= 0.08 * sin(p2 * PI)
    if heal_t > 0.0:
        var p3 = sin(clampf(1.0 - heal_t, 0.0, 1.0) * PI)
        rpos += Vector3(-0.12, 0.2 * p3, 0.05)
        rrot = Vector3(-20, 0, 0)
    if throw_t > 0.0:
        var p4 = 1.0 - throw_t / 0.3
        rpos += Vector3(0, 0.15 * sin(p4 * PI), -0.15 * p4)
        rrot = Vector3(-60 * p4 + 30, 0, 0)
    var k = minf(1.0, 16.0 * dt)
    rh.position = rh.position.lerp(rpos, k)
    rh.rotation_degrees = rh.rotation_degrees.lerp(rrot, k)
    lh.position = lh.position.lerp(lpos, k)
    lh.rotation_degrees = lh.rotation_degrees.lerp(lrot, k)

func hit(x, z):
    var r = 0.35
    return w.blocked(Vector3(x - r, 0, z - r)) or w.blocked(Vector3(x + r, 0, z - r)) or w.blocked(Vector3(x - r, 0, z + r)) or w.blocked(Vector3(x + r, 0, z + r))

func try_move(d):
    var p = position
    if not hit(p.x + d.x, p.z):
        p.x += d.x
    if not hit(p.x, p.z + d.z):
        p.z += d.z
    position = p

func hurt(d):
    hp -= d
    g.hurt_a = 0.8
    Sfx.play2d(self, "hit", 2.0)
    if OS.has_feature("mobile"):
        Input.vibrate_handheld(90)
    if hp <= 0.0 and g.scr == "play":
        g.on_dead()

func tick(dt, ui):
    var pr = ui.pr
    yaw -= ui.lk.x
    pitch = clampf(pitch - ui.lk.y, -80.0, 80.0)
    rotation_degrees.y = yaw
    cam.rotation_degrees.x = pitch
    var m = ui.mv
    if m.length() > 1.0:
        m = m.normalized()
    var moving = m.length() > 0.1
    sprinting = moving and ui.sprint and stam > 0.0 and stam_lock <= 0.0 and m.y > -0.1
    if not moving:
        ui.sprint_t = false
    if sprinting:
        stam -= 22.0 * dt
        if stam <= 0.0:
            stam = 0.0
            stam_lock = 1.5
    else:
        stam_lock -= dt
        if stam_lock <= 0.0:
            stam = minf(100.0, stam + 14.0 * dt)
    var sp = 5.6 if sprinting else 3.2
    if hp < 30.0:
        sp *= 0.8
    var b = global_transform.basis
    try_move((b.x * m.x + (-b.z) * m.y) * sp * dt)
    if moving:
        bob += dt * (12.0 if sprinting else 8.0)
        step_t -= dt
        if step_t <= 0.0:
            step_t = 0.35 if sprinting else 0.55
            Sfx.play2d(self, "step", -14.0)
            w.noise(position, 16.0 if sprinting else (5.0 if torch else 3.0), null)
    cam.position.y = 1.62 + (sin(bob) * 0.04 if moving else 0.0)
    # flashlight
    if pr.get("torch", false):
        if batt > 0.0:
            torch = not torch
        else:
            g.say("Батарейка села")
    if torch:
        batt -= 0.4 * dt
        if batt <= 0.0:
            batt = 0.0
            torch = false
    var dng = clampf(1.0 - (w.near_d - 3.0) / 14.0, 0.0, 1.0)
    if hp < 35.0:
        dng = maxf(dng, 0.6)
    var flick = (batt < 15.0 and randf() < 0.1) or (dng > 0.5 and randf() < dng * 0.1)
    fl.visible = torch
    fl.light_energy = 0.7 if flick else 3.0
    # heartbeat
    hb_t -= dt
    if hb_t <= 0.0:
        hb_t = 1.2 - 0.8 * dng
        Sfx.play2d(self, "heart", -18.0 + 14.0 * dng)
        if dng > 0.6 and OS.has_feature("mobile"):
            Input.vibrate_handheld(30)
    # weapons
    if pr.get("wpn", false) and has_pistol:
        pistol_on = not pistol_on
        g.say("Пистолет" if pistol_on else "Бита")
    if pr.get("rel", false) and has_pistol and rel_t <= 0.0 and mag < 8 and res > 0:
        rel_t = 1.6
        g.say("Перезарядка...")
    atk_cd -= dt
    if rel_t > 0.0:
        rel_t -= dt
        if rel_t <= 0.0:
            var need = mini(8 - mag, res)
            mag += need
            res -= need
    if mz.visible:
        mz_t -= dt
        if mz_t <= 0.0:
            mz.visible = false
            mflash.visible = false
    if pr.get("atk", false) and atk_cd <= 0.0 and rel_t <= 0.0:
        attack()
    # heal / throw
    if pr.get("med", false) and med > 0 and hp < 100.0 and heal_t <= 0.0:
        med -= 1
        hp = minf(100.0, hp + 50.0)
        heal_t = 1.0
        Sfx.play2d(self, "pick", 0.0)
        g.say("Здоровье восстановлено")
    if pr.get("thr", false) and bottles > 0 and throw_t <= 0.0:
        bottles -= 1
        throw_t = 0.3
        var fwd = -cam.global_transform.basis.z
        var n = MeshInstance3D.new()
        n.mesh = w.capm(0.045, 0.22)
        n.material_override = w.mat(Color(0.3, 1.0, 0.4), true)
        n.position = cam.global_position + fwd * 0.6
        w.add_child(n)
        fly.append({"n": n, "v": fwd * 13.0 + Vector3(0, 2.5, 0)})
    for f in fly.duplicate():
        var v = f["v"]
        v.y -= 15.0 * dt
        f["v"] = v
        var np = f["n"].position + v * dt
        if w.blocked(np) or np.y < 0.1:
            Sfx.play3d(w, "bottle", f["n"].position, 3.0)
            w.noise_at(f["n"].position, 34.0)
            f["n"].queue_free()
            fly.erase(f)
        else:
            f["n"].position = np
            f["n"].rotate_x(dt * 10.0)
    # interact
    near = null
    var bd = 99.0
    for it in w.items:
        var dd = it["n"].position.distance_to(position)
        var lim = 3.2 if (it["k"] == "sub" or it["k"] == "radio") else 2.4
        if dd < lim and dd < bd:
            bd = dd
            near = it
    if pr.get("use", false) and near != null:
        g.use_item(near)
    vm_update(dt, moving)

func attack():
    var fwd = -cam.global_transform.basis.z
    if pistol_on and has_pistol:
        if mag <= 0:
            g.say("Перезарядись" if res > 0 else "Нет патронов")
            atk_cd = 0.3
            return
        mag -= 1
        atk_cd = 0.35
        pitch -= 3.0
        recoil = 1.0
        Sfx.play2d(self, "shot", 0.0)
        mz.visible = true
        mflash.visible = true
        mz_t = 0.05
        w.noise(position, 45.0, null)
        var o = cam.global_position
        var maxd = 60.0
        var s = 0.5
        while s < 60.0:
            if w.blocked(o + fwd * s):
                maxd = s
                break
            s += 0.5
        var best = null
        var bt = maxd
        var dmg = 55.0
        for z in w.zs.duplicate():
            if not is_instance_valid(z) or z.dead:
                continue
            for part in [[1.25, 0.45, 55.0], [1.85, 0.25, 110.0]]:
                var c = z.position + Vector3(0, part[0] * z.sc, 0)
                var to = c - o
                var tt = to.dot(fwd)
                if tt < 0.0 or tt > bt:
                    continue
                if (to - fwd * tt).length() < part[1] * z.sc:
                    best = z
                    bt = tt
                    dmg = part[2]
        if best != null:
            best.hurt(dmg)
    else:
        atk_cd = 0.7
        swing_t = 0.35
        Sfx.play2d(self, "swing", -4.0)
        w.noise(position, 9.0, null)
        for z in w.zs.duplicate():
            if not is_instance_valid(z) or z.dead:
                continue
            var d = z.position - position
            d.y = 0.0
            if d.length() < 2.3 and rad_to_deg(fwd.angle_to(d)) < 60.0:
                z.hurt(38.0)
