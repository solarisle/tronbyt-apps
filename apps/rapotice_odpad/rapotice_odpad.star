"""
Applet: Rapotice Odpad
Summary: Rapotice bin day reminder
Description: Reminds you to put the bin out for the municipal waste (Komunální odpad) collection in Rapotice. A truck drives closer and the colours turn red as the collection time approaches.
Author: Tronbyt
"""

load("http.star", "http")
load("math.star", "math")
load("render.star", "canvas", "render")
load("schema.star", "schema")
load("time.star", "time")

CALENDAR_URL = "https://www.rapotice.cz/obcan/komunalni-sluzby/?communal_month=%d&communal_year=%d&communal_waste=3"
WASTE_MARKER = "Komunální odpad"
DATE_MARKER = "data-tip=\"tooltip"
CACHE_TTL = 21600
TZ = "Europe/Prague"

# A known collection day; collections repeat every 14 days. Used to estimate
# dates the municipality has not published yet.
ANCHOR_DATE = "20261222"
PERIOD_DAYS = 14

FRAME_DELAY = 100
LOOP_FRAMES = 60
ENTER_FRAMES = 15
EXIT_FRAMES = 10
LAST_MINUTES = 120

BG_COLOR = "#000000"
LABEL_COLOR = "#8A8A8A"
TEXT_COLOR = "#FFFFFF"
ROAD_COLOR = "#3A3A3A"
SMOKE_COLOR = "#9E9E9E"
CALM_COLOR = "#69C27D"
AMBER_COLOR = "#FFC400"
ORANGE_COLOR = "#FF7A00"
RED_COLOR = "#FF2D2D"

BIN_PALETTE = {"b": "#5A6268", "s": "#8A949B", "o": "#CFD8DC"}
TRUCK_PALETTE = {
    "g": "#2E9E4F",
    "G": "#1B6B33",
    "c": "#FF8F00",
    "w": "#B3E5FC",
    "y": "#FFF176",
    "d": "#455A64",
    "o": "#CFD8DC",
    "k": "#37474F",
}

BIN_LID = [
    "..lllllll..",
    "lllllllllll",
]
BIN_BODY = [
    ".bbbbbbbbb.",
    ".bbbbbbbbb.",
    ".bsbbbbbsb.",
    ".bsbbbbbsb.",
    ".bsbbbbbsb.",
    "..bsbbbsb..",
    "..bbbbbbb..",
    "..bbbbbbb..",
    "..o.....o..",
]
TRUCK_TOP = [
    ".....ggggggggggg",
    ".ccc.gGgggGgggGg",
    "cwwc.gGgggGgggGg",
    "cwwc.gGgggGgggGg",
    "yccc.ggggggggggg",
    "ccccdddddddddddd",
]
TRUCK_WHEELS = [
    [".ok.......ok.ok.", ".ko.......ko.ko."],
    [".ko.......ko.ko.", ".ok.......ok.ok."],
]
BANG = ["###", "###", "###", "###", "###", "###", "...", "###", "###"]

BIN_W = 11
TRUCK_W = 16
TEXT_X = 14

WEEKDAYS = {
    "cs": {"Mon": "PO", "Tue": "ÚT", "Wed": "ST", "Thu": "ČT", "Fri": "PÁ", "Sat": "SO", "Sun": "NE"},
    "en": {"Mon": "MO", "Tue": "TU", "Wed": "WE", "Thu": "TH", "Fri": "FR", "Sat": "SA", "Sun": "SU"},
}

TEXTS = {
    "cs": {
        "title": "Popelnice",
        "estimate": "Odhad",
        "today": "dnes",
        "tomorrow": "zítra",
        "in": "za",
    },
    "en": {
        "title": "Bin day",
        "estimate": "Estimate",
        "today": "today",
        "tomorrow": "tmrw",
        "in": "in",
    },
}

def _hex2(n):
    s = "%X" % n
    return s if len(s) >= 2 else "0" + s

def _mix(c1, c2, t):
    out = "#"
    for k in (1, 3, 5):
        a = int(c1[k:k + 2], 16)
        b = int(c2[k:k + 2], 16)
        out += _hex2(int(a + (b - a) * t))
    return out

def _pulse(i, period):
    return (1 - math.cos(2 * math.pi * i / period)) / 2

def _two(n):
    return ("0" if n < 10 else "") + str(n)

def _int(value, default):
    value = value.strip()
    return int(value) if value.isdigit() else default

def _deadline(date, hour, extra_days = 0):
    # Go normalises an out-of-range day, so "day + 14" rolls into the next month
    return time.time(
        year = int(date[0:4]),
        month = int(date[4:6]),
        day = int(date[6:8]) + extra_days,
        hour = hour,
        location = TZ,
    )

def _parse_dates(body):
    # Every calendar event carries data-tip="tooltipYYYYMMDD" inside its <td>
    dates = []
    for part in body.split(DATE_MARKER)[1:]:
        date = part[:8]
        if date.isdigit() and WASTE_MARKER in part.split("</td>")[0] and date not in dates:
            dates.append(date)
    return dates

def _fetch_dates(year, month):
    res = http.get(
        CALENDAR_URL % (month, year),
        ttl_seconds = CACHE_TTL,
        headers = {"User-Agent": "Tronbyt rapotice_odpad"},
    )
    if res.status_code != 200:
        print("rapotice_odpad: HTTP %d for %d/%d" % (res.status_code, month, year))
        return []
    dates = _parse_dates(res.body())
    if not dates:
        print("rapotice_odpad: no collection days found for %d/%d" % (month, year))
    return dates

def _next_collection(now, hour, extrapolate):
    """Returns (deadline, estimated) of the next collection, or (None, False)."""
    dates = _fetch_dates(now.year, now.month)
    for date in sorted(dates):
        if _deadline(date, hour) > now:
            return _deadline(date, hour), False

    following = time.time(year = now.year, month = now.month + 1, day = 1, location = TZ)
    dates = dates + _fetch_dates(following.year, following.month)
    for date in sorted(dates):
        if _deadline(date, hour) > now:
            return _deadline(date, hour), False

    if not extrapolate:
        return None, False
    base = sorted(dates)[-1] if dates else ANCHOR_DATE
    for i in range(60):
        candidate = _deadline(base, hour, i * PERIOD_DAYS)
        if candidate > now:
            return candidate, True
    return None, False

def _days_between(now, deadline):
    a = time.time(year = now.year, month = now.month, day = now.day, hour = 12, location = TZ)
    b = time.time(year = deadline.year, month = deadline.month, day = deadline.day, hour = 12, location = TZ)
    return int((b - a).hours / 24 + 0.5)

def _sprite(rows, scale, palette):
    out = []
    for row in rows:
        cells = []
        chars = row.elems()
        start = 0
        for x in range(1, len(chars) + 1):
            if x < len(chars) and chars[x] == chars[start]:
                continue
            color = palette.get(chars[start])
            width = (x - start) * scale
            cells.append(render.Box(width = width, height = scale, color = color) if color else render.Box(width = width, height = scale))
            start = x
        out.append(render.Row(children = cells))
    return render.Column(children = out)

def _at(x, y, scale, child):
    return render.Padding(pad = (x * scale, y * scale, 0, 0), child = child)

def _urgency_color(u):
    if u < 0.5:
        return _mix(AMBER_COLOR, ORANGE_COLOR, u * 2)
    return _mix(ORANGE_COLOR, RED_COLOR, (u - 0.5) * 2)

def _blink_period(u, last):
    if last:
        return 4
    if u < 0.33:
        return 20
    if u < 0.66:
        return 10
    return 6

def _countdown(minutes, lang):
    if minutes < 60:
        return "%d min" % max(minutes, 0)
    prefix = TEXTS[lang]["in"] + " "
    if minutes < LAST_MINUTES:
        return prefix + "%d:%s" % (minutes // 60, _two(minutes % 60))
    return prefix + "%d h" % (minutes // 60)

def _days_text(days, lang):
    texts = TEXTS[lang]
    if days <= 0:
        return texts["today"]
    if days == 1:
        return texts["tomorrow"]
    if lang == "cs":
        return "za %d %s" % (days, "dny" if days < 5 else "dní")
    return "in %d days" % days

def _day_label(now, deadline, lang):
    days = _days_between(now, deadline)
    if days <= 1:
        return _days_text(days, lang).upper()
    return WEEKDAYS[lang][deadline.format("Mon")]

def _render(now, deadline, estimated, intense, intense_hours, lang):
    width, height = canvas.size()
    scale = 2 if canvas.is2x() else 1
    small_font = "terminus-16" if scale == 2 else "tb-8"
    big_font = "terminus-24" if scale == 2 else "6x13"

    minutes = int((deadline - now).minutes)
    days = _days_between(now, deadline)
    last = intense and minutes <= LAST_MINUTES
    u = 0.0
    if intense:
        u = min(max(1 - minutes * 1.0 / (intense_hours * 60), 0.0), 1.0)
        accent = _urgency_color(u)
    elif days <= 0:
        accent = RED_COLOR
    elif days == 1:
        accent = AMBER_COLOR
    else:
        accent = CALM_COLOR
    period = _blink_period(u, last)

    texts = TEXTS[lang]
    date_text = "%s %d.%d" % (WEEKDAYS[lang][deadline.format("Mon")], deadline.day, deadline.month)
    if intense:
        line_a = "%s%s %d:%s" % ("~" if estimated else "", _day_label(now, deadline, lang), deadline.hour, _two(deadline.minute))
        line_a_color = TEXT_COLOR
        line_b = _countdown(minutes, lang)
    else:
        line_a = texts["estimate"] if estimated else texts["title"]
        line_a_color = LABEL_COLOR
        line_b = date_text
    line_b_color = _mix(BG_COLOR, accent, 0.55) if estimated and not intense else accent

    bin_body = _sprite(BIN_BODY, scale, BIN_PALETTE)
    bin_lid = _sprite(BIN_LID, scale, {"l": accent})
    bang = _sprite(BANG, scale, {"#": accent})
    truck_top = _sprite(TRUCK_TOP, scale, TRUCK_PALETTE)
    truck_wheels = [_sprite(rows, scale, TRUCK_PALETTE) for rows in TRUCK_WHEELS]
    label_a = render.Text(line_a, font = small_font, color = line_a_color)
    label_b = render.Text(line_b, font = big_font, color = line_b_color)
    lane_text = render.Text(_days_text(days, lang), font = small_font, color = accent)
    road = render.Box(width = width, height = scale, color = ROAD_COLOR)
    chassis = render.Box(width = (TRUCK_W - 4) * scale, height = scale, color = TRUCK_PALETTE["d"])
    smoke = render.Box(width = scale, height = scale, color = SMOKE_COLOR)
    smoke_dim = render.Box(width = scale, height = scale, color = _mix(BG_COLOR, SMOKE_COLOR, 0.5))

    # the truck stops closer to the bin as the collection time approaches
    truck_stop = TEXT_X + int((1 - u) * (64 - TRUCK_W - TEXT_X))

    frames = []
    for i in range(LOOP_FRAMES):
        on = (i % period) < period // 2
        if last:
            bg = _mix(BG_COLOR, accent, 0.10 + 0.25 * _pulse(i, 10))
        elif intense:
            bg = _mix(BG_COLOR, accent, 0.06 + 0.08 * u)
        else:
            bg = _mix(BG_COLOR, accent, 0.05)

        shake = 0
        if intense:
            lift = (2 if last else 1) if on else 0
            if last:
                shake = (i % 4) // 2 * 2 - 1
        else:
            lift = 1 if i < 6 else 0

        layers = [
            render.Box(width = width, height = height, color = bg),
            _at(0, 31, scale, road),
            _at(1 + shake, 22, scale, bin_body),
            _at(1 + shake, 20 - lift, scale, bin_lid),
            _at(TEXT_X, 0, scale, label_a),
        ]
        if intense and on:
            layers.append(_at(5, 4, scale, bang))
        if not last or on:
            layers.append(_at(TEXT_X, 8, scale, label_b))

        if intense:
            bob = 0
            if i < ENTER_FRAMES:
                # drives in from the right, slowing down
                t = 1 - i * 1.0 / ENTER_FRAMES
                truck_x = truck_stop + int((64 - truck_stop) * t * t)
                wheels = truck_wheels[i % 2]
            elif i >= LOOP_FRAMES - EXIT_FRAMES:
                # reverses out so the loop restarts without a jump
                t = (i - (LOOP_FRAMES - EXIT_FRAMES) + 1) * 1.0 / EXIT_FRAMES
                truck_x = truck_stop + int((64 - truck_stop) * t * t)
                wheels = truck_wheels[i % 2]
            else:
                # idling: the body bounces on its wheels and the exhaust puffs
                truck_x = truck_stop
                wheels = truck_wheels[0]
                bob = (i // 3) % 2
                puff = (i // 3) % 4
                if puff == 1:
                    layers.append(_at(truck_x + 4, 22, scale, smoke))
                elif puff == 2:
                    layers.append(_at(truck_x + 5, 21, scale, smoke))
                elif puff == 3:
                    layers.append(_at(truck_x + 4, 20, scale, smoke_dim))
            layers.append(_at(truck_x + 4, 28, scale, chassis))
            layers.append(_at(truck_x, 23 - bob, scale, truck_top))
            layers.append(_at(truck_x, 29, scale, wheels))
        else:
            layers.append(_at(TEXT_X, 23, scale, lane_text))

        frames.append(render.Stack(children = layers))

    return render.Root(
        delay = FRAME_DELAY,
        show_full_animation = True,
        child = render.Animation(children = frames),
    )

def main(config):
    lang = config.str("language", "cs")
    if lang not in TEXTS:
        lang = "cs"
    days_before = _int(config.str("days_before", "3"), 3)
    intense_hours = _int(config.str("intense_hours", "12"), 12)
    pickup_hour = _int(config.str("pickup_hour", "6"), 6)
    mode = config.str("mode", "both")
    extrapolate = config.bool("extrapolate", True)

    # "now=2026-12-21T20:00:00+01:00" on the pixlet command line pins the clock for testing
    now = time.now().in_location(TZ)
    pinned = config.get("now")
    if pinned:
        now = time.parse_time(pinned).in_location(TZ)

    deadline, estimated = _next_collection(now, pickup_hour, extrapolate)
    if deadline == None:
        return []

    minutes = (deadline - now).minutes
    intense = intense_hours > 0 and minutes <= intense_hours * 60
    if not intense:
        if mode == "intense_only":
            return []
        if days_before > 0 and _days_between(now, deadline) > days_before:
            return []

    return _render(now, deadline, estimated, intense, intense_hours, lang)

def get_schema():
    return schema.Schema(
        version = "1",
        fields = [
            schema.Dropdown(
                id = "days_before",
                name = "Remind days before",
                desc = "How many days before the collection the app starts to show.",
                icon = "calendarDays",
                default = "3",
                options = [schema.Option(display = "Always show", value = "0")] +
                          [schema.Option(display = "%d day%s" % (n, "" if n == 1 else "s"), value = str(n)) for n in range(1, 8)],
            ),
            schema.Dropdown(
                id = "intense_hours",
                name = "Urgent reminder",
                desc = "Hours before the collection time when the urgent animation starts.",
                icon = "bell",
                default = "12",
                options = [schema.Option(display = "Off", value = "0")] +
                          [schema.Option(display = "%d hours" % n, value = str(n)) for n in (3, 6, 12, 18, 24)],
            ),
            schema.Dropdown(
                id = "pickup_hour",
                name = "Collection time",
                desc = "When the truck comes. The countdown ends and the app hides at this time.",
                icon = "clock",
                default = "6",
                options = [schema.Option(display = "%d:00" % n, value = str(n)) for n in range(4, 15)],
            ),
            schema.Dropdown(
                id = "mode",
                name = "Show",
                desc = "Use 'Urgent only' on a second copy of the app with Autopin turned on, so it takes over the display.",
                icon = "eye",
                default = "both",
                options = [
                    schema.Option(display = "Days before + urgent", value = "both"),
                    schema.Option(display = "Urgent only", value = "intense_only"),
                ],
            ),
            schema.Dropdown(
                id = "language",
                name = "Language",
                desc = "Display language.",
                icon = "language",
                default = "cs",
                options = [
                    schema.Option(display = "Čeština", value = "cs"),
                    schema.Option(display = "English", value = "en"),
                ],
            ),
            schema.Toggle(
                id = "extrapolate",
                name = "Estimate missing dates",
                desc = "When the municipality has not published the next date yet, assume every 14 days.",
                icon = "wandMagicSparkles",
                default = True,
            ),
        ],
    )
