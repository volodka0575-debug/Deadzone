extends RefCounted
const SR = 22050
static var cache = {}

static func clip(n):
    if cache.has(n):
        return cache[n]
    var ln = 0.3
    match n:
        "shot":
            ln = 0.5
        "hit":
            ln = 0.25
        "swing":
            ln = 0.25
        "groan":
            ln = 1.4
        "heart":
            ln = 0.4
        "siren":
            ln = 3.0
        "bottle":
            ln = 0.5
        "step":
            ln = 0.18
        "amb":
            ln = 4.0
    var cnt = int(ln * SR)
    var data = PackedByteArray()
    data.resize(cnt * 2)
    var rng = RandomNumberGenerator.new()
    rng.seed = 12345
    for i in range(cnt):
        var t = float(i) / SR
        var p = float(i) / cnt
        var e = 1.0 - p
        var nz = rng.randf() * 2.0 - 1.0
        var v = 0.0
        match n:
            "shot":
                v = nz * pow(e, 3.0) * 0.9 + sin(t * 120.0 * TAU) * pow(e, 2.0) * 0.5
            "hit":
                v = (nz * 0.4 + sin(t * 90.0 * TAU)) * pow(e, 2.5)
            "swing":
                v = nz * sin(p * PI) * 0.25
            "groan":
                v = (sin(t * (70.0 + 25.0 * sin(t * 5.0)) * TAU) * 0.5 + nz * 0.12) * sin(p * PI)
            "pick":
                v = sin(t * (660.0 + 660.0 * p) * TAU) * e * 0.4
            "heart":
                v = sin(t * 55.0 * TAU) * pow(e, 3.0)
            "siren":
                v = sin(t * (600.0 + 300.0 * sin(t * 3.0)) * TAU) * 0.3
            "bottle":
                v = nz * pow(e, 6.0) * 0.6 + sin(t * 2500.0 * TAU) * pow(e, 8.0) * 0.4
            "step":
                v = nz * pow(e, 4.0) * 0.25
            "amb":
                v = sin(t * 41.0 * TAU) * 0.25 + sin(t * 43.0 * TAU) * 0.25
        data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 28000.0))
    var s = AudioStreamWAV.new()
    s.format = AudioStreamWAV.FORMAT_16_BITS
    s.mix_rate = SR
    s.stereo = false
    s.data = data
    if n == "amb":
        s.loop_mode = AudioStreamWAV.LOOP_FORWARD
        s.loop_begin = 0
        s.loop_end = cnt
    cache[n] = s
    return s

static func play2d(parent, n, vol = 0.0):
    var p = AudioStreamPlayer.new()
    p.stream = clip(n)
    p.volume_db = vol
    parent.add_child(p)
    p.play()
    p.finished.connect(p.queue_free)

static func play3d(parent, n, pos, vol = 0.0):
    var p = AudioStreamPlayer3D.new()
    p.stream = clip(n)
    p.volume_db = vol
    p.unit_size = 8.0
    p.max_distance = 70.0
    p.position = pos
    parent.add_child(p)
    p.play()
    p.finished.connect(p.queue_free)
