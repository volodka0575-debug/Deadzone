extends Control
var g
var font
var mv = Vector2.ZERO
var lk = Vector2.ZERO
var lk_acc = Vector2.ZERO
var pr = {}
var sprint = false
var sprint_t = false
var touch_mode = false
var joy_id = -1
var joy_o = Vector2.ZERO
var joy_p = Vector2.ZERO
var look_id = -1
var btn_id = {}
var menu_btns = []
const CEN = HORIZONTAL_ALIGNMENT_CENTER

func _ready():
    font = ThemeDB.fallback_font
    touch_mode = OS.has_feature("mobile")
    mouse_filter = Control.MOUSE_FILTER_IGNORE

func rects():
    var W = size.x
    var H = size.y
    return {
        "atk": Rect2(W - 240, H - 260, 180, 180),
        "use": Rect2(W - 400, H - 170, 130, 130),
        "run": Rect2(W - 400, H - 310, 120, 120),
        "rel": Rect2(W - 260, H - 390, 100, 100),
        "torch": Rect2(W - 140, H - 390, 100, 100),
        "thr": Rect2(W - 520, H - 170, 110, 110),
        "med": Rect2(W - 520, H - 300, 110, 110),
        "wpn": Rect2(W - 520, H - 430, 110, 110),
        "pause": Rect2(W - 90, 20, 70, 70)
    }

func frame():
    var m = Vector2.ZERO
    if joy_id >= 0:
        m = Vector2((joy_p.x - joy_o.x) / 90.0, -(joy_p.y - joy_o.y) / 90.0)
        if m.length() > 1.0:
            m = m.normalized()
    var kx = (1 if Input.is_key_pressed(KEY_D) else 0) - (1 if Input.is_key_pressed(KEY_A) else 0)
    var ky = (1 if Input.is_key_pressed(KEY_W) else 0) - (1 if Input.is_key_pressed(KEY_S) else 0)
    if kx != 0 or ky != 0:
        m = Vector2(kx, ky)
        touch_mode = false
    mv = m
    lk = lk_acc
    lk_acc = Vector2.ZERO
    sprint = sprint_t or Input.is_key_pressed(KEY_SHIFT)

func _input(e):
    if g.scr == "play":
        play_input(e)
    else:
        menu_input(e)

func play_input(e):
    if e is InputEventScreenTouch:
        touch_mode = true
        if e.pressed:
            down(e.index, e.position)
        else:
            up(e.index)
    elif e is InputEventScreenDrag:
        if e.index == joy_id:
            joy_p = e.position
        elif e.index == look_id:
            lk_acc += e.relative * 0.16
    elif e is InputEventMouseMotion:
        if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
            lk_acc += e.relative * 0.12
        elif OS.has_feature("mobile"):
            touch_mode = false
    elif e is InputEventMouseButton and e.pressed:
        if e.button_index == MOUSE_BUTTON_LEFT and not touch_mode:
            pr["atk"] = true
    elif e is InputEventKey and e.pressed and not e.echo:
        match e.keycode:
            KEY_E:
                pr["use"] = true
            KEY_F:
                pr["torch"] = true
            KEY_R:
                pr["rel"] = true
            KEY_G:
                pr["thr"] = true
            KEY_H:
                pr["med"] = true
            KEY_Q:
                pr["wpn"] = true
            KEY_ESCAPE:
                g.pause()

func down(i, p):
    var r = rects()
    for k in r:
        if r[k].has_point(p):
            btn_id[i] = k
            pr[k] = true
            if k == "run":
                sprint_t = not sprint_t
            if k == "pause":
                g.pause()
            return
    if p.x < size.x * 0.45 and joy_id < 0:
        joy_id = i
        joy_o = p
        joy_p = p
    elif look_id < 0:
        look_id = i

func up(i):
    if i == joy_id:
        joy_id = -1
    if i == look_id:
        look_id = -1
    btn_id.erase(i)

func menu_input(e):
    var p = null
    if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
        p = e.position
    elif e is InputEventScreenTouch and e.pressed:
        p = e.position
    elif e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
        g.resume()
    if p == null:
        return
    for b in menu_btns:
        if b[1].has_point(p):
            g.action(b[0])
            return

func txt(s, x, y, fs, col, al = HORIZONTAL_ALIGNMENT_LEFT, wd = -1.0):
    draw_string(font, Vector2(x, y), s, al, wd, fs, col)

func para(s, x, y, wd, fs, col):
    draw_multiline_string(font, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, wd, fs, -1, col)

func btn(id, label, r):
    menu_btns.append([id, r])
    draw_rect(r, Color(0.12, 0.07, 0.09, 0.95))
    draw_rect(r, Color(0.7, 0.1, 0.12), false, 2.0)
    txt(label, r.position.x, r.position.y + r.size.y * 0.65, 28, Color(0.92, 0.86, 0.8), CEN, r.size.x)

func bar(x, y, wd, h, v, col):
    draw_rect(Rect2(x, y, wd, h), Color(0, 0, 0, 0.5))
    draw_rect(Rect2(x, y, wd * clampf(v, 0.0, 1.0), h), col)

func hud():
    var W = size.x
    var H = size.y
    var p = g.player
    bar(20, 20, 260, 18, p.hp / 100.0, Color(0.75, 0.1, 0.12))
    bar(20, 44, 260, 10, p.stam / 100.0, Color(0.85, 0.75, 0.2))
    bar(20, 60, 260, 10, p.batt / 100.0, Color(0.3, 0.6, 1.0))
    var wpn = "Бита"
    if p.pistol_on:
        wpn = "Пистолет %d/%d" % [p.mag, p.res]
    txt(wpn + "   Аптечки: %d   Бутылки: %d" % [p.med, p.bottles], 20, 100, 20, Color(0.85, 0.85, 0.8))
    txt(g.objective(), 20, 132, 22, Color(0.95, 0.82, 0.5))
    txt(g.hint(), 20, 158, 16, Color(0.7, 0.7, 0.65))
    var tp = g.target_pos()
    if tp != null:
        var d = tp - p.position
        var rel = wrapf(atan2(-d.x, -d.z) - deg_to_rad(p.yaw), -PI, PI)
        var c = Vector2(W * 0.5, 55)
        var dir = Vector2(sin(rel), -cos(rel))
        var perp = Vector2(-dir.y, dir.x)
        draw_colored_polygon(PackedVector2Array([c + dir * 26, c - dir * 14 + perp * 16, c - dir * 14 - perp * 16]), Color(0.95, 0.8, 0.3, 0.9))
        txt("%d м" % int(Vector2(d.x, d.z).length()), W * 0.5 - 40, 105, 18, Color(0.95, 0.8, 0.3), CEN, 80)
    draw_circle(Vector2(W * 0.5, H * 0.5), 3, Color(1, 1, 1, 0.6))
    if g.toast_t > 0.0:
        txt(g.toast, 0, H * 0.66, 26, Color(1, 0.95, 0.85), CEN, W)
    if p.near != null and g.scr == "play":
        var key = "ВЗЯТЬ" if touch_mode else "E"
        txt("[" + key + "] " + g.item_label(p.near), 0, H * 0.58, 24, Color(0.6, 1, 0.7), CEN, W)
    if g.hurt_a > 0.0:
        draw_rect(Rect2(0, 0, W, H), Color(0.7, 0, 0, g.hurt_a * 0.5))

func touch_ui():
    var r = rects()
    var p = g.player
    var labels = {"atk": "ОГОНЬ" if p.pistol_on else "УДАР", "use": "ВЗЯТЬ", "run": "БЕГ", "torch": "СВЕТ", "rel": "ПЕРЕЗ", "thr": "БРОСОК", "med": "ЛЕЧИТЬ", "wpn": "ОРУЖИЕ", "pause": "II"}
    for k in r:
        var rc = r[k]
        var c = rc.get_center()
        var on = (k == "run" and sprint_t)
        draw_circle(c, rc.size.x * 0.5, Color(1, 0.3, 0.3, 0.3) if on else Color(1, 1, 1, 0.14))
        txt(labels[k], rc.position.x, c.y + 7, 18, Color(1, 1, 1, 0.85), CEN, rc.size.x)
    var jo = joy_o if joy_id >= 0 else Vector2(170, size.y - 170)
    var jp = joy_p if joy_id >= 0 else jo
    draw_circle(jo, 90, Color(1, 1, 1, 0.08))
    draw_circle(jo + (jp - jo).limit_length(90.0), 34, Color(1, 1, 1, 0.25))

func shade():
    draw_rect(Rect2(0, 0, size.x, size.y), Color(0, 0, 0, 0.82))

func _draw():
    menu_btns.clear()
    var W = size.x
    var H = size.y
    var s = g.scr
    var cx = W * 0.5 - 280.0
    if s == "menu" or s == "ch2" or s == "help" or s == "loading":
        draw_rect(Rect2(0, 0, W, H), Color(0.03, 0.015, 0.02))
    elif g.player != null and s != "intro":
        hud()
        if s == "play" and touch_mode:
            touch_ui()
    match s:
        "loading":
            txt("ЗАГРУЗКА...", 0, H * 0.45, 40, Color(0.85, 0.8, 0.75), CEN, W)
            bar(W * 0.5 - 250, H * 0.52, 500, 14, g.load_p, Color(0.75, 0.1, 0.12))
            txt("Строим мёртвый район", 0, H * 0.52 + 50, 20, Color(0.6, 0.55, 0.5), CEN, W)
        "menu":
            txt("МЁРТВАЯ ЗОНА", 0, 150, 64, Color(0.8, 0.1, 0.12), CEN, W)
            txt("3D хоррор на выживание", 0, 195, 22, Color(0.6, 0.55, 0.5), CEN, W)
            btn("ch1", "ГЛАВА 1 · Тихий район", Rect2(cx, 250, 560, 70))
            btn("ch2", "ГЛАВА 2 · Зима (в разработке)", Rect2(cx, 335, 560, 70))
            btn("help", "Управление", Rect2(cx, 420, 560, 70))
            if not OS.has_feature("mobile"):
                btn("quit", "Выход", Rect2(cx, 505, 560, 70))
        "intro":
            draw_rect(Rect2(0, 0, W, H), Color(0.02, 0.01, 0.015))
            para(g.INTRO, W * 0.5 - 420, 90, 840, 24, Color(0.9, 0.85, 0.78))
            btn("start", "Начать", Rect2(cx, H - 130, 560, 70))
        "ch2":
            para(g.CH2, W * 0.5 - 420, 90, 840, 24, Color(0.8, 0.9, 1.0))
            btn("back", "Назад", Rect2(cx, H - 130, 560, 70))
        "help":
            para(g.HELP, W * 0.5 - 420, 70, 840, 22, Color(0.9, 0.85, 0.78))
            btn("back", "Назад", Rect2(cx, H - 110, 560, 70))
        "pause":
            shade()
            txt("ПАУЗА", 0, 190, 54, Color(0.9, 0.85, 0.8), CEN, W)
            btn("resume", "Продолжить", Rect2(cx, 250, 560, 70))
            btn("restart", "Начать главу заново", Rect2(cx, 335, 560, 70))
            btn("menu", "В главное меню", Rect2(cx, 420, 560, 70))
        "read":
            shade()
            para(g.read_text, W * 0.5 - 380, 200, 760, 26, Color(1, 0.95, 0.75))
            btn("close", "Закрыть", Rect2(cx, H - 130, 560, 70))
        "dead":
            shade()
            txt("ТЫ ПОГИБ", 0, 200, 64, Color(0.8, 0.1, 0.12), CEN, W)
            txt("Убито мертвецов: %d" % g.kills, 0, 250, 24, Color(0.85, 0.8, 0.75), CEN, W)
            btn("restart", "Попробовать снова", Rect2(cx, 300, 560, 70))
            btn("menu", "В главное меню", Rect2(cx, 385, 560, 70))
        "win":
            shade()
            txt("ГЛАВА 1 ПРОЙДЕНА", 0, 180, 54, Color(0.5, 1, 0.6), CEN, W)
            para("Вертолёт поднимается над Тихим районом. Внизу гаснут фонари, и мертвецы поворачивают головы вслед.\n\nКонец главы 1. Продолжение: Глава 2 · Белая тишина (в разработке).", W * 0.5 - 380, 240, 760, 24, Color(0.9, 0.9, 0.85))
            txt("Убито мертвецов: %d" % g.kills, 0, 420, 22, Color(0.85, 0.8, 0.75), CEN, W)
            btn("menu", "В главное меню", Rect2(cx, 480, 560, 70))
