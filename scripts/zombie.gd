extends Node3D
const Sfx = preload("res://scripts/sfx.gd")
# kind: 0 walker, 1 runner, 2 brute. state: 0 wander, 1 investigate, 2 chase
var g
var w
var kind = 0
var hp = 70.0
var spd = 1.0
var csp = 2.0
var dmg = 10.0
var sc = 1.0
var state = 0
var dead = false
var fld = null
var tgt = Vector3.ZERO
var t = 0.0
var pt = 0.0
var lose = 0.0
var atk = 0.0
var gt = 3.0
var stun = 0.0
var wt = 0.0
var heading = 0.0
var idle = false
var anim = 0.0
var ph = 0.0
var swing = 0.0
var moving = false
var hip
var head
var arm_l
var arm_r
var leg_l
var leg_r

func init(k, world, main):
    kind = k
    w = world
    g = main
    sc = [0.95, 0.9, 1.4][k]
    hp = [70.0, 45.0, 260.0][k]
    spd = [1.0, 1.5, 1.2][k]
    csp = [2.0, 4.6, 2.9][k]
    dmg = [12.0, 9.0, 30.0][k]
    var v = randi() % 4
    var base = [Color(0.45, 0.55, 0.38), Color(0.6, 0.55, 0.42), Color(0.5, 0.35, 0.3)][k]
    var skin = base.lerp(Color(0.55, 0.55, 0.5), randf() * 0.35)
    var shirts = [Color(0.35, 0.12, 0.1), Color(0.15, 0.2, 0.35), Color(0.25, 0.25, 0.22), Color(0.4, 0.38, 0.3), Color(0.2, 0.3, 0.2), Color(0.75, 0.75, 0.72)]
    var pants = [Color(0.12, 0.13, 0.2), Color(0.18, 0.15, 0.1), Color(0.1, 0.1, 0.1), Color(0.2, 0.2, 0.25)]
    var shirt = shirts[randi() % shirts.size()]
    if k == 2:
        shirt = Color(0.18, 0.18, 0.2)
    var pant = pants[randi() % pants.size()]
    var wd = 1.25 if k == 2 else (0.85 if k == 1 else 1.0)
    hip = Node3D.new()
    hip.position = Vector3(0, 0.95, 0)
    add_child(hip)
    # torso, shoulders, belly
    w.part(hip, w.capm(0.2 * wd, 0.78), Vector3(0, 0.38, 0), shirt, false, Vector3.ZERO, "cloth", 2.0)
    w.part(hip, w.bm(Vector3(0.62 * wd, 0.16, 0.3)), Vector3(0, 0.68, 0), shirt, false, Vector3.ZERO, "cloth", 2.0)
    w.part(hip, w.bm(Vector3(0.4 * wd, 0.2, 0.3)), Vector3(0, 0.0, 0), pant, false, Vector3.ZERO, "cloth", 2.0)
    # damage: blood, torn cloth, ribs
    w.part(hip, w.bm(Vector3(0.28, 0.32, 0.02)), Vector3(randf_range(-0.1, 0.1), 0.4, -0.2), Color(0.28, 0.02, 0.02))
    w.part(hip, w.bm(Vector3(0.1, 0.35, 0.02)), Vector3(0.2 * wd, 0.1, -0.2), shirt.darkened(0.3), false, Vector3(0, 0, 8))
    w.part(hip, w.bm(Vector3(0.14, 0.04, 0.02)), Vector3(0.0, 0.2, -0.2), Color(0.9, 0.85, 0.7))
    w.part(hip, w.bm(Vector3(0.14, 0.04, 0.02)), Vector3(0.0, 0.28, -0.2), Color(0.9, 0.85, 0.7))
    w.part(hip, w.bm(Vector3(0.1, 0.35, 0.02)), Vector3(-0.15 * wd, 0.15, 0.2), Color(0.28, 0.02, 0.02))
    if k == 2:
        w.part(hip, w.bm(Vector3(0.7, 0.55, 0.12)), Vector3(0, 0.45, -0.2), Color(0.12, 0.12, 0.14))
        w.part(hip, w.bm(Vector3(0.3, 0.2, 0.3)), Vector3(-0.42, 0.72, 0), Color(0.15, 0.15, 0.17))
        w.part(hip, w.bm(Vector3(0.3, 0.2, 0.3)), Vector3(0.42, 0.72, 0), Color(0.15, 0.15, 0.17))
        w.part(hip, w.cylm(0.03, 0.03, 0.8), Vector3(0, 0.05, -0.24), Color(0.4, 0.4, 0.42), false, Vector3(0, 0, 90))
    # head
    head = Node3D.new()
    head.position = Vector3(0, 0.95, -0.03)
    hip.add_child(head)
    w.part(head, w.sphm(0.15), Vector3.ZERO, skin, false, Vector3.ZERO, "skin", 3.0)
    w.part(head, w.bm(Vector3(0.15, 0.06, 0.13)), Vector3(0, -0.13, -0.05), skin.darkened(0.25), false, Vector3.ZERO, "skin", 3.0)
    w.part(head, w.bm(Vector3(0.1, 0.03, 0.02)), Vector3(0, -0.1, -0.12), Color(0.35, 0.03, 0.03))
    w.part(head, w.sphm(0.028), Vector3(-0.06, 0.02, -0.13), Color(1.0, 0.1, 0.05), true)
    w.part(head, w.sphm(0.028), Vector3(0.06, 0.02, -0.13), Color(1.0, 0.1, 0.05), true)
    if v == 0:
        w.part(head, w.bm(Vector3(0.28, 0.1, 0.28)), Vector3(0, 0.1, 0.03), Color(0.1, 0.08, 0.06))
    elif v == 1:
        w.part(head, w.bm(Vector3(0.32, 0.09, 0.32)), Vector3(0, 0.13, 0.0), Color(0.08, 0.1, 0.2))
        w.part(head, w.bm(Vector3(0.24, 0.03, 0.12)), Vector3(0, 0.11, -0.2), Color(0.08, 0.1, 0.2))
    elif v == 2:
        w.part(head, w.bm(Vector3(0.08, 0.1, 0.02)), Vector3(0.08, 0.06, -0.14), Color(0.3, 0.02, 0.02))
    # arms
    arm_l = make_arm(-0.38 * wd, shirt, skin, v == 3)
    arm_r = make_arm(0.38 * wd, shirt, skin, false)
    # legs
    leg_l = make_leg(-0.13 * wd, pant, false, Vector3.ZERO, "cloth", 2.0)
    leg_r = make_leg(0.13 * wd, pant, false, Vector3.ZERO, "cloth", 2.0)
    scale = Vector3(sc, sc, sc)
    heading = randf() * TAU
    gt = randf_range(2.0, 10.0)
    ph = randf() * 6.0

func make_arm(x, shirt, skin, short):
    var a = Node3D.new()
    a.position = Vector3(x, 0.66, 0)
    hip.add_child(a)
    var ln = 0.35 if short else 0.62
    w.part(a, w.capm(0.065, ln), Vector3(0, 0, -ln * 0.5), shirt, false, Vector3(90, 0, 0), "cloth", 2.0)
    if not short:
        w.part(a, w.capm(0.055, 0.3), Vector3(0, 0, -ln + 0.05), skin, false, Vector3(90, 0, 0), "skin", 3.0)
        w.part(a, w.sphm(0.07), Vector3(0, 0, -ln - 0.1), skin, false, Vector3.ZERO, "skin", 3.0)
    else:
        w.part(a, w.sphm(0.06), Vector3(0, 0, -ln), Color(0.4, 0.03, 0.03))
    return a

func make_leg(x, pant, false, Vector3.ZERO, "cloth", 2.0):
    var l = Node3D.new()
    l.position = Vector3(x, 0.95, 0)
    add_child(l)
    w.part(l, w.capm(0.085, 0.98), Vector3(0, -0.47, 0), pant, false, Vector3.ZERO, "cloth", 2.0)
    w.part(l, w.bm(Vector3(0.15, 0.1, 0.28)), Vector3(0, -0.93, -0.05), Color(0.3, 0.28, 0.26), false, Vector3.ZERO, "leather", 4.0)
    return l

func hear(p, r, f):
    if dead or state == 2:
        return
    var d = p - position
    d.y = 0.0
    if d.length() > r:
        return
    state = 1
    fld = f
    tgt = p
    t = 14.0

func hurt(d):
    if dead:
        return
    hp -= d
    stun = 0.1 if kind == 2 else 0.35
    if state != 2:
        state = 2
        lose = 7.0
    Sfx.play3d(w, "hit", position + Vector3(0, 1, 0), -2.0)
    if hp <= 0.0:
        die()

func die():
    dead = true
    g.kills += 1
    rotation_degrees = Vector3(-90, rotation_degrees.y, 0)
    position.y = 0.2 * sc
    w.blood(Vector3(position.x, 0, position.z))
    if randf() < 0.2 or kind == 2:
        w.add_item("ammo", Vector3(position.x, 0, position.z))
    var tm = Timer.new()
    tm.one_shot = true
    tm.wait_time = 40.0
    add_child(tm)
    tm.timeout.connect(queue_free)
    tm.start()

func face(d, dt):
    if d.length() > 0.01:
        rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.z), minf(1.0, 10.0 * dt))

func move(d, s, dt):
    var np = position + d * s * dt
    if not w.blocked(np):
        position = np
    moving = true
    face(d, dt)

func animate(dt):
    var rate = 4.0
    if state == 2:
        rate = [6.0, 11.0, 5.0][kind]
    elif state == 1:
        rate = 5.0
    if moving:
        ph += dt * rate
    var amp = 0.7 if moving else 0.0
    leg_l.rotation.x = sin(ph) * amp
    leg_r.rotation.x = -sin(ph) * amp
    var raise = 0.7 if state == 2 else 0.25
    var a = sin(ph) * 0.15 if moving else sin(anim * 1.3) * 0.05
    arm_l.rotation.x = raise + a - swing
    arm_r.rotation.x = raise - a - swing
    var lean = -0.3 if state == 2 else -0.1
    if kind == 1:
        lean -= 0.2
    hip.rotation.x = lerpf(hip.rotation.x, lean, minf(1.0, 6.0 * dt))
    hip.position.y = 0.95 + (absf(sin(ph)) * 0.04 if moving else 0.0)
    head.rotation.z = sin(anim * 0.8 + ph * 0.0) * 0.2 if state != 2 else sin(anim * 9.0) * 0.12
    head.rotation.x = 0.2 if state == 0 else 0.0

func _process(dt):
    if dead or g.scr != "play":
        return
    anim += dt
    swing = maxf(0.0, swing - dt * 3.0)
    var pp = g.player.position
    var to = pp - position
    to.y = 0.0
    var dist = to.length()
    visible = dist < 48.0
    moving = false
    pt -= dt
    if pt <= 0.0:
        pt = 0.2
        var vr = 18.0 if g.player.torch else 8.0
        if g.player.sprinting:
            vr += 6.0
        if kind == 1:
            vr += 4.0
        var fwd = -global_transform.basis.z
        var see = dist < vr and (state == 2 or rad_to_deg(fwd.angle_to(to)) < 75.0) and w.clear(position, pp)
        if dist < 2.2:
            see = true
        if see:
            if state != 2:
                Sfx.play3d(w, "groan", position, 0.0)
            state = 2
            lose = 7.0
        elif state == 2:
            lose -= 0.2
            if lose <= 0.0:
                state = 0
    if stun > 0.0:
        stun -= dt
        animate(dt)
        return
    gt -= dt
    if gt <= 0.0:
        gt = randf_range(6.0, 14.0)
        if dist < 24.0:
            Sfx.play3d(w, "groan", position, -4.0)
    match state:
        2:
            var reach = 2.0 if kind == 2 else 1.5
            var dd = to.normalized()
            if dist < reach:
                face(dd, dt)
                atk -= dt
                if atk <= 0.0:
                    atk = 1.1
                    swing = 0.9
                    g.player.hurt(dmg)
            elif dist < 6.0 and w.clear(position, pp):
                move(dd, csp, dt)
            else:
                var f = w.flow_dir(w.pf, position)
                if f == Vector3.ZERO:
                    f = dd
                move(f, csp, dt)
        1:
            t -= dt
            var tt = tgt - position
            tt.y = 0.0
            if tt.length() < 2.2 or t <= 0.0:
                state = 0
                wt = 2.0
            else:
                var f2 = w.flow_dir(fld if fld != null else w.pf, position)
                if f2 == Vector3.ZERO:
                    f2 = tt.normalized()
                move(f2, spd * 1.6, dt)
        0:
            wt -= dt
            if wt <= 0.0:
                wt = randf_range(2.0, 6.0)
                heading += randf_range(-2.0, 2.0)
                idle = randf() < 0.4
            if not idle:
                var d2 = Vector3(-sin(heading), 0, -cos(heading))
                if w.blocked(position + d2 * 1.0):
                    heading += 2.5
                else:
                    move(d2, spd, dt)
    animate(dt)
