extends Node
const WorldS = preload("res://scripts/world.gd")
const PlayerS = preload("res://scripts/player.gd")
const UI = preload("res://scripts/ui.gd")
const Sfx = preload("res://scripts/sfx.gd")

const INTRO = "ГЛАВА 1 · ТИХИЙ РАЙОН\n\nДень 9. Район назвали Тихим не зря: тишина наступила за одну ночь.\n\nТы, Илья, радист. Очнулся в доме на окраине. Рация молчит, но в последней передаче эвакуации говорилось: «Вертолёт заберёт выживших на западной площадке. Сначала запитайте радиовышку».\n\nПодстанции в центре не хватает трёх предохранителей. Они лежат в разных концах района. Мертвецы идут на шум, видят свет и чувствуют бег. Береги батарейку фонаря."
const CH2 = "ГЛАВА 2 · БЕЛАЯ ТИШИНА\n\nВ РАЗРАБОТКЕ\n\nВертолёт уходит на север, но топливо кончается над заснеженными горами. Метель глушит звуки, мороз пробирает до костей, а мёртвые застыли в сугробах и просыпаются от тепла.\n\nПланируется: горный посёлок, обсерватория, холод и костры, новые враги."
const HELP = "УПРАВЛЕНИЕ\n\nТелефон: левый палец — движение, правая часть экрана — камера. Кнопки справа: удар/огонь, взять, бег, свет, перезарядка, бросок бутылки, лечение, смена оружия.\n\nКлавиатура и мышь: WASD — движение, мышь — камера, ЛКМ — удар/огонь, E — взять, Shift — бег, F — фонарь, R — перезарядка, G — бросить бутылку, H — лечиться, Q — оружие, Esc — пауза.\n\nМертвецы слышат шаги, бег и выстрелы. Брошенная бутылка уводит их на звон."
const NOTES = [
    "Дневник Ани, день 3. По радио: «Оставайтесь дома». Но за стеной уже кричат. Мама просит не открывать дверь, даже если стучит папа.",
    "Записка на холодильнике: «Они идут на звук и на свет. Не бегай без нужды. Брось бутылку, и уйдут на звон».",
    "Журнал аптеки: предохранители от подстанции забрали сюда, чтобы не растащили. Сторож сказал: «Свет нам ещё пригодится».",
    "Рапорт: сирена подстанции собирает всех мёртвых района. Включайте питание, только если готовы бежать.",
    "Расписание эвакуации: вертолёт вылетает через 75 секунд после вызова с вышки. Ждите на западной площадке.",
    "Запись школьного сторожа: «Большой стоит у кабинета химии. Он не спит. Он ждёт, кто придёт за последним предохранителем»."
]

var scr = "menu"
var stage = 0
var call_t = 0.0
var wave_t = 0.0
var kills = 0
var toast = ""
var toast_t = 0.0
var hurt_a = 0.0
var read_text = ""
var w = null
var player = null
var ui
var level = null
var load_p = 0.0

func _ready():
    randomize()
    ui = UI.new()
    ui.g = self
    var cl = CanvasLayer.new()
    add_child(cl)
    cl.add_child(ui)
    ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var amb = AudioStreamPlayer.new()
    amb.stream = Sfx.clip("amb")
    amb.volume_db = -22.0
    add_child(amb)
    amb.play()

func say(t, d = 3.5):
    toast = t
    toast_t = d

func new_game(intro = true):
    if level != null:
        level.queue_free()
        level = null
    player = null
    scr = "loading"
    load_p = 0.0
    await get_tree().process_frame
    level = Node3D.new()
    add_child(level)
    w = WorldS.new()
    level.add_child(w)
    await w.build(self)
    player = PlayerS.new()
    level.add_child(player)
    player.setup(self, w)
    stage = 0
    call_t = 0.0
    wave_t = 0.0
    kills = 0
    hurt_a = 0.0
    scr = "intro" if intro else "play"
    say("Найди 3 предохранителя", 5.0)

func pause():
    if scr == "play":
        scr = "pause"

func resume():
    if scr == "pause":
        scr = "play"

func action(id):
    match id:
        "ch1":
            new_game(true)
        "ch2":
            scr = "ch2"
        "help":
            scr = "help"
        "back":
            scr = "menu"
        "start":
            scr = "play"
        "resume":
            resume()
        "restart":
            new_game(false)
        "menu":
            scr = "menu"
        "close":
            scr = "play"
        "quit":
            get_tree().quit()

func on_dead():
    scr = "dead"
    Sfx.play2d(self, "hit", 6.0)
    if OS.has_feature("mobile"):
        Input.vibrate_handheld(400)

func objective():
    match stage:
        0:
            return "Предохранители: %d/3" % player.fuses
        1:
            return "Запусти подстанцию в центре района"
        2:
            return "Иди к радиовышке на востоке и вызови вертолёт"
        3:
            return "Держись! До вылета: %d с" % int(call_t)
        4:
            return "Беги к площадке на западе!"
    return ""

func hint():
    if stage == 0:
        return "Аптека — северо-восток · Склад — юго-запад · Школа — юго-восток (опасно)"
    return ""

func target_pos():
    match stage:
        1:
            return w.sub_pos
        2, 3:
            return w.radio_pos
        4:
            return w.heli_pos
    return null

func item_label(it):
    match it["k"]:
        "medkit":
            return "Взять аптечку"
        "battery":
            return "Взять батарейку"
        "ammo":
            return "Взять патроны"
        "bottle":
            return "Взять бутылку"
        "fuse":
            return "Взять предохранитель"
        "note":
            return "Прочитать записку"
        "pistol":
            return "Взять пистолет"
        "sub":
            return "Вставить предохранители" if stage <= 1 else "Подстанция"
        "radio":
            return "Вызвать вертолёт" if stage == 2 else "Рация"
    return ""

func use_item(it):
    var k = it["k"]
    var p = player
    match k:
        "medkit":
            p.med += 1
            say("Аптечка +1")
        "battery":
            p.batt = minf(100.0, p.batt + 60.0)
            say("Фонарь подзаряжен")
        "ammo":
            p.res += 8
            say("Патроны +8")
        "bottle":
            p.bottles += 1
            say("Бутылка. Брось её, чтобы отвлечь мертвецов")
        "fuse":
            p.fuses += 1
            if p.fuses >= 3:
                stage = 1
                say("Все предохранители! Иди на подстанцию в центре", 5.0)
            else:
                say("Предохранитель %d/3" % p.fuses)
        "note":
            read_text = NOTES[it["id"]]
            scr = "read"
        "pistol":
            p.has_pistol = true
            p.pistol_on = true
            p.mag = 8
            p.res += 8
            say("Пистолет! Смена оружия: Q / кнопка ОРУЖИЕ", 5.0)
        "sub":
            if stage < 1:
                say("Нужны 3 предохранителя (%d/3)" % p.fuses)
            elif stage == 1:
                stage = 2
                w.power_on()
                say("Питание включено! Сирена привлекла мертвецов. К радиовышке!", 6.0)
            else:
                say("Уже работает")
            return
        "radio":
            if stage < 2:
                say("Рация без питания. Запусти подстанцию")
            elif stage == 2:
                stage = 3
                call_t = 75.0
                wave_t = 8.0
                w.noise(p.position, 70.0, null)
                say("Вызов отправлен! Продержись 75 секунд!", 5.0)
            else:
                say("Вертолёт уже вызван")
            return
    Sfx.play2d(self, "pick", 0.0)
    w.items.erase(it)
    it["n"].queue_free()

func stage_tick(dt):
    if stage == 3:
        call_t -= dt
        wave_t -= dt
        if wave_t <= 0.0:
            wave_t = 12.0
            w.wave()
        if call_t <= 0.0:
            stage = 4
            w.heli()
            say("Вертолёт вылетел! Беги к площадке на западе!", 6.0)
    elif stage == 4:
        if player.position.distance_to(w.heli_pos) < 6.0:
            scr = "win"
            Sfx.play2d(self, "pick", 0.0)

func _process(dt):
    toast_t = maxf(0.0, toast_t - dt)
    hurt_a = maxf(0.0, hurt_a - dt)
    var want = scr == "play" and not ui.touch_mode
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if want else Input.MOUSE_MODE_VISIBLE
    if scr == "play":
        ui.frame()
        player.tick(dt, ui)
        if scr == "play":
            w.tick(dt)
            stage_tick(dt)
        ui.pr.clear()
    ui.queue_redraw()

func _notification(what):
    if what == NOTIFICATION_WM_GO_BACK_REQUEST:
        if scr == "play":
            pause()
        elif scr == "pause":
            resume()
    elif what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
        pause()
