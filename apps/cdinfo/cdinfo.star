"""
Applet: CD Info
Summary: Czech station train board
Description: Live departures or arrivals of one Czech railway station from České dráhy (cd.cz) with delays, platforms, train type colours and a leave-now hint. To pick a station, find it on cd.cz/stanice and copy the number at the end of its page address.
Author: Tronbyt
"""

load("html.star", "html")
load("http.star", "http")
load("render.star", "canvas", "render")
load("schema.star", "schema")
load("time.star", "time")

BOARD_URL = "https://www.cd.cz/stanice/%s/getopt"
PAGE_URL = "https://www.cd.cz/stanice/%s"
DEFAULT_STATION = "5435855"  # Rapotice
BOARD_TTL = 60
NAME_TTL = 604800

# cd.cz resets connections from the default Go client, so look like a browser
HEADERS = {"User-Agent": "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0 Safari/537.36"}

TZ = "Europe/Prague"
DAY = 1440
FRAME_DELAY = 50
INTRO_FRAMES = 30  # station name, 1.5 s
BOARD_FRAMES = 110  # the two trains, at least 5.5 s
SOON_MINUTES = 15
LATE_MINUTES = 4  # cd.cz paints delays up to 4 min green, longer ones orange

# České dráhy palette, taken from the cd.cz stylesheets
CD_BLUE = "#00A0DC"
CD_NAVY = "#002664"
CD_GREEN = "#84BF00"
CD_ORANGE = "#FF5800"
CD_GREY = "#7A8797"
CD_PALE = "#CFDDE8"
WHITE = "#FFFFFF"
DEEP_NAVY = "#00143A"

DEFAULT_HIDE_HOURS = "2"
LOCAL_TYPES = ("Os", "Sp")

TEXTS = {
    "cs": {"go": "JDI", "none": "Žádné vlaky", "nodata": "ČD bez dat", "station": "Neznámá stanice", "departures": "Odjezdy", "arrivals": "Příjezdy"},
    "en": {"go": "GO", "none": "No trains", "nodata": "No ČD data", "station": "Unknown station", "departures": "Departures", "arrivals": "Arrivals"},
}

TRAIN_A = [
    ".......",
    "######.",
    "#.#.##.",
    "#######",
    ".#..#..",
]
TRAIN_B = [
    "......#",
    "######.",
    "#.#.##.",
    "#######",
    "#..#..#",
]

def _two(n):
    return str(n) if n >= 10 else "0" + str(n)

def _clock_minutes(hhmm):
    # "10:28" → minutes after midnight, None when empty
    if len(hhmm) != 5 or hhmm[2] != ":" or not (hhmm[0:2] + hhmm[3:5]).isdigit():
        return None
    return int(hhmm[0:2]) * 60 + int(hhmm[3:5])

def _wrap(delta):
    # bring a minute difference into −12 h … +12 h (the board crosses midnight)
    if delta < -DAY // 2:
        return delta + DAY
    if delta > DAY // 2:
        return delta - DAY
    return delta

def _station_id(text):
    # accepts "5435855" or a whole page address like https://www.cd.cz/stanice/rapotice/5435855
    text = text.strip().split("?")[0].split("#")[0]
    parts = [p for p in text.split("/") if p]
    if parts and parts[-1].isdigit():
        return parts[-1]
    return None

def _platform(box):
    # "Nást. 3 / kol. 4" or "Platform 3 / Track 4" → "3"
    # the site separates the words with no-break spaces
    words = box.split("/")[0].replace("\u00a0", " ").strip().split(" ")
    return words[-1] if box and words else ""

def _station_name(station_id):
    # the board JSON has no station name; the page title is "Železniční stanice Rapotice | České dráhy"
    res = http.get(PAGE_URL % station_id, headers = HEADERS, ttl_seconds = NAME_TTL)
    if res.status_code != 200:
        return ""
    title = html(res.body()).find("title").first().text().split("|")[0].strip()
    for prefix in ("Železniční stanice ", "Railway station ", "Bahnhof "):
        if title.startswith(prefix):
            return title[len(prefix):].strip()
    return title

def _fetch_board(station_id, departures, language):
    res = http.post(
        BOARD_URL % station_id,
        headers = HEADERS,
        form_body = {
            "language": language,
            "isDeep": "true" if departures else "false",
            "toHistory": "false",
        },
        ttl_seconds = BOARD_TTL,
    )
    if res.status_code != 200:
        return None
    data = res.json()
    if type(data) != "dict" or type(data.get("Trains")) != "list":
        return None
    trains = []
    for t in data["Trains"]:
        scheduled = _clock_minutes(t.get("DT") or "")
        if scheduled == None:
            continue
        trains.append({
            "scheduled": scheduled,
            "delay": max(int(t.get("Delay") or 0), 0),
            # DelayBox is filled ("Včas", "+3 min") only once the train is tracked
            "live": (t.get("DelayBox") or "") != "",
            "type": t.get("Type") or "",
            "place": t.get("Destination") or "",
            "via": t.get("Direction") or "",
            "platform": _platform(t.get("StandAndTrackBox") or ""),
        })
    return trains

def _sprite(rows, scale):
    px = 1 * scale
    out = []
    for y, row in enumerate(rows):
        cells = []
        for c in row.elems():
            # smoke on top, wheels at the bottom
            fill = CD_PALE if y == 0 or y == len(rows) - 1 else WHITE
            cells.append(render.Box(width = px, height = px, color = fill) if c == "#" else render.Box(width = px, height = px))
        out.append(render.Row(children = cells))
    return render.Column(children = out)

def _animated_train(scale, frames):
    half = 5 * scale
    return render.Animation(children = [
        _sprite(TRAIN_A if (i // half) % 2 == 0 else TRAIN_B, scale)
        for i in range(frames)
    ])

def _blink(text, font, color, off_color, frames, scale):
    half = 5 * scale
    return render.Animation(children = [
        render.Text(text, font = font, color = color if (i // half) % 2 == 0 else off_color)
        for i in range(frames)
    ])

def _render_message(msg):
    return render.Root(
        child = render.Box(
            color = CD_NAVY,
            child = render.WrappedText(msg, font = "tb-8", color = WHITE, align = "center"),
        ),
    )

def _intro(station, label, width, height, scale, font):
    # scene 1: station name on ČD blue, board type on a navy strip below
    strip_h = 9 * scale
    frames = INTRO_FRAMES * scale
    return render.Stack(children = [
        render.Column(children = [
            render.Box(
                width = width,
                height = height - strip_h,
                color = CD_BLUE,
                child = render.WrappedText(station, font = font, color = WHITE, align = "center", width = width - 2 * scale),
            ),
            render.Box(
                width = width,
                height = strip_h,
                color = CD_NAVY,
                child = render.Row(
                    cross_align = "center",
                    children = [
                        _animated_train(scale, frames),
                        render.Box(width = 3 * scale, height = 1),
                        render.Text(label, font = font, color = WHITE),
                    ],
                ),
            ),
        ]),
    ])

def _chip(text, width, height, font, bg, color):
    return render.Box(width = width, height = height, color = bg, child = render.Text(text, font = font, color = color))

def _train_block(t, first_go, width, scale, fonts, frames, bg):
    # one train on two lines: time + facts, then where it goes
    text_font, small_font, small_w = fonts
    line_h = 8 * scale
    gap = 2 * scale
    missed = t["leave"] < 0
    shown = (t["scheduled"] + t["delay"]) % DAY
    late = t["delay"] > LATE_MINUTES

    # time colour as on cd.cz: orange = late (real time shown), green = tracked and on time, white = timetable only
    if missed:
        time_color = CD_GREY
    elif late:
        time_color = CD_ORANGE
    elif t["live"]:
        time_color = CD_GREEN
    else:
        time_color = WHITE
    clock = render.Text("%s:%s" % (_two(shown // 60), _two(shown % 60)), font = text_font, color = time_color)

    # facts next to the time, most important first; whatever does not fit is left out
    facts = []
    if t["platform"]:
        facts.append(("platform", len(t["platform"]) * small_w + 3 * scale))
    delay_text = "+%d" % t["delay"]
    delay_w = len(delay_text) * small_w + (3 * scale if late else 0)
    if t["delay"] > 0:
        facts.append(("delay", delay_w))
    if first_go:
        hint = "%s!" % t["go"] if t["leave"] <= 1 else "%s %d" % (t["go"], t["leave"])
        facts.append(("hint", len(hint) * small_w))
    else:
        hint = ""
    if t["type"]:
        facts.append(("type", len(t["type"]) * small_w))
    room = width - 2 * scale - (40 if scale == 2 else 25)
    kept = []
    for name, w in facts:
        if w + gap <= room:
            kept.append(name)
            room -= w + gap

    left = [clock]
    if "type" in kept:
        left.append(render.Box(width = gap, height = 1))
        left.append(render.Text(t["type"], font = small_font, color = CD_GREY if missed else CD_PALE))
    right = []
    if "hint" in kept:
        if t["leave"] <= 1:
            right.append(_blink(hint, small_font, CD_GREEN, bg, frames, scale))
        else:
            right.append(render.Text(hint, font = small_font, color = CD_GREEN))
    if "delay" in kept:
        if not late:
            right.append(render.Text(delay_text, font = small_font, color = CD_GREY if missed else CD_GREEN))
        elif missed:
            right.append(_chip(delay_text, delay_w, line_h, small_font, CD_GREY, WHITE))
        else:
            # a late train flashes: orange chip ↔ full-brightness white chip
            half = 6 * scale
            right.append(render.Animation(children = [
                _chip(delay_text, delay_w, line_h, small_font, CD_ORANGE, WHITE) if (i // half) % 2 == 0 else _chip(delay_text, delay_w, line_h, small_font, WHITE, CD_ORANGE)
                for i in range(frames)
            ]))
    if "platform" in kept:
        right.append(_chip(t["platform"], len(t["platform"]) * small_w + 3 * scale, line_h, small_font, CD_GREY if missed else CD_BLUE, WHITE))
    spaced = []
    for w in right:
        spaced.append(render.Box(width = gap, height = 1))
        spaced.append(w)

    return render.Box(
        width = width,
        height = 2 * line_h,
        color = bg,
        child = render.Padding(
            pad = (1 * scale, 0, 1 * scale, 0),
            child = render.Column(children = [
                render.Box(
                    width = width - 2 * scale,
                    height = line_h,
                    child = render.Row(
                        expanded = True,
                        main_align = "space_between",
                        cross_align = "center",
                        children = [
                            render.Row(cross_align = "center", children = left),
                            render.Row(cross_align = "center", children = spaced),
                        ],
                    ),
                ),
                render.Marquee(
                    width = width - 2 * scale,
                    child = render.Text(t["place"], font = text_font, color = CD_GREY if missed else WHITE),
                ),
            ]),
        ),
    )

def _now_minutes(config):
    # "now=18:55" on the pixlet command line pins the clock for testing
    pinned = _clock_minutes(config.str("now", ""))
    if pinned != None:
        return pinned
    now = time.now().in_location(TZ)
    return now.hour * 60 + now.minute

def main(config):
    scale = 2 if canvas.is2x() else 1
    width, height = canvas.size()
    small_font = "terminus-12" if scale == 2 else "tom-thumb"
    small_w = 6 if scale == 2 else 4
    text_font = "terminus-16" if scale == 2 else "tb-8"

    language = config.str("language", "cs")
    texts = TEXTS.get(language, TEXTS["cs"])
    departures = config.str("mode", "departures") != "arrivals"
    types = config.str("types", "all")
    filters = [f.strip().lower() for f in config.str("direction", "").split(",") if f.strip()]
    walk_str = config.str("walk", "10").strip()
    walk = int(walk_str) if walk_str.isdigit() else 0
    hours_str = config.str("hide_hours", DEFAULT_HIDE_HOURS)
    hide_hours = int(hours_str) if hours_str.isdigit() else int(DEFAULT_HIDE_HOURS)

    station_id = _station_id(config.str("station", DEFAULT_STATION) or DEFAULT_STATION)
    if station_id == None:
        return _render_message(texts["station"])
    trains = _fetch_board(station_id, departures, language)
    if trains == None:
        return _render_message(texts["nodata"])
    station = _station_name(station_id) or station_id

    now_m = _now_minutes(config)
    upcoming = []
    for t in trains:
        if types == "fast" and t["type"] in LOCAL_TYPES:
            continue
        if types == "local" and t["type"] not in LOCAL_TYPES:
            continue
        if filters:
            haystack = (t["place"] + " " + t["via"]).lower()
            if not [f for f in filters if f in haystack]:
                continue
        t["in"] = _wrap(t["scheduled"] - now_m) + t["delay"]
        if t["in"] < 0:
            continue

        # walking time only matters when you want to board
        t["leave"] = t["in"] - walk if departures else 0
        upcoming.append(t)
        if len(upcoming) == 2:
            break

    # nothing in the next few hours → leave the rotation (0 = always show)
    if hide_hours > 0 and (not upcoming or upcoming[0]["in"] > hide_hours * 60):
        return []
    if not upcoming:
        return _render_message(texts["none"])

    fonts = (text_font, small_font, small_w)
    frames = BOARD_FRAMES * scale

    # the leave-now hint goes to the first train you can still catch
    go_index = -1
    if departures:
        for i, t in enumerate(upcoming):
            if t["leave"] >= 0:
                if t["leave"] <= SOON_MINUTES:
                    go_index = i
                break
    blocks = []
    for i, t in enumerate(upcoming):
        t["go"] = texts["go"]
        blocks.append(_train_block(t, i == go_index, width, scale, fonts, frames, CD_NAVY if i == 0 else DEEP_NAVY))

    board = render.Stack(children = [
        render.Box(width = width, height = height, color = DEEP_NAVY),
        render.Column(children = blocks),
        # keeps the scene on screen when no destination needs to scroll
        render.Animation(children = [render.Box(width = 1, height = 1) for _ in range(frames)]),
    ])
    intro = _intro(station, texts["departures" if departures else "arrivals"], width, height, scale, text_font)

    return render.Root(
        delay = FRAME_DELAY // scale,
        show_full_animation = True,
        child = render.Sequence(children = [intro, board]),
    )

def get_schema():
    return schema.Schema(
        version = "1",
        fields = [
            schema.Text(
                id = "station",
                name = "Station number",
                desc = "Open cd.cz/stanice, search for your station and open its page. Paste the page address or just the number at its end, e.g. cd.cz/stanice/rapotice/5435855 → 5435855 (Brno hl.n. = 5433295).",
                icon = "train",
                default = DEFAULT_STATION,
            ),
            schema.Dropdown(
                id = "mode",
                name = "Board",
                desc = "Show departures or arrivals.",
                icon = "rightLeft",
                default = "departures",
                options = [
                    schema.Option(display = "Departures", value = "departures"),
                    schema.Option(display = "Arrivals", value = "arrivals"),
                ],
            ),
            schema.Dropdown(
                id = "types",
                name = "Train types",
                desc = "Which trains to list.",
                icon = "filter",
                default = "all",
                options = [
                    schema.Option(display = "All trains", value = "all"),
                    schema.Option(display = "Fast trains only (R, rj, EC…)", value = "fast"),
                    schema.Option(display = "Local trains only (Os, Sp)", value = "local"),
                ],
            ),
            schema.Text(
                id = "direction",
                name = "Direction filter",
                desc = "Optional words matched against destination and via stations, comma separated (e.g. Brn, Jihlava).",
                icon = "signsPost",
                default = "",
            ),
            schema.Text(
                id = "walk",
                name = "Walking time (min)",
                desc = "Minutes from home to the platform, used for the leave-now hint on the departures board.",
                icon = "personWalking",
                default = "10",
            ),
            schema.Dropdown(
                id = "language",
                name = "Language",
                desc = "Language of the hints and messages.",
                icon = "language",
                default = "cs",
                options = [
                    schema.Option(display = "Čeština", value = "cs"),
                    schema.Option(display = "English", value = "en"),
                ],
            ),
            schema.Dropdown(
                id = "hide_hours",
                name = "Hide when no train within",
                desc = "Skip the app in rotation when the next train is further away than this.",
                icon = "eyeSlash",
                default = DEFAULT_HIDE_HOURS,
                options = [
                    schema.Option(display = "Always show", value = "0"),
                    schema.Option(display = "1 hour", value = "1"),
                    schema.Option(display = "2 hours", value = "2"),
                    schema.Option(display = "3 hours", value = "3"),
                    schema.Option(display = "4 hours", value = "4"),
                    schema.Option(display = "6 hours", value = "6"),
                    schema.Option(display = "12 hours", value = "12"),
                ],
            ),
        ],
    )
