"""
Applet: New Year Countdown
Summary: Countdown to the New Year
Description: Counts down to the next New Year in one or two countries, with its own animation for days, hours, the last ten minutes, the last minute and the celebration.
Author: Tronbyt
"""

load("math.star", "math")
load("render.star", "canvas", "render")
load("schema.star", "schema")
load("time.star", "time")

WIDTH = 64
HEIGHT = 32
DELAY_MS = 100
FPS = 10

DAY_S = 86400
TEN_MIN_S = 600
MINUTE_S = 60
PARTY_S = 600

DEFAULT_DWELL_MS = 15000
MIN_DWELL_MS = 5000
MAX_DWELL_MS = 20000

# key -> (label on screen, name in the settings, time zone)
COUNTRIES = {
    "AE": ("AE", "United Arab Emirates", "Asia/Dubai"),
    "AR": ("AR", "Argentina", "America/Argentina/Buenos_Aires"),
    "AT": ("AT", "Austria", "Europe/Vienna"),
    "AU-E": ("AU-E", "Australia (Sydney)", "Australia/Sydney"),
    "AU-W": ("AU-W", "Australia (Perth)", "Australia/Perth"),
    "BR": ("BR", "Brazil (Sao Paulo)", "America/Sao_Paulo"),
    "CA-E": ("CA-E", "Canada (Toronto)", "America/Toronto"),
    "CA-W": ("CA-W", "Canada (Vancouver)", "America/Vancouver"),
    "CH": ("CH", "Switzerland", "Europe/Zurich"),
    "CN": ("CN", "China", "Asia/Shanghai"),
    "CZ": ("CZ", "Czechia", "Europe/Prague"),
    "DE": ("DE", "Germany", "Europe/Berlin"),
    "ES": ("ES", "Spain", "Europe/Madrid"),
    "FI": ("FI", "Finland", "Europe/Helsinki"),
    "FR": ("FR", "France", "Europe/Paris"),
    "GB": ("GB", "United Kingdom", "Europe/London"),
    "GR": ("GR", "Greece", "Europe/Athens"),
    "HK": ("HK", "Hong Kong", "Asia/Hong_Kong"),
    "IE": ("IE", "Ireland", "Europe/Dublin"),
    "IN": ("IN", "India", "Asia/Kolkata"),
    "IT": ("IT", "Italy", "Europe/Rome"),
    "JP": ("JP", "Japan", "Asia/Tokyo"),
    "KR": ("KR", "South Korea", "Asia/Seoul"),
    "MX": ("MX", "Mexico (Mexico City)", "America/Mexico_City"),
    "NL": ("NL", "Netherlands", "Europe/Amsterdam"),
    "NZ": ("NZ", "New Zealand", "Pacific/Auckland"),
    "PH": ("PH", "Philippines", "Asia/Manila"),
    "PL": ("PL", "Poland", "Europe/Warsaw"),
    "PT": ("PT", "Portugal", "Europe/Lisbon"),
    "SE": ("SE", "Sweden", "Europe/Stockholm"),
    "SG": ("SG", "Singapore", "Asia/Singapore"),
    "SK": ("SK", "Slovakia", "Europe/Bratislava"),
    "TH": ("TH", "Thailand", "Asia/Bangkok"),
    "TR": ("TR", "Turkey", "Europe/Istanbul"),
    "TW": ("TW", "Taiwan", "Asia/Taipei"),
    "UA": ("UA", "Ukraine", "Europe/Kyiv"),
    "US-C": ("US-C", "USA (Chicago)", "America/Chicago"),
    "US-E": ("US-E", "USA (New York)", "America/New_York"),
    "US-H": ("US-H", "USA (Honolulu)", "Pacific/Honolulu"),
    "US-M": ("US-M", "USA (Denver)", "America/Denver"),
    "US-W": ("US-W", "USA (Los Angeles)", "America/Los_Angeles"),
    "VN": ("VN", "Vietnam", "Asia/Ho_Chi_Minh"),
}

DEFAULT_COUNTRY_1 = "CZ"
DEFAULT_COUNTRY_2 = "TW"

# The greeting is shown one page at a time: a whole line is wider than the
# screen in tb-8, the only small font with Czech letters.
GREETING = {
    "en": ["Happy", "New Year!"],
    "cs": ["Šťastný", "nový rok!"],
}
PAGE_FRAMES = 12

# Stage colours: (background, main text, accent)
C_DAYS = ("#050A1E", "#DCE8FF", "#7FA8FF")
C_HOURS = ("#04121A", "#E0FFFA", "#35D0BA")
C_TEN = ("#1A0E00", "#FFD27A", "#FFAB00")
C_FUSE = "#7A5524"
C_TRACK = "#1C2A30"
C_DIVIDER = "#3A3A3A"

CLOCK_RING = [
    (2, 0),
    (3, 0),
    (4, 0),
    (1, 1),
    (5, 1),
    (0, 2),
    (6, 2),
    (0, 3),
    (6, 3),
    (0, 4),
    (6, 4),
    (1, 5),
    (5, 5),
    (2, 6),
    (3, 6),
    (4, 6),
]
CLOCK_HANDS = [(0, -1), (1, -1), (1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0), (-1, -1)]

# ---------------------------------------------------------------- helpers

def _hex2(n):
    s = "%X" % n
    return s if len(s) >= 2 else "0" + s

def _rgb(r, g, b):
    return "#" + _hex2(int(r)) + _hex2(int(g)) + _hex2(int(b))

def _mix(c1, c2, t):
    if t <= 0:
        return c1
    if t >= 1:
        return c2
    out = "#"
    for i in (1, 3, 5):
        a = int(c1[i:i + 2], 16)
        b = int(c2[i:i + 2], 16)
        out += _hex2(int(a + (b - a) * t))
    return out

def _hue(h):
    h = h % 360
    seg = h // 60
    t = (h % 60) / 60.0
    if seg == 0:
        return _rgb(255, 255 * t, 0)
    if seg == 1:
        return _rgb(255 * (1 - t), 255, 0)
    if seg == 2:
        return _rgb(0, 255, 255 * t)
    if seg == 3:
        return _rgb(0, 255 * (1 - t), 255)
    if seg == 4:
        return _rgb(255 * t, 0, 255)
    return _rgb(255, 0, 255 * (1 - t))

def _rnd(a, b):
    return ((a * 73856093) ^ (b * 19349663) ^ ((a + b) * 83492791)) % 9973

def _round(x):
    return int(math.floor(x + 0.5))

def _at(widget, x, y):
    return render.Padding(pad = (x, y, 0, 0), child = widget)

def _dot(items, w, h, x, y, color, bw = 1, bh = 1):
    # Adds a box only when it lies fully inside the w x h panel, so the
    # panel's Stack never grows.
    if x < 0 or y < 0 or x + bw > w or y + bh > h:
        return
    items.append(_at(render.Box(width = bw, height = bh, color = color), x, y))

def _centered(child, x, y, w, h):
    return _at(render.Box(width = w, height = h, child = child), x, y)

def _ceil(x):
    n = int(x)
    return n if n == x else n + 1

def _two(n):
    return ("0" if n < 10 else "") + str(n)

def _days_label(days, lang):
    if lang == "cs":
        if days == 1:
            return "DEN"
        if days >= 2 and days <= 4:
            return "DNY"
        return "DNI"
    return "DAY" if days == 1 else "DAYS"

# ---------------------------------------------------------------- stages

def _stage(rem):
    if rem <= 0:
        return "party"
    if rem <= MINUTE_S:
        return "minute"
    if rem <= TEN_MIN_S:
        return "ten"
    if rem < DAY_S:
        return "hours"
    return "days"

def _header(items, panel, w, big, color, with_year = True, inset = 0):
    # Country label; in the full-screen layout also the year we count to.
    if big:
        items.append(_at(render.Text(panel["label"], font = "tom-thumb", color = color), 1 + inset, 1 + inset))
        if with_year:
            year = str(panel["year"])
            items.append(_at(render.Text(year, font = "tom-thumb", color = color), w - 4 * len(year) - inset, 1 + inset))
    else:
        items.append(_at(render.Text(panel["label"], font = "tom-thumb", color = color), 1 + inset, 5))

def _main_box(w, big):
    # (x, y, width, height) of the area for the big number
    if big:
        return (0, 8, w, 20)
    return (17, 1, w - 17, 13)

def _draw_days(items, panel, rem, w, h, f, big, lang):
    bg, fg, accent = C_DAYS
    items.append(render.Box(width = w, height = h, color = bg))

    # twinkling stars
    count = 16 if big else 7
    for i in range(count):
        x = _rnd(i, 3) % w
        y = _rnd(i, 7) % h
        if big and y >= 7 and y <= 28 and x >= 8 and x <= 56:
            continue
        k = (f + _rnd(i, 11)) % 30
        if k < 3:
            color = "#FFFFFF"
        elif k < 7:
            color = "#9FB4E8"
        else:
            color = "#3A4878"
        _dot(items, w, h, x, y, color)

    # a shooting star now and then
    if big:
        k = f % 75
        if k < 8:
            for j in range(3):
                _dot(items, w, h, 44 - k * 3 + j * 3, k - j, _mix("#FFFFFF", bg, j * 0.4))

    days = int(rem // DAY_S)
    hours = int((rem % DAY_S) // 3600)
    _header(items, panel, w, big, accent)
    x, y, bw, bh = _main_box(w, big)
    if big:
        text = render.Row(
            cross_align = "center",
            children = [
                render.Text(str(days), font = "10x20", color = fg),
                render.Box(width = 3, height = 1),
                render.Column(
                    children = [
                        render.Text(_days_label(days, lang), font = "tom-thumb", color = accent),
                        render.Box(width = 1, height = 2),
                        render.Text("%dh" % hours, font = "tom-thumb", color = "#9FB4E8"),
                    ],
                ),
            ],
        )
    else:
        text = render.Text("%dd %dh" % (days, hours), font = "6x13", color = fg)
    items.append(_centered(text, x, y, bw, bh))

def _draw_hours(items, panel, rem, w, h, f, big):
    bg, fg, accent = C_HOURS
    items.append(render.Box(width = w, height = h, color = bg))
    _header(items, panel, w, big, accent)

    minutes = _ceil(rem / 60.0)
    hh = minutes // 60
    mm = minutes % 60
    x, y, bw, bh = _main_box(w, big)
    if big:
        # small clock with a turning hand
        cx = w // 2 - 4
        for p in CLOCK_RING:
            _dot(items, w, h, cx + p[0], p[1], "#1F7F74")
        d = CLOCK_HANDS[(f // 5) % 8]
        _dot(items, w, h, cx + 3, 3, fg)
        _dot(items, w, h, cx + 3 + d[0], 3 + d[1], fg)
        if d[0] == 0 or d[1] == 0:
            _dot(items, w, h, cx + 3 + d[0] * 2, 3 + d[1] * 2, fg)

        unit_pad = (0, 0, 2, 5)
        text = render.Row(
            cross_align = "end",
            children = [
                render.Text(str(hh), font = "10x20", color = fg),
                render.Padding(pad = unit_pad, child = render.Text("h", font = "tb-8", color = accent)),
                render.Text(_two(mm), font = "10x20", color = fg),
                render.Padding(pad = (0, 0, 0, 5), child = render.Text("m", font = "tb-8", color = accent)),
            ],
        )
    else:
        text = render.Text("%dh %sm" % (hh, _two(mm)), font = "6x13", color = fg)
    items.append(_centered(text, x, y, bw, bh))

    # progress through the last day, with a glint running along it
    bar_h = 2 if big else 1
    bar_w = w - 2
    fill = int(bar_w * (DAY_S - rem) / DAY_S)
    fill = max(1, min(bar_w, fill))
    _dot(items, w, h, 1, h - bar_h, C_TRACK, bar_w, bar_h)
    _dot(items, w, h, 1, h - bar_h, accent, fill, bar_h)
    glint = (f * 2) % (fill + 20)
    if glint < fill:
        _dot(items, w, h, 1 + glint, h - bar_h, "#FFFFFF", 1, bar_h)

def _fuse_pos(p, w, h):
    # Clockwise walk around the border, starting in the top-left corner.
    if p < w:
        return (p, 0)
    p -= w
    if p < h - 1:
        return (w - 1, p + 1)
    p -= h - 1
    if p < w - 1:
        return (w - 2 - p, h - 1)
    p -= w - 1
    return (0, max(1, h - 2 - p))

def _draw_ten(items, panel, rem, w, h, f, big):
    bg, fg, accent = C_TEN
    items.append(render.Box(width = w, height = h, color = bg))

    # the fuse: the border burns away clockwise and is gone at one minute
    total = 2 * (w + h) - 4
    burnt = int(total * (TEN_MIN_S - rem) / (TEN_MIN_S - MINUTE_S))
    burnt = max(0, min(total - 1, burnt))
    edges = [w, w + h - 1, 2 * w + h - 2, total]
    if burnt < edges[0]:
        _dot(items, w, h, burnt, 0, C_FUSE, edges[0] - burnt, 1)
    s = max(burnt, edges[0])
    if s < edges[1]:
        _dot(items, w, h, w - 1, s - w + 1, C_FUSE, 1, edges[1] - s)
    s = max(burnt, edges[1])
    if s < edges[2]:
        _dot(items, w, h, 0, h - 1, C_FUSE, edges[2] - s, 1)
    s = max(burnt, edges[2])
    if s < edges[3]:
        _dot(items, w, h, 0, 1, C_FUSE, 1, edges[3] - s)

    sx, sy = _fuse_pos(burnt, w, h)
    spark = ["#FFFFFF", "#FFE066", "#FF8A00"]
    _dot(items, w, h, sx, sy, spark[f % 3])
    for j in range(3):
        dx = _rnd(f, j) % 5 - 2
        dy = _rnd(f, j + 9) % 5 - 2
        _dot(items, w, h, sx + dx, sy + dy, spark[(f + j + 1) % 3])

    _header(items, panel, w, big, accent, inset = 2)

    secs = _ceil(rem)
    sub = secs - rem
    color = _mix("#FFFFFF", fg, sub * 3)
    text = render.Text("%s:%s" % (_two(secs // 60), _two(secs % 60)), font = "10x20" if big else "6x13", color = color)
    x, y, bw, bh = _main_box(w, big)
    items.append(_centered(text, x, y - (1 if big else 0), bw, bh))

def _draw_minute(items, panel, rem, w, h, big):
    secs = _ceil(rem)
    sub = secs - rem
    t = 1 - rem / MINUTE_S
    flash = secs <= 10 and sub < 0.15
    pop = sub < 0.25
    normal = _mix("#FFB040", "#FF3030", t)
    if flash:
        bg = "#FFFFFF"
        fg = "#000000"
    else:
        bg = _mix("#2A1200", "#4A0000", t)
        fg = "#FFFFFF" if pop else normal
    items.append(render.Box(width = w, height = h, color = bg))
    _header(items, panel, w, big, "#000000" if flash else normal, with_year = False)

    if big:
        font = "terminus-32" if pop else "terminus-24"
        items.append(_centered(render.Text(str(secs), font = font, color = fg), 0, 0, w, h))
    else:
        x, y, bw, bh = _main_box(w, big)
        items.append(_centered(render.Text(str(secs), font = "6x13", color = fg), x, y, bw, bh))

    # the minute drains away from both ends
    bar_h = 2 if big else 1
    bar_w = int(w * rem / MINUTE_S)
    if bar_w > 0:
        _dot(items, w, h, (w - bar_w) // 2, h - bar_h, "#000000" if flash else normal, bar_w, bar_h)

def _fireworks(items, w, h, e, count, particles, radius):
    rise = 8
    burst = 18
    for i in range(count):
        period = 32 + i * 5
        t = e + i * 13
        cycle = t // period
        k = t % period
        x0 = 6 + _rnd(cycle, i) % (w - 12)
        peak = 3 + _rnd(cycle, i + 50) % max(1, h // 2 - 3)
        hue = _rnd(cycle, i + 99) % 360
        if k < rise:
            y = h - 1 - (h - 1 - peak) * k // rise
            _dot(items, w, h, x0, y, "#FFF4C0")
            _dot(items, w, h, x0, y + 1, "#7A6A40")
        elif k < rise + burst:
            j = k - rise
            prog = j * 1.0 / burst
            r = radius * (1 - (1 - prog) * (1 - prog))
            drop = j * j * 0.012 * radius / 6.0
            color = _mix(_hue(hue), "#000000", prog * prog)
            if j == 0:
                _dot(items, w, h, x0 - 1, peak, "#FFFFFF", 3, 1)
                _dot(items, w, h, x0, peak - 1, "#FFFFFF", 1, 3)
                continue
            for a in range(particles):
                ang = 2 * math.pi * a / particles
                rr = r if a % 2 == 0 else r * 0.55
                px = _round(x0 + rr * math.cos(ang))
                py = _round(peak + rr * math.sin(ang) + drop)
                _dot(items, w, h, px, py, color if a % 2 == 0 else _mix("#FFFFFF", color, 0.4 + prog * 0.6))

def _party_hue(e, offset):
    # stepped, so that the text is not repainted on every single frame
    return _hue((e // 3) * 27 + offset)

def _year_row(year, font, e):
    return render.Row(
        children = [
            render.Text(year[i], font = font, color = _party_hue(e, i * 40))
            for i in range(len(year))
        ],
    )

def _greeting(lang, e, page):
    pages = GREETING.get(lang, GREETING["en"])
    return render.Text(pages[page % len(pages)], font = "tb-8", color = _party_hue(e, 180))

def _draw_party(items, panel, rem, w, h, big, lang):
    e = int(-rem * FPS)
    items.append(render.Box(width = w, height = h, color = "#000000"))

    # confetti
    for i in range(8 if big else 4):
        x = _rnd(i, 21) % w
        speed = 2 + _rnd(i, 23) % 3
        y = (e * speed // 4 + _rnd(i, 29)) % h
        _dot(items, w, h, x, y, _mix(_hue(_rnd(i, 31) % 360), "#000000", 0.45))

    year = str(panel["year"])
    pages = len(GREETING.get(lang, GREETING["en"]))
    if big:
        _fireworks(items, w, h, e, 3, 12, 9)
        _header(items, panel, w, big, "#FFFFFF", with_year = False)
        items.append(_centered(_year_row(year, "10x20", e), 0, 3, w, 20))
        items.append(_centered(_greeting(lang, e, e // PAGE_FRAMES), 0, 23, w, 8))
    else:
        _fireworks(items, w, h, e, 2, 8, 5)
        _header(items, panel, w, big, "#FFFFFF")
        x, y, bw, bh = _main_box(w, big)

        # the year, then the greeting page by page
        step = (e // PAGE_FRAMES) % (pages + 2)
        if step < 2:
            items.append(_centered(_year_row(year, "6x13", e), x, y, bw, bh))
        else:
            items.append(_centered(_greeting(lang, e, step - 2), x, y, bw, bh))

def _panel(panel, rem, w, h, f, lang):
    big = h >= HEIGHT
    stage = _stage(rem)
    items = []
    if stage == "days":
        _draw_days(items, panel, rem, w, h, f, big, lang)
    elif stage == "hours":
        _draw_hours(items, panel, rem, w, h, f, big)
    elif stage == "ten":
        _draw_ten(items, panel, rem, w, h, f, big)
    elif stage == "minute":
        _draw_minute(items, panel, rem, w, h, big)
    else:
        _draw_party(items, panel, rem, w, h, big, lang)
    return render.Box(width = w, height = h, child = render.Stack(children = items))

# ---------------------------------------------------------------- main

def _now(config):
    fixed = config.get("now")
    if fixed:
        return time.parse_time(fixed)
    return time.now()

def _countdown(key, now):
    # Seconds until the next New Year in the country's time zone; negative
    # while the celebration that follows midnight is still running.
    info = COUNTRIES.get(key, COUNTRIES[DEFAULT_COUNTRY_1])
    label, _, tz = info
    year = now.in_location(tz).year
    since = (now - time.time(year = year, month = 1, day = 1, location = tz)).seconds
    if since < PARTY_S:
        return {"label": label, "year": year, "rem": -since}
    target = time.time(year = year + 1, month = 1, day = 1, location = tz)
    return {"label": label, "year": year + 1, "rem": (target - now).seconds}

def _visible(rem, show_days, final_only):
    if rem <= -PARTY_S:
        return False
    if final_only:
        return rem <= TEN_MIN_S
    if show_days > 0:
        return rem <= show_days * DAY_S
    return True

def _dwell_ms():
    ms = DEFAULT_DWELL_MS
    if hasattr(canvas, "max_duration_ms"):
        ms = canvas.max_duration_ms()
        if ms <= 0:
            ms = DEFAULT_DWELL_MS
    return max(MIN_DWELL_MS, min(MAX_DWELL_MS, ms))

def main(config):
    lang = config.str("language", "en")
    show_days = int(config.str("show_days", "30"))
    final_only = config.bool("final_only", False)
    now = _now(config)

    keys = [config.str("country1", DEFAULT_COUNTRY_1)]
    if config.str("mode", "single") == "dual":
        second = config.str("country2", DEFAULT_COUNTRY_2)
        if second != keys[0]:
            keys.append(second)

    panels = []
    for key in keys:
        panel = _countdown(key, now)
        if _visible(panel["rem"], show_days, final_only):
            panels.append(panel)
    if len(panels) == 0:
        return []

    frames = []
    for f in range(_dwell_ms() // DELAY_MS):
        passed = f * 1.0 / FPS
        if len(panels) == 1:
            frames.append(_panel(panels[0], panels[0]["rem"] - passed, WIDTH, HEIGHT, f, lang))
        else:
            half = HEIGHT // 2 - 1
            frames.append(render.Column(
                children = [
                    _panel(panels[0], panels[0]["rem"] - passed, WIDTH, half, f, lang),
                    render.Box(width = WIDTH, height = 1, color = C_DIVIDER),
                    _panel(panels[1], panels[1]["rem"] - passed, WIDTH, half, f, lang),
                ],
            ))

    return render.Root(
        delay = DELAY_MS,
        show_full_animation = True,
        child = render.Animation(children = frames),
    )

def _country_options():
    options = [
        schema.Option(display = "%s (%s)" % (COUNTRIES[key][1], key), value = key)
        for key in COUNTRIES
    ]
    return sorted(options, key = lambda o: o.display)

def _second_country(mode):
    if mode != "dual":
        return []
    return [
        schema.Dropdown(
            id = "country2",
            name = "Second country",
            desc = "Shown in the lower half of the screen.",
            icon = "earthAsia",
            default = DEFAULT_COUNTRY_2,
            options = _country_options(),
        ),
    ]

def get_schema():
    return schema.Schema(
        version = "1",
        fields = [
            schema.Dropdown(
                id = "mode",
                name = "Countries",
                desc = "One country on the full screen, or two countries split top and bottom.",
                icon = "tableColumns",
                default = "single",
                options = [
                    schema.Option(display = "One country", value = "single"),
                    schema.Option(display = "Two countries", value = "dual"),
                ],
            ),
            schema.Dropdown(
                id = "country1",
                name = "Country",
                desc = "The New Year is counted in this country's local time.",
                icon = "earthEurope",
                default = DEFAULT_COUNTRY_1,
                options = _country_options(),
            ),
            schema.Generated(
                id = "second_country",
                source = "mode",
                handler = _second_country,
            ),
            schema.Dropdown(
                id = "show_days",
                name = "Start showing",
                desc = "How long before the New Year the countdown appears.",
                icon = "calendarDays",
                default = "30",
                options = [
                    schema.Option(display = "7 days before", value = "7"),
                    schema.Option(display = "30 days before", value = "30"),
                    schema.Option(display = "100 days before", value = "100"),
                    schema.Option(display = "All year", value = "0"),
                ],
            ),
            schema.Toggle(
                id = "final_only",
                name = "Final minutes only",
                desc = "Show only the last ten minutes and the celebration. Meant for a second copy of the app with Autopin switched on.",
                icon = "bolt",
                default = False,
            ),
            schema.Dropdown(
                id = "language",
                name = "Language",
                desc = "Language of the labels.",
                icon = "language",
                default = "en",
                options = [
                    schema.Option(display = "English", value = "en"),
                    schema.Option(display = "Čeština", value = "cs"),
                ],
            ),
        ],
    )
