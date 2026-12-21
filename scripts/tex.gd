extends RefCounted
# Procedural textures and materials (no external assets needed)
static var cache = {}
static var mcache = {}

static func h(x, y, s):
    var v = sin(float(x) * 127.1 + float(y) * 311.7 + float(s) * 74.7) * 43758.5453
    return v - floor(v)

static func vn(x, y, px, py, s):
    var ix = floori(x)
    var iy = floori(y)
    var fx = x - ix
    var fy = y - iy
    fx = fx * fx * (3.0 - 2.0 * fx)
    fy = fy * fy * (3.0 - 2.0 * fy)
    var a = h(posmod(ix, px), posmod(iy, py), s)
    var b = h(posmod(ix + 1, px), posmod(iy, py), s)
    var c = h(posmod(ix, px), posmod(iy + 1, py), s)
    var d = h(posmod(ix + 1, px), posmod(iy + 1, py), s)
    return lerpf(lerpf(a, b, fx), lerpf(c, d, fx), fy)

static func fbm(u, v, p, s):
    return vn(u * p, v * p, p, p, s) * 0.55 + vn(u * p * 2.0, v * p * 2.0, p * 2, p * 2, s + 1) * 0.3 + vn(u * p * 4.0, v * p * 4.0, p * 4, p * 4, s + 2) * 0.15

static func px(n, u, v, x, y):
    match n:
        "brick":
            var row = floori(v * 8.0)
            var bx = u * 4.0 + (0.5 if row % 2 == 1 else 0.0)
            var fx = bx - floor(bx)
            var fy = v * 8.0 - row
            var grime = 0.7 + 0.3 * fbm(u, v, 4, 3)
            if fx < 0.05 or fx > 0.95 or fy < 0.1:
                var m = (0.45 + 0.15 * h(x, y, 2)) * grime
                return Color(m, m, m * 0.95)
            var id = posmod(floori(bx), 4) + row * 5
            var s = (0.62 + 0.3 * h(id, row, 1)) * grime
            return Color(s, s * 0.93, s * 0.87)
        "plaster":
            var s = 0.72 + 0.22 * fbm(u, v, 4, 5)
            s -= 0.25 * smoothstep(0.55, 0.9, vn(u * 8.0, v * 2.0, 8, 2, 9))
            if absf(fbm(u, v, 3, 9) - 0.5) < 0.012:
                s *= 0.5
            return Color(s, s, s * 0.97)
        "concrete":
            var s = 0.55 + 0.3 * fbm(u, v, 6, 4)
            if h(x, y, 3) > 0.985:
                s *= 0.6
            return Color(s, s, s)
        "asphalt":
            var s = 0.28 + 0.12 * fbm(u, v, 8, 6)
            if h(x, y, 7) > 0.92:
                s += 0.2
            if absf(fbm(u, v, 3, 13) - 0.5) < 0.008:
                s *= 0.4
            return Color(s, s, s * 1.05)
        "wood_floor":
            var row = floori(v * 6.0)
            var fy = v * 6.0 - row
            var off = h(row, 0, 3)
            var ux = fposmod(u * 2.0 + off, 1.0)
            var gr = vn(u * 3.0 + row * 7.0, v * 40.0, 3, 40, 5)
            var s = (0.75 + 0.3 * h(row, 1, 8)) * (0.55 + 0.45 * gr)
            if fy < 0.07 or ux < 0.015:
                s *= 0.35
            return Color(s * 0.9, s * 0.65, s * 0.4)
        "tile":
            var fx = fposmod(u * 4.0, 1.0)
            var fy = fposmod(v * 4.0, 1.0)
            if fx < 0.05 or fy < 0.05:
                return Color(0.3, 0.3, 0.3)
            var s = 0.72 + 0.1 * h(floori(u * 4.0), floori(v * 4.0), 5) + 0.1 * fbm(u, v, 4, 6)
            return Color(s, s, s * 0.97)
        "metal":
            var st = vn(u * 2.0, v * 64.0, 2, 64, 3)
            var s = 0.55 + 0.25 * st + 0.1 * fbm(u, v, 4, 2)
            if h(floori(v * 64.0), 0, 4) > 0.97:
                s += 0.2
            return Color(s * 0.95, s, s * 1.05)
        "rust":
            var t = smoothstep(0.4, 0.65, fbm(u, v, 5, 11))
            var rs = Color(0.6, 0.3, 0.12) * (0.7 + 0.5 * h(x, y, 1))
            return Color(0.4, 0.41, 0.43).lerp(rs, t)
        "plastic":
            var s = 0.88 + 0.06 * fbm(u, v, 6, 2)
            if absf(vn(u * 20.0, v * 3.0, 20, 3, 4) - 0.5) < 0.02:
                s -= 0.12
            return Color(s, s, s)
        "paper":
            var s = 0.9 + 0.1 * fbm(u, v, 4, 3)
            var c = Color(0.95 * s, 0.9 * s, 0.76 * s)
            var fy = fposmod(v * 8.0, 1.0)
            if fy < 0.05:
                c = Color(0.55, 0.65, 0.8)
            elif fy > 0.25 and fy < 0.65 and u > 0.1 and u < 0.9:
                if h(floori(u * 40.0), floori(v * 8.0), 3) > 0.5:
                    c = Color(0.2, 0.18, 0.22)
            var d = Vector2(u - 0.75, v - 0.3).length()
            if d > 0.12 and d < 0.16:
                c = c.lerp(Color(0.5, 0.35, 0.2), 0.6)
            return c
        "crate":
            var fx = fposmod(u * 4.0, 1.0)
            var gr = vn(u * 4.0, v * 50.0, 4, 50, 6)
            var s = (0.45 + 0.4 * gr) * (0.8 + 0.4 * h(floori(u * 4.0), 0, 2))
            if fx < 0.04 or fx > 0.97:
                s *= 0.35
            if absf(u - v) < 0.045 or absf(u - (1.0 - v)) < 0.045:
                s *= 0.6
            return Color(s * 1.0, s * 0.75, s * 0.45)
        "olive":
            var s = 0.75 + 0.3 * fbm(u, v, 5, 8)
            var c = Color(0.28, 0.33, 0.2) * s
            if h(x, y, 5) > 0.975:
                c = Color(0.55, 0.55, 0.5)
            if v > 0.42 and v < 0.58:
                if h(floori(u * 22.0), 0, 2) > 0.45 and fposmod(u * 22.0, 1.0) > 0.2:
                    c = Color(0.85, 0.72, 0.2)
            if absf(v - 0.12) < 0.02 or absf(v - 0.88) < 0.02:
                c = Color(0.7, 0.58, 0.16)
            return c
        "warning":
            var g = 0.8 + 0.2 * fbm(u, v, 4, 3)
            if fposmod((u + v) * 6.0, 1.0) < 0.5:
                return Color(0.9, 0.75, 0.1) * g
            return Color(0.07, 0.07, 0.07) * g
        "cloth":
            var wv = 0.9 if (x + y) % 2 == 0 else 1.0
            var s = (0.6 + 0.4 * fbm(u, v, 3, 4)) * wv
            return Color(s, s, s)
        "skin":
            var s = 0.78 + 0.18 * fbm(u, v, 5, 12)
            var c = Color(s, s * 0.97, s * 0.92)
            if absf(fbm(u, v, 6, 3) - 0.5) < 0.025:
                c = c.lerp(Color(0.35, 0.4, 0.55), 0.7)
            if fbm(u, v, 3, 15) > 0.68:
                c = c.lerp(Color(0.5, 0.2, 0.18), 0.5)
            return c
        "leather":
            var s = 0.35 + 0.5 * vn(u * 16.0, v * 16.0, 16, 16, 2)
            return Color(s, s * 0.85, s * 0.7)
        "label_bottle":
            var c = Color(0.9, 0.85, 0.7)
            if v < 0.1 or v > 0.9:
                c = Color(0.55, 0.1, 0.1)
            elif v > 0.3 and v < 0.7 and u > 0.1 and u < 0.9:
                if h(floori(u * 24.0), floori(v * 10.0), 3) > 0.45:
                    c = Color(0.15, 0.12, 0.1)
            return c
        "label_battery":
            var c = Color(0.1, 0.4, 0.85)
            if v < 0.12 or v > 0.88:
                c = Color(0.05, 0.05, 0.05)
            elif v > 0.4 and v < 0.6:
                c = Color(0.95, 0.95, 0.95)
            if (absf(v - 0.27) < 0.03 and absf(u - 0.25) < 0.1) or (absf(u - 0.25) < 0.03 and absf(v - 0.27) < 0.1):
                c = Color(1, 1, 1)
            return c
        "window":
            var edge = minf(minf(u, 1.0 - u), minf(v, 1.0 - v))
            if edge < 0.06 or absf(u - 0.5) < 0.025 or absf(v - 0.4) < 0.025:
                return Color(0.55, 0.55, 0.55)
            var c = Color(0.12, 0.17, 0.25) * (0.5 + 0.3 * v) * 2.0
            if absf((u + v) - 0.9) < 0.1:
                c += Color(0.1, 0.12, 0.15)
            return c * (0.8 + 0.2 * fbm(u, v, 4, 5))
        "window_lit":
            var edge = minf(minf(u, 1.0 - u), minf(v, 1.0 - v))
            if edge < 0.06 or absf(u - 0.5) < 0.025 or absf(v - 0.4) < 0.025:
                return Color(0.15, 0.1, 0.05)
            return Color(0.95, 0.75, 0.4) * (0.7 + 0.3 * fbm(u, v, 3, 6))
        "bark":
            var s = 0.3 + 0.4 * vn(u * 10.0, v * 2.0, 10, 2, 4)
            return Color(s * 0.8, s * 0.6, s * 0.45)
        "screen":
            var c = Color(0.0, 0.12, 0.05)
            if fposmod(v * 16.0, 1.0) < 0.3:
                c = Color(0.0, 0.18, 0.08)
            if absf(v - (0.5 + 0.25 * sin(u * 25.0))) < 0.04:
                c = Color(0.3, 1.0, 0.5)
            return c
        "blood":
            var a = 0.0
            for i in range(5):
                var d = Vector2(u - h(i, 0, 21), v - h(i, 1, 21)).length()
                var r = (0.08 + 0.18 * h(i, 2, 21)) * (0.8 + 0.4 * fbm(u, v, 6, i))
                a = maxf(a, smoothstep(r, r * 0.5, d))
            return Color(0.3 - 0.1 * a, 0.02, 0.02, a * 0.85)
    return Color(0.5, 0.5, 0.5)

static func get_tex(n):
    if cache.has(n):
        return cache[n]
    var sz = 128 if n == "brick" else 64
    var img = Image.create(sz, sz, false, Image.FORMAT_RGBA8 if n == "blood" else Image.FORMAT_RGB8)
    for y in range(sz):
        for x in range(sz):
            img.set_pixel(x, y, px(n, float(x) / sz, float(y) / sz, x, y))
    img.generate_mipmaps()
    var t = ImageTexture.create_from_image(img)
    cache[n] = t
    return t

static func mat(col, tx = "", ts = 1.0, glow = false, alpha = false, em = 0.0, tri = true):
    var k = str(col) + tx + str(ts) + str(glow) + str(alpha) + str(em) + str(tri)
    if mcache.has(k):
        return mcache[k]
    var m = StandardMaterial3D.new()
    m.albedo_color = col
    m.roughness = 0.9
    if tx != "":
        m.albedo_texture = get_tex(tx)
        if tri:
            m.uv1_triplanar = true
            m.uv1_scale = Vector3(ts, ts, ts)
    if glow:
        m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    if alpha:
        m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    if em > 0.0:
        m.emission_enabled = true
        m.emission = col
        if tx != "":
            m.emission_texture = get_tex(tx)
        m.emission_energy_multiplier = em
    mcache[k] = m
    return m
