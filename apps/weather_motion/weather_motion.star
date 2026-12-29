"""
Applet: Weather Motion
Summary: Animated weather forecast
Description: Current weather followed by the forecast for the next three days, with animated icons and sliding transitions.
Author: Tronbyt (based on the Weather app by JeffLac, RichardD012, gabe565)
"""

load("encoding/json.star", "json")
load("http.star", "http")
load("i18n.star", "tr")
load("math.star", "math")
load("render.star", "canvas", "render")
load("schema.star", "schema")
load("time.star", "time")

DEFAULT_LOCATION = """
{
	"lat": "40.6781784",
	"lng": "-73.9441579",
	"description": "Brooklyn, NY, USA",
	"locality": "Brooklyn",
	"place_id": "ChIJCSF8lBZEwokRhngABHRcdoI",
	"timezone": "America/New_York"
}
"""

CACHE_TTL = 600

# Animation timing (frames at DELAY_MS each)
DELAY_MS = 50
DEFAULT_DWELL_MS = 15000
MIN_DWELL_MS = 6000
PERIOD = 40  # icon loop length
SLIDE = 12  # frames one element needs to slide in or out
STAGGER = 3  # frames between elements of one scene
NOW_SHARE = 0.42  # part of the loop given to the current weather

HAS_DWELL = hasattr(canvas, "max_duration_ms")

# Layout in 1x pixels (multiplied by the scale)
BIG_ICON = 24
SMALL_ICON = 13
TEXT_X = 28
TEXT_W = 35
DAY_W = 21

KINDS = ["Clear", "Partly_Sun", "Clouds", "Drizzle", "Rain", "Thunderstorm", "Snow", "Mist"]

KIND_LABEL = {
    "Clear": "CLEAR",
    "Partly_Sun": "PARTLY",
    "Clouds": "CLOUDY",
    "Drizzle": "DRIZZLE",
    "Rain": "RAIN",
    "Thunderstorm": "STORM",
    "Snow": "SNOW",
    "Mist": "MIST",
}

KIND_COLOR = {
    "Clear": "#FFD21A",
    "Partly_Sun": "#FFE082",
    "Clouds": "#B0BEC5",
    "Drizzle": "#81D4FA",
    "Rain": "#4FC3F7",
    "Thunderstorm": "#FFEA00",
    "Snow": "#FFFFFF",
    "Mist": "#9EA7AD",
}

# Severity order, used to break ties when a day has several conditions
KIND_RANK = {
    "Clear": 0,
    "Partly_Sun": 1,
    "Clouds": 2,
    "Mist": 3,
    "Drizzle": 4,
    "Rain": 5,
    "Snow": 6,
    "Thunderstorm": 7,
}

OW_KIND = {
    "Clear": "Clear",
    "Clouds": "Clouds",
    "Drizzle": "Drizzle",
    "Rain": "Rain",
    "Squall": "Rain",
    "Thunderstorm": "Thunderstorm",
    "Tornado": "Thunderstorm",
    "Snow": "Snow",
    "Mist": "Mist",
    "Fog": "Mist",
    "Haze": "Mist",
    "Smoke": "Mist",
    "Dust": "Mist",
    "Sand": "Mist",
    "Ash": "Mist",
}

SUN = "#FFD21A"
RAY = "#FFA000"
MOON = "#F2EFC4"
CLOUD_LIGHT = ("#E6EDF3", "#AEB9C4")
CLOUD_BACK = ("#7C8894", "#5E6872")
CLOUD_RAIN = ("#9AA7B4", "#6F7B87")
CLOUD_STORM = ("#5F6975", "#444D57")
CLOUD_FLASH = ("#DDE5EC", "#AEB9C4")
DROP = "#4FC3F7"
FLAKE = "#FFFFFF"
BOLT = "#FFEA00"

def main(config):
    scale = 2 if canvas.is2x() else 1
    loc = json.decode(config.get("location", DEFAULT_LOCATION))
    lat = loc["lat"]
    lng = loc["lng"]
    timezone = loc.get("timezone", time.tz())
    units = config.str("units", "metric")
    now = time.now().in_location(timezone)

    api_v3_key = config.get("api_v3", "")
    api_v2_key = config.get("api_v2", "")
    demo = config.get("demo", "")

    if demo:
        data = demo_data(demo, config.get("demo_night", "") != "", now)
    elif api_v3_key:
        data = fetch_onecall(lat, lng, units, api_v3_key, timezone, now)
    elif api_v2_key:
        data = fetch_forecast25(lat, lng, units, api_v2_key, timezone, now)
    else:
        data = fetch_open_meteo(lat, lng, units, timezone)

    if data == None or len(data["days"]) == 0:
        return error_display("Weather API Error", scale)

    return render_weather(data, scale)

# ---------------------------------------------------------------- data

def ow_kind(weather):
    icon = weather.get("icon", "")
    if icon.startswith(("02", "03")):
        return "Partly_Sun"
    return OW_KIND.get(weather.get("main", ""), "Clouds")

def day_key(t):
    return t.format("2006-01-02")

def fetch_onecall(lat, lng, units, key, timezone, now):
    """OpenWeather One Call API 3.0."""
    url = "https://api.openweathermap.org/data/3.0/onecall?lat=%s&lon=%s&units=%s&exclude=minutely,hourly,alerts&appid=%s" % (lat, lng, units, key)
    rep = http.get(url, ttl_seconds = CACHE_TTL)
    if rep.status_code != 200:
        return None
    body = rep.json()
    current = body.get("current")
    if not current:
        return None

    today = day_key(now)
    weather = current["weather"][0]
    data = {
        "temp": current["temp"],
        "kind": ow_kind(weather),
        "night": weather.get("icon", "").endswith("n"),
        "high": current["temp"],
        "low": current["temp"],
        "days": [],
    }
    for day in body.get("daily", []):
        date = time.from_timestamp(int(day["dt"])).in_location(timezone)
        key = day_key(date)
        if key == today:
            data["high"] = day["temp"]["max"]
            data["low"] = day["temp"]["min"]
        elif key > today and len(data["days"]) < 3:
            data["days"].append({
                "date": date,
                "high": day["temp"]["max"],
                "low": day["temp"]["min"],
                "kind": ow_kind(day["weather"][0]),
            })
    return data

def fetch_forecast25(lat, lng, units, key, timezone, now):
    """OpenWeather 2.5: current weather + 3-hourly forecast grouped by day."""
    query = "lat=%s&lon=%s&units=%s&appid=%s" % (lat, lng, units, key)
    cur = http.get("https://api.openweathermap.org/data/2.5/weather?" + query, ttl_seconds = CACHE_TTL)
    rep = http.get("https://api.openweathermap.org/data/2.5/forecast?" + query, ttl_seconds = CACHE_TTL)
    if cur.status_code != 200 or rep.status_code != 200:
        return None
    current = cur.json()
    weather = current["weather"][0]
    temp = current["main"]["temp"]
    data = {
        "temp": temp,
        "kind": ow_kind(weather),
        "night": weather.get("icon", "").endswith("n"),
        "high": temp,
        "low": temp,
        "days": [],
    }

    today = day_key(now)
    days = {}
    for item in rep.json().get("list", []):
        date = time.from_timestamp(int(item["dt"])).in_location(timezone)
        key = day_key(date)
        t = item["main"]["temp"]
        if key == today:
            data["high"] = max(data["high"], t)
            data["low"] = min(data["low"], t)
            continue
        if key < today:
            continue
        if key not in days:
            days[key] = {"date": date, "high": t, "low": t, "votes": {}, "night_votes": {}}
        day = days[key]
        day["high"] = max(day["high"], t)
        day["low"] = min(day["low"], t)

        # The day's condition is the most common one of its daytime slots
        kind = ow_kind(item["weather"][0])
        votes = day["votes"] if (date.hour >= 8 and date.hour <= 20) else day["night_votes"]
        votes[kind] = votes.get(kind, 0) + 1

    for key in sorted(days.keys())[:3]:
        day = days[key]
        votes = day["votes"] if len(day["votes"]) > 0 else day["night_votes"]
        data["days"].append({
            "date": day["date"],
            "high": day["high"],
            "low": day["low"],
            "kind": top_kind(votes),
        })
    return data

def top_kind(votes):
    best = "Clouds"
    best_score = -1
    for kind, count in votes.items():
        score = count * 10 + KIND_RANK.get(kind, 0)
        if score > best_score:
            best = kind
            best_score = score
    return best

def wmo_kind(code):
    code = int(code)
    if code == 0:
        return "Clear"
    if code <= 2:
        return "Partly_Sun"
    if code == 3:
        return "Clouds"
    if code in (45, 48):
        return "Mist"
    if code >= 51 and code <= 57:
        return "Drizzle"
    if (code >= 71 and code <= 77) or code in (85, 86):
        return "Snow"
    if code >= 95:
        return "Thunderstorm"
    if code >= 61 and code <= 82:
        return "Rain"
    return "Clouds"

def fetch_open_meteo(lat, lng, units, timezone):
    """Open-Meteo (no key needed) - used when no OpenWeather key is set."""
    url = "https://api.open-meteo.com/v1/forecast?latitude=%s&longitude=%s&current=temperature_2m,weather_code,is_day&daily=weather_code,temperature_2m_max,temperature_2m_min&timezone=auto&forecast_days=4" % (lat, lng)
    if units == "imperial":
        url += "&temperature_unit=fahrenheit"
    rep = http.get(url, ttl_seconds = CACHE_TTL)
    if rep.status_code != 200:
        return None
    body = rep.json()
    current = body.get("current")
    daily = body.get("daily")
    if not current or not daily or len(daily.get("time", [])) == 0:
        return None

    data = {
        "temp": current["temperature_2m"],
        "kind": wmo_kind(current["weather_code"]),
        "night": int(current.get("is_day", 1)) == 0,
        "high": daily["temperature_2m_max"][0],
        "low": daily["temperature_2m_min"][0],
        "days": [],
    }
    for i in range(1, min(4, len(daily["time"]))):
        data["days"].append({
            "date": time.parse_time(daily["time"][i], "2006-01-02", timezone),
            "high": daily["temperature_2m_max"][i],
            "low": daily["temperature_2m_min"][i],
            "kind": wmo_kind(daily["weather_code"][i]),
        })
    return data

def demo_data(kind, night, now):
    """Fake data for previews: pixlet render ... demo=Rain [demo_night=1]."""
    if kind not in KINDS:
        kind = "Clear"
    start = KINDS.index(kind)
    days = []
    for i in range(3):
        days.append({
            "date": now + time.parse_duration("%dh" % (24 * (i + 1))),
            "high": 21 - 3 * i,
            "low": 12 - 4 * i,
            "kind": KINDS[(start + 1 + i * 3) % len(KINDS)],
        })
    return {"temp": 18.4, "kind": kind, "night": night, "high": 22, "low": 11, "days": days}

# ---------------------------------------------------------------- icons
#
# Every icon is painted per frame into a dict {y * size + x: colour} and then
# turned into run-length rows of 1 px boxes. `t` runs 0..1 over one PERIOD and
# every motion below is periodic in t, so the loop has no visible seam.

def put(g, s, x, y, w, h, color):
    for yy in range(max(0, y), min(s, y + h)):
        for xx in range(max(0, x), min(s, x + w)):
            g[yy * s + xx] = color

def disc(g, s, cx, cy, r, color):
    rr = r * r
    for y in range(max(0, int(cy - r) - 1), min(s, int(cy + r) + 2)):
        for x in range(max(0, int(cx - r) - 1), min(s, int(cx + r) + 2)):
            dx = x + 0.5 - cx
            dy = y + 0.5 - cy
            if dx * dx + dy * dy <= rr:
                if color == None:
                    g.pop(y * s + x, None)
                else:
                    g[y * s + x] = color

def wave(t, phase = 0.0):
    return math.sin(2 * math.pi * (t + phase))

def frac(v):
    return v - math.floor(v)

def paint_sun(g, s, cx, cy, r, reach, t):
    # Eight rays turn a quarter per loop while odd and even rays breathe in
    # antiphase, which makes the turn seamless.
    dot = max(1, s // 24)
    inner = r + max(1.0, 0.07 * s)
    for k in range(8):
        a = k * math.pi / 4 + t * math.pi / 2
        length = (reach - inner) * (0.55 + 0.45 * wave(t, k * 0.5))
        steps = int(length * 2) + 1
        for i in range(steps):
            d = inner + i * 0.5
            x = int(cx + math.cos(a) * d - dot / 2.0 + 0.5)
            y = int(cy + math.sin(a) * d - dot / 2.0 + 0.5)
            put(g, s, x, y, dot, dot, RAY)
    disc(g, s, cx, cy, r, SUN)

def paint_moon(g, s, cx, cy, r, t, stars):
    if stars:
        dot = max(1, s // 24)
        spots = [(0.14, 0.20), (0.84, 0.30), (0.72, 0.86), (0.20, 0.78), (0.52, 0.08)]
        for k, spot in enumerate(spots):
            level = wave(t, k * 0.23)
            if level > -0.4:
                color = "#FFFFFF" if level > 0.4 else "#6E7A99"
                put(g, s, int(spot[0] * s), int(spot[1] * s), dot, dot, color)
    disc(g, s, cx, cy, r, MOON)
    disc(g, s, cx + 0.5 * r, cy - 0.3 * r, 0.82 * r, None)

def paint_cloud(g, s, ox, oy, w, colors):
    ox = int(math.round(ox))
    oy = int(math.round(oy))
    disc(g, s, ox + 0.22 * w, oy + 0.39 * w, 0.16 * w, colors[0])
    disc(g, s, ox + 0.50 * w, oy + 0.27 * w, 0.26 * w, colors[0])
    disc(g, s, ox + 0.77 * w, oy + 0.37 * w, 0.18 * w, colors[0])
    x0 = ox + int(0.22 * w)
    x1 = ox + int(0.73 * w + 0.5)
    y1 = oy + int(0.55 * w + 0.5)
    put(g, s, x0, oy + int(0.30 * w), x1 - x0, y1 - oy - int(0.30 * w), colors[0])

    # Shaded underside
    edge = max(1, s // 16)
    for y in range(y1 - edge, y1):
        for x in range(max(0, ox), min(s, ox + int(w) + 1)):
            if y >= 0 and y < s and g.get(y * s + x) == colors[0]:
                g[y * s + x] = colors[1]

    # Nothing hangs below the flat base
    for y in range(y1, min(s, y1 + int(0.2 * w) + 2)):
        for x in range(max(0, ox), min(s, ox + int(w) + 1)):
            if y >= 0 and g.get(y * s + x) in colors:
                g.pop(y * s + x)
    return y1

def paint_drops(g, s, y0, count, speed, length, t):
    dot = max(1, s // 24)
    span = s - y0 + length
    for k in range(count):
        base = (0.24 + 0.62 * k / max(1, count - 1)) * s
        y = y0 - length + frac(t * speed + k * 0.618) * span
        for j in range(length):
            yy = int(y) + j
            if yy < y0:
                continue
            xx = int(base - (yy - y0) * 0.3)
            put(g, s, xx, yy, dot, 1, DROP)

def paint_flakes(g, s, y0, count, t):
    dot = max(1, s // 20)
    for k in range(count):
        base = (0.16 + 0.68 * k / max(1, count - 1)) * s
        y = y0 + frac(t + k * 0.382) * (s - y0)
        x = base + wave(t, k * 0.3) * 0.05 * s
        put(g, s, int(x), int(y), dot, dot, FLAKE)

def paint_bolt(g, s):
    points = [(0.56, 0.44), (0.40, 0.72), (0.56, 0.72), (0.40, 1.0)]
    thick = max(1, s // 10)
    for i in range(len(points) - 1):
        ax = points[i][0] * s
        ay = int(points[i][1] * s)
        bx = points[i + 1][0] * s
        by = int(points[i + 1][1] * s)
        if by == ay:
            put(g, s, int(min(ax, bx)), ay - thick // 2, int(abs(bx - ax)) + thick, thick, BOLT)
            continue
        for y in range(ay, by):
            x = ax + (bx - ax) * (y - ay) / (by - ay)
            put(g, s, int(x), y, thick, 1, BOLT)

def paint_mist(g, s, t):
    bands = [(0.16, 0.70, 0.0), (0.33, 0.92, 0.3), (0.50, 0.78, 0.55), (0.67, 0.96, 0.15), (0.84, 0.62, 0.7)]
    h = max(1, s // 12)
    for k, band in enumerate(bands):
        length = int(band[1] * s)
        x = (s - length) / 2.0 + wave(t, band[2]) * 0.10 * s
        color = "#C3CCD2" if k % 2 == 0 else "#7D878E"
        put(g, s, int(math.round(x)), int(band[0] * s), length, h, color)

def paint_icon(kind, night, s, t):
    g = {}
    if kind == "Clear":
        if night:
            paint_moon(g, s, 0.5 * s, 0.5 * s, 0.30 * s, t, True)
        else:
            paint_sun(g, s, 0.5 * s, 0.5 * s, 0.22 * s, 0.48 * s, t)
    elif kind == "Partly_Sun":
        if night:
            paint_moon(g, s, 0.36 * s, 0.32 * s, 0.24 * s, t, False)
        else:
            paint_sun(g, s, 0.36 * s, 0.36 * s, 0.16 * s, 0.36 * s, t)
        paint_cloud(g, s, (0.24 + 0.04 * wave(t)) * s, 0.44 * s, 0.74 * s, CLOUD_LIGHT)
    elif kind == "Clouds":
        paint_cloud(g, s, (0.34 - 0.06 * wave(t)) * s, 0.10 * s, 0.62 * s, CLOUD_BACK)
        paint_cloud(g, s, (0.06 + 0.06 * wave(t)) * s, 0.36 * s, 0.80 * s, CLOUD_LIGHT)
    elif kind == "Mist":
        paint_mist(g, s, t)
    else:
        flash = kind == "Thunderstorm" and (t < 0.08 or (t >= 0.16 and t < 0.22))
        colors = CLOUD_RAIN
        if kind == "Snow" or kind == "Drizzle":
            colors = CLOUD_LIGHT
        elif kind == "Thunderstorm":
            colors = CLOUD_FLASH if flash else CLOUD_STORM
        sway = 0.03 * wave(t) * s
        base = int(0.50 * s) + 1
        if kind == "Snow":
            paint_flakes(g, s, base, 5, t)
        elif kind == "Drizzle":
            paint_drops(g, s, base, 3, 1, max(1, s // 12), t)
        elif kind == "Thunderstorm":
            paint_drops(g, s, base, 3, 2, max(2, s // 8), t)
        else:
            paint_drops(g, s, base, 5, 2, max(2, s // 8), t)
        if flash:
            paint_bolt(g, s)
        paint_cloud(g, s, 0.08 * s + sway, 0.02 * s, 0.84 * s, colors)
    return g

def to_widget(g, s):
    rows = []
    for y in range(s):
        cells = []
        run_color = None
        run = 0
        for x in range(s):
            color = g.get(y * s + x)
            if color == run_color:
                run += 1
                continue
            if run > 0:
                cells.append(cell(run_color, run))
            run_color = color
            run = 1
        cells.append(cell(run_color, run))
        rows.append(render.Row(children = cells))
    return render.Column(children = rows)

def cell(color, width):
    if color == None:
        return render.Box(width = width, height = 1)
    return render.Box(width = width, height = 1, color = color)

def icon_frames(kind, night, s):
    return [to_widget(paint_icon(kind, night, s, i * 1.0 / PERIOD), s) for i in range(PERIOD)]

# ---------------------------------------------------------------- rendering

def round_temp(temp):
    return int(math.round(temp))

def day_abbr(date):
    return tr(date.format("Mon")[:3].upper())

def at(widget, x, y):
    return render.Padding(pad = (x, y, 0, 0), child = widget)

def ease(p):
    p = min(1.0, max(0.0, p))
    return p * p * (3 - 2 * p)

def slide(f, start_in, delay_in, start_out, delay_out, width):
    """Horizontal offset of an element at frame f, or None while it is off screen."""
    a = f - start_in - delay_in
    b = f - start_out - delay_out
    if a <= 0 or b >= SLIDE:
        return None
    if b > 0:
        return -int(width * ease(b * 1.0 / SLIDE) + 0.5)
    if a < SLIDE:
        return int(width * (1 - ease(a * 1.0 / SLIDE)) + 0.5)
    return 0

def frame_count():
    dwell = DEFAULT_DWELL_MS
    if HAS_DWELL:
        dwell = canvas.max_duration_ms()
    if dwell <= 0 or dwell > DEFAULT_DWELL_MS:
        dwell = DEFAULT_DWELL_MS
    return max(MIN_DWELL_MS, dwell) // DELAY_MS

def temp_font(text, scale):
    if scale == 2:
        return "terminus-32" if len(text) <= 4 else "terminus-24"
    return "10x20" if len(text) <= 3 else "6x13"

def render_weather(data, scale):
    width, height = canvas.size()
    small = "tom-thumb" if scale == 1 else "terminus-12"
    line = 6 * scale
    total = frame_count()
    switch = int(total * NOW_SHARE)
    leave = total - SLIDE - 2 * STAGGER

    # Scene 1: current weather
    now_icon = icon_frames(data["kind"], data["night"], BIG_ICON * scale)
    temp_text = "%d°" % round_temp(data["temp"])
    text_w = TEXT_W * scale
    now_text = render.Column(
        children = [
            render.Box(
                width = text_w,
                height = line,
                child = render.Text(tr(KIND_LABEL[data["kind"]]), font = small, color = KIND_COLOR[data["kind"]]),
            ),
            render.Box(
                width = text_w,
                height = 20 * scale,
                child = render.Text(temp_text, font = temp_font(temp_text, scale), color = "#FFFFFF"),
            ),
            render.Box(
                width = text_w,
                height = line,
                child = render.Row(
                    children = [
                        render.Text("%d" % round_temp(data["high"]), font = small, color = "#FFAB40"),
                        render.Text("/", font = small, color = "#5A5A5A"),
                        render.Text("%d" % round_temp(data["low"]), font = small, color = "#4FC3F7"),
                    ],
                ),
            ),
        ],
    )

    # Scene 2: the next three days
    day_w = DAY_W * scale
    col_w = day_w - scale
    icon_cache = {}
    days = []
    for i, day in enumerate(data["days"]):
        if day["kind"] not in icon_cache:
            icon_cache[day["kind"]] = icon_frames(day["kind"], False, SMALL_ICON * scale)
        days.append({
            "icons": icon_cache[day["kind"]],
            "divider": render.Box(width = scale, height = height, color = "#000000" if i == 0 else "#2A2A2A"),
            "name": render.Box(width = col_w, height = line, child = render.Text(day_abbr(day["date"]), font = small, color = "#FFD600")),
            "high": render.Box(width = col_w, height = line, child = render.Text("%d" % round_temp(day["high"]), font = small, color = "#FFFFFF")),
            "low": render.Box(width = col_w, height = line, child = render.Text("%d" % round_temp(day["low"]), font = small, color = "#8A8A8A")),
        })

    frames = []
    for f in range(total):
        layers = [render.Box(width = width, height = height, color = "#000000")]

        dx = slide(f, 0, 0, switch, 0, width)
        if dx != None:
            layers.append(at(now_icon[f % PERIOD], 2 * scale + dx, 4 * scale))
        dx = slide(f, 0, STAGGER, switch, STAGGER, width)
        if dx != None:
            layers.append(at(now_text, TEXT_X * scale + dx, 0))

        for i, day in enumerate(days):
            dx = slide(f, switch, (i + 1) * STAGGER, leave, i * STAGGER, width)
            if dx == None:
                continue

            # Each day's icon runs a third of a loop apart from its neighbour
            icon = day["icons"][(f + i * PERIOD // 3) % PERIOD]
            column = render.Row(
                children = [
                    day["divider"],
                    render.Column(
                        cross_align = "center",
                        children = [
                            day["name"],
                            render.Box(width = col_w, height = 14 * scale, child = icon),
                            day["high"],
                            day["low"],
                        ],
                    ),
                ],
            )
            layers.append(at(column, i * day_w + dx, 0))

        frames.append(render.Stack(children = layers))

    return render.Root(
        delay = DELAY_MS,
        show_full_animation = True,
        child = render.Animation(children = frames),
    )

def error_display(message, scale = 1):
    return render.Root(
        child = render.Box(
            child = render.WrappedText(
                message,
                font = "tb-8" if scale == 1 else "terminus-16",
                color = "#FF5555",
                align = "center",
            ),
        ),
    )

def get_schema():
    units = [
        schema.Option(display = "Celsius", value = "metric"),
        schema.Option(display = "Fahrenheit", value = "imperial"),
    ]

    return schema.Schema(
        version = "1",
        fields = [
            schema.Location(
                id = "location",
                name = "Location",
                desc = "Location for the display of the weather.",
                icon = "locationDot",
            ),
            schema.Dropdown(
                id = "units",
                name = "Units",
                desc = "Display units.",
                default = units[0].value,
                options = units,
                icon = "temperatureHalf",
            ),
            schema.Text(
                id = "api_v3",
                name = "OpenWeather One Call API 3.0 Key (Optional)",
                desc = "One Call API 3.0 key. Requires the 'One Call by Call' subscription (1000 free calls/day).",
                icon = "key",
                secret = True,
            ),
            schema.Text(
                id = "api_v2",
                name = "OpenWeather API 2.5 Key (Optional)",
                desc = "Standard API 2.5 key (free tier). Without any key the app uses Open-Meteo.",
                icon = "key",
                secret = True,
            ),
        ],
    )
