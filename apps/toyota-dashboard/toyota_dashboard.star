"""
Applet: ToyotaDashboard
Summary: Toyota vehicle status display
Description: Shows fuel level, driving range, odometer and door lock status using Toyota Connected Services (EU). Requires a refresh token obtained from the Toyota app OAuth2 login.
Author: ponbee
"""

load("cache.star", "cache")
load("encoding/base64.star", "base64")
load("encoding/json.star", "json")
load("hash.star", "hash")
load("hmac.star", "hmac")
load("http.star", "http")
load("render.star", "render")
load("schema.star", "schema")
load("time.star", "time")

# ── Toyota EU API endpoints ───────────────────────────────────────────────────
TOKEN_URL = "https://b2c-login.toyota-europe.com/oauth2/realms/root/realms/tme/access_token"
VEHICLE_STATUS_URL = "https://ctpa-oneapi.tceu-ctp-prd.toyotaconnectedeurope.io/v1/vehicle/status"
TELEMETRY_URL = "https://ctpa-oneapi.tceu-ctp-prd.toyotaconnectedeurope.io/v3/telemetry"

# Fixed Toyota EU app constants (public, in the official mobile app)
API_KEY = "tTZipv6liF74PwMfk9Ed68AQ0bISswwf3iHQdqcF"

# Since 2026-12-16 the gateway rejects 2.14.0 and requires x-osname
# (same values as pytoyoda 7.0.4).
CLIENT_VERSION = "2.26.1"
CLIENT_OS_NAME = "Android"

# Basic auth = base64("oneapp:oneapp") — baked into the Toyota app
BASIC_AUTH = "Basic b25lYXBwOm9uZWFwcA=="

# ── Cache TTLs ────────────────────────────────────────────────────────────────
# access_token lives 3600 s; refresh 100 s early to avoid edge expiry.
# refresh_token is re-cached with 2× that window so it always outlasts the
# access_token entry — if access_token is gone, refresh_token is still there.
ACCESS_TOKEN_TTL = 3500
REFRESH_TOKEN_TTL = 7776000

# Vehicle data: 5-minute polling cap (Toyota rate-limit guidance)
VEHICLE_STATUS_TTL = 300

# ── Display colours ───────────────────────────────────────────────────────────
BG_COLOR = "#060B18"  # Night sky
ACCENT_COLOR = "#00E5FF"  # Bright cyan
TEXT_COLOR = "#FFFFFF"  # Pure white for values
LABEL_COLOR = "#7AAFD4"  # Light steel blue for labels
DIM_COLOR = "#1A3A55"  # Empty part of the fuel bar
FUEL_HIGH_COLOR = "#00FF88"  # Green  (>= 5/8)
FUEL_MID_COLOR = "#FFD700"  # Gold   (>= 3/8)
FUEL_LOW_COLOR = "#FF4020"  # Red-orange (< 3/8)
WARN_COLOR = "#FF3030"  # Open door / alert banner
UNLOCK_COLOR = "#FFAB00"  # Unlocked door / hazard lights
ROAD_COLOR = "#15151C"
ROAD_EDGE_COLOR = "#5A5A6A"
ROAD_DASH_COLOR = "#C8C8C8"

# ── Doors ─────────────────────────────────────────────────────────────────────
# hood has no lockStatus, only openStatus.
DOOR_KEYS = ["driver", "passenger", "rearLeft", "rearRight", "rearBack", "hood"]
DOOR_NAMES = {
    "driver": "řidič",
    "passenger": "spolujezdec",
    "rearLeft": "zadní L",
    "rearRight": "zadní P",
    "rearBack": "kufr",
    "hood": "kapota",
}

# The side view shows one side of the car, so left/right doors share a zone.
# Zone = (x, y, width, height) relative to the car sprite.
DOOR_ZONE = {
    "driver": "front",
    "passenger": "front",
    "rearLeft": "rear",
    "rearRight": "rear",
    "rearBack": "hatch",
    "hood": "hood",
}
ZONE_RECT = {
    "front": (10, 3, 5, 3),
    "rear": (5, 3, 5, 3),
    "hatch": (1, 3, 3, 3),
    "hood": (15, 3, 4, 2),
}

# ── Scene geometry (64x32) ────────────────────────────────────────────────────
SCENE_FRAMES = 64  # 64 x 80 ms = 5.1 s; every layer loops within it
FRAME_DELAY = 80
GROUND_Y = 26  # first road row; sprites stand on the row above
CAR_X = 2
RANGE_FAR_KM = 600  # range at which the pump sits at the far right
PUMP_NEAR_X = 26
PUMP_FAR_X = 54
ALERT_DELAY = 50  # faster root delay so the detail Marquee fits the dwell time
BLINK_FRAMES = 16  # alert blink cycle (8 on + 8 off)
LABEL_MAX_CHARS = 15  # tom-thumb characters that fit next to the scene

# ── Pixel art ('.' = transparent) ─────────────────────────────────────────────
CAR_BODY = [
    "......bbbbbbbb......",
    ".....bggggbgggb.....",
    "....bgggggbggggb....",
    ".bbbbbbbbbbbbbbbbbb.",
    "tbbbbbbbbdbbbbbbbbbh",
    "tbbbbbbbbbbbbbbbbbbb",
    "bbbkkkkbbbbbbkkkkbbb",
]
CAR_WHEELS = [
    ["..kkwkkk....kkwkkk..", "...kkkk......kkkk..."],
    ["..kkkwkk....kkkwkk..", "...kkkk......kkkk..."],
]
CAR_PALETTE = {
    "b": "#E8F1FF",
    "g": "#2E7FA8",
    "d": "#9FB2C8",
    "k": "#4A4A55",
    "w": "#D0D0D0",
    "t": "#5A1414",  # tail lamp, off
    "h": "#8A93A0",  # headlamp, off
}
TAIL_ON_COLOR = "#FF2020"
TAIL_GLOW_COLOR = "#6A1010"
HEAD_ON_COLOR = "#FFF3B0"

# Headlight beam, relative to the headlamp pixel: (dx, dy, width, colour).
# Brightest next to the lamp, fading and widening towards the road.
BEAM = [
    (1, 0, 3, "#B5A859"),
    (4, 0, 3, "#857B40"),
    (7, 0, 3, "#5C5530"),
    (10, 0, 3, "#3A371F"),
    (2, -1, 3, "#5C5530"),
    (5, -1, 3, "#33301C"),
    (2, 1, 4, "#857B40"),
    (6, 1, 4, "#5C5530"),
    (10, 1, 4, "#33301C"),
    (4, 2, 5, "#5C5530"),
    (9, 2, 6, "#33301C"),
]

PUMP = [
    "pppppp..",
    "pwwwwp..",
    "pwwwwp.k",
    "pppppp.k",
    "ppppppkk",
    "pppppp..",
    "pppppp..",
    "pppppp..",
    "kkkkkkkk",
]

TREE = [
    "..g..",
    ".ggg.",
    "ggggg",
    "ggggg",
    ".ggg.",
    "..t..",
    "..t..",
    "..t..",
]
LAMP = [
    "pppy",
    "p...",
    "p...",
    "p...",
    "p...",
    "p...",
    "p...",
    "p...",
    "p...",
]
BUSH = [
    ".ggg.",
    "ggggg",
    "ggggg",
]
SCENERY_PALETTE = {
    "g": "#1B5E34",
    "t": "#5A3A1A",
    "p": "#55606E",
    "y": "#FFD75A",
}

HILLS = [
    "..........hhhh..................",
    ".......hhhhhhhhh.......hhh......",
    "....hhhhhhhhhhhhhh..hhhhhhhhh...",
    "..hhhhhhhhhhhhhhhhhhhhhhhhhhhhh.",
    "hhhhhhhhhhhhhhhhhhhhhhhhhhhhhhhh",
]
HILLS_PALETTE = {"h": "#0F2038"}

LOCK_CLOSED = [
    ".ccc.",
    "c...c",
    "ccccc",
    "ccccc",
    "ccccc",
]
LOCK_OPEN = [
    ".ccc.",
    "c....",
    "ccccc",
    "ccccc",
    "ccccc",
]

STARS = [(37, 11), (45, 14), (52, 10), (59, 13), (30, 15), (24, 11)]

# ══════════════════════════════════════════════════════════════════════════════
#  JWT helpers
# ══════════════════════════════════════════════════════════════════════════════

def decode_jwt_payload(token):
    """Parse JWT payload without signature verification.

    Toyota tokens are RS256 JWTs.  We only need the claims (not verification),
    so we skip the signature and just base64url-decode the middle segment.

    Returns a dict, or {} on any parse failure.
    """
    parts = token.split(".")
    if len(parts) < 2:
        return {}

    payload_b64 = parts[1]

    # base64url → standard base64 (RFC 4648 §5 ↔ §4)
    payload_b64 = payload_b64.replace("-", "+").replace("_", "/")

    # Restore stripped padding ("=" characters)
    remainder = len(payload_b64) % 4
    if remainder == 2:
        payload_b64 = payload_b64 + "=="
    elif remainder == 3:
        payload_b64 = payload_b64 + "="

    decoded = base64.decode(payload_b64)
    if not decoded:
        return {}
    return json.decode(decoded)

# ══════════════════════════════════════════════════════════════════════════════
#  Token management  (access_token + refresh_token rotation)
# ══════════════════════════════════════════════════════════════════════════════

def _cache_prefix(refresh_token):
    """Stable 20-char cache key derived from the config refresh_token.

    Even after rotation the prefix is unchanged — it is based on the original
    token the user pasted in, which never changes.
    """
    return hash.sha256(refresh_token)[:20]

def _do_refresh(current_refresh_token, prefix):
    """POST to Toyota token endpoint and persist the rotated token pair.

    Returns new access_token string on success, None on failure.
    """
    resp = http.post(
        TOKEN_URL,
        headers = {"Authorization": BASIC_AUTH},
        form_body = {
            "grant_type": "refresh_token",
            "client_id": "oneapp",
            "redirect_uri": "com.toyota.oneapp:/oauth2Callback",
            "code_verifier": "plain",
            "refresh_token": current_refresh_token,
        },
        form_encoding = "application/x-www-form-urlencoded",
    )

    if resp.status_code != 200:
        return None

    data = resp.json()
    new_access = data.get("access_token", "")
    new_refresh = data.get("refresh_token", "")
    expires_in = int(data.get("expires_in", 3600))

    if not new_access or not new_refresh:
        return None

    at_ttl = min(expires_in - 60, ACCESS_TOKEN_TTL)
    cache.set("toyota_at_" + prefix, new_access, ttl_seconds = at_ttl)
    cache.set("toyota_rt_" + prefix, new_refresh, ttl_seconds = REFRESH_TOKEN_TTL)

    return new_access

def get_access_token(config_refresh_token):
    """Return a valid access_token, refreshing if the cached one has expired.

    Flow:
      1. Cache hit → return immediately (no HTTP).
      2. Cache miss → use latest refresh_token (from cache, or config on first
         run) to obtain a fresh access_token + rotated refresh_token.
    """
    prefix = _cache_prefix(config_refresh_token)
    current_rt = cache.get("toyota_rt_" + prefix)
    access_token = cache.get("toyota_at_" + prefix)
    if access_token:
        return access_token
    print("No Access_token")

    #current_rt = cache.get("toyota_rt_" + prefix)
    if not current_rt:
        current_rt = config_refresh_token  # first ever render

    return _do_refresh(current_rt, prefix)

# ══════════════════════════════════════════════════════════════════════════════
#  Vehicle status API
# ══════════════════════════════════════════════════════════════════════════════

def _make_correlation_id(guid):
    """Pseudo-UUID for x-correlationid (hash-based, unique per request)."""
    h = hash.sha256(guid + str(time.now().unix) + str(time.now().nanosecond))
    return h[0:8] + "-" + h[8:12] + "-" + h[12:16] + "-" + h[16:20] + "-" + h[20:32]

def _build_headers(access_token, guid, vin):
    """Common Toyota API headers, shared by /v1/vehicle/status and /v3/telemetry.

    x-client-ref = HMAC-SHA256(CLIENT_VERSION, guid) — as per Toyota app.
    """
    client_ref = hmac.sha256(CLIENT_VERSION, guid)
    correlation_id = _make_correlation_id(guid)

    return {
        "Authorization": "Bearer " + access_token,
        "x-api-key": API_KEY,
        "x-guid": guid,
        "guid": guid,
        "vin": vin,
        "x-brand": "T",
        "x-region": "EU",
        "x-user-region": "EU",
        "x-osname": CLIENT_OS_NAME,
        "x-channel": "ONEAPP",
        "x-appversion": CLIENT_VERSION,
        "x-client-ref": client_ref,
        "x-correlationid": correlation_id,
        "user-agent": "okhttp/4.10.0",
    }

def get_vehicle_status(access_token, guid, vin):
    """Fetch /v1/vehicle/status and cache the 'payload' dict for 5 min.

    Returns the decoded 'payload' dict, or None on failure.
    """
    vs_key = "toyota_vs_" + hash.sha256(vin + guid)[:20]
    cached = cache.get(vs_key)
    if cached:
        return json.decode(cached)

    resp = http.get(VEHICLE_STATUS_URL, headers = _build_headers(access_token, guid, vin))
    print("vehicle/status RESP:")
    print(resp.status_code)
    if resp.status_code != 200:
        return None

    payload = resp.json().get("payload", None)
    if not payload:
        return None

    cache.set(vs_key, json.encode(payload), ttl_seconds = VEHICLE_STATUS_TTL)
    return payload

def get_telemetry(access_token, guid, vin):
    """Fetch /v3/telemetry and cache the 'payload' dict for 5 min.

    Returns the decoded 'payload' dict, or None on failure.
    """
    tel_key = "toyota_tel_" + hash.sha256(vin + guid)[:20]
    cached = cache.get(tel_key)
    if cached:
        return json.decode(cached)

    resp = http.get(TELEMETRY_URL, headers = _build_headers(access_token, guid, vin))
    print("telemetry RESP:")
    print(resp.status_code)
    if resp.status_code != 200:
        return None

    payload = resp.json().get("payload", None)
    if not payload:
        return None

    cache.set(tel_key, json.encode(payload), ttl_seconds = VEHICLE_STATUS_TTL)
    return payload

# ══════════════════════════════════════════════════════════════════════════════
#  Data parsing
# ══════════════════════════════════════════════════════════════════════════════

def parse_telemetry(payload):
    """Extract fuel %, driving range and odometer from the /v3/telemetry payload.

    Returns (fuel_pct, range_km, odo_km) — each may be None if absent.
    """
    fuel_pct = payload.get("fuelLevel", None)
    range_km = payload.get("distanceToEmpty", {}).get("value", None)
    odo_km = payload.get("odometer", {}).get("value", None)
    return (fuel_pct, range_km, odo_km)

def parse_doors(payload):
    """Return (unlocked keys, open keys) for the doors, hatch and hood."""
    doors = payload.get("doors", {})
    unlocked = []
    opened = []

    for key in DOOR_KEYS:
        door = doors.get(key, {})
        if door.get("lockStatus", {}).get("status", "") == "unlocked":
            unlocked.append(key)
        if door.get("openStatus", {}).get("status", "") == "open":
            opened.append(key)

    return (unlocked, opened)

def parse_lights(payload):
    """Return {"head", "tail", "hazard"} booleans from the lights section.

    Lit head or tail lamps are the only hint that the car is switched on.
    """
    section = payload.get("lights", {})
    return {
        name: section.get(name, {}).get("status", "") == "on"
        for name in ["head", "tail", "hazard"]
    }

# ══════════════════════════════════════════════════════════════════════════════
#  Render helpers
# ══════════════════════════════════════════════════════════════════════════════

def _cell(ch, count, palette):
    color = palette.get(ch, None)
    if color:
        return render.Box(width = count, height = 1, color = color)
    return render.Box(width = count, height = 1)

def _sprite(rows, palette):
    """Pixel-art strings -> Column of run-length Rows."""
    lines = []
    for row in rows:
        cells = []
        run = ""
        count = 0
        for ch in row.elems():
            if ch == run:
                count += 1
                continue
            if count:
                cells.append(_cell(run, count, palette))
            run = ch
            count = 1
        if count:
            cells.append(_cell(run, count, palette))
        lines.append(render.Row(children = cells))
    return render.Column(children = lines)

def _at(widget, x, y):
    """Place a widget at (x, y) inside a Stack; x may be negative."""
    return render.Padding(pad = (x, y, 0, 0), child = widget)

def _fuel_color(pct):
    """Same thresholds as the old 8-segment bar."""
    filled = int(pct * 8 / 100)
    if filled >= 5:
        return FUEL_HIGH_COLOR
    if filled >= 3:
        return FUEL_MID_COLOR
    return FUEL_LOW_COLOR

def _fuel_bar(pct, color):
    """Full-width 1px fuel bar."""
    filled = int(64 * pct / 100)
    filled = max(0, min(64, filled))
    return render.Stack(
        children = [
            render.Box(width = 64, height = 1, color = DIM_COLOR),
            render.Box(width = filled, height = 1, color = color) if filled else render.Box(width = 1, height = 1),
        ],
    )

def _car(wheel_frame, lights, highlights = []):
    """Car sprite; highlights = [(zone, color)] painted over the body."""
    palette = dict(CAR_PALETTE)
    if lights["head"]:
        palette["h"] = HEAD_ON_COLOR
    if lights["tail"]:
        palette["t"] = TAIL_ON_COLOR
    layers = [
        render.Column(
            children = [
                _sprite(CAR_BODY, palette),
                _sprite(CAR_WHEELS[wheel_frame], palette),
            ],
        ),
    ]
    for zone, color in highlights:
        x, y, w, h = ZONE_RECT[zone]
        layers.append(_at(render.Box(width = w, height = h, color = color), x, y))
    return render.Stack(children = layers)

def _light_effects(lights, car_x, car_y):
    """Headlight beam and tail-lamp glow, drawn behind the car and the pump."""
    layers = []
    if lights["head"]:
        for dx, dy, w, color in BEAM:
            layers.append(_at(render.Box(width = w, height = 1, color = color), car_x + 19 + dx, car_y + 4 + dy))
    if lights["tail"] and car_x > 0:
        glow = min(2, car_x)
        layers.append(_at(render.Box(width = glow, height = 2, color = TAIL_GLOW_COLOR), car_x - glow, car_y + 4))
    return layers

def _hazards(color):
    """Front and rear indicator pixels, relative to the car sprite."""
    return render.Stack(
        children = [
            _at(render.Box(width = 1, height = 2, color = color), 0, 4),
            _at(render.Box(width = 1, height = 1, color = color), 19, 4),
        ],
    )

def _road(dash_offset):
    return [
        _at(render.Box(width = 64, height = 1, color = ROAD_EDGE_COLOR), 0, GROUND_Y),
        _at(render.Box(width = 64, height = 5, color = ROAD_COLOR), 0, GROUND_Y + 1),
        _at(_dashes(), -dash_offset, GROUND_Y + 3),
    ]

def _dashes():
    cells = []
    for _ in range(10):
        cells.append(render.Box(width = 4, height = 1, color = ROAD_DASH_COLOR))
        cells.append(render.Box(width = 4, height = 1))
    return render.Row(children = cells)

def _stars():
    return [_at(render.Box(width = 1, height = 1, color = "#3A4A66"), x, y) for x, y in STARS]

def _near_strip():
    """Roadside scenery, 64px period, drawn twice so it can wrap."""
    tree = _sprite(TREE, SCENERY_PALETTE)
    lamp = _sprite(LAMP, SCENERY_PALETTE)
    bush = _sprite(BUSH, SCENERY_PALETTE)
    cells = []
    for _ in range(2):
        cells.extend([
            render.Box(width = 6, height = 1),
            tree,
            render.Box(width = 20, height = 1),
            lamp,
            render.Box(width = 14, height = 1),
            bush,
            render.Box(width = 10, height = 1),
        ])
    return render.Row(cross_align = "end", children = cells)

def _hills_strip():
    hills = _sprite(HILLS, HILLS_PALETTE)
    return render.Row(children = [hills, hills, hills])

def _pump_x(range_km):
    if range_km == None:
        return PUMP_FAR_X
    km = max(0, min(RANGE_FAR_KM, int(range_km)))
    return PUMP_NEAR_X + km * (PUMP_FAR_X - PUMP_NEAR_X) // RANGE_FAR_KM

def _pump(color):
    return _sprite(PUMP, {"p": color, "w": "#101820", "k": "#55606E"})

def _fmt_km(value):
    return "%d km" % int(value) if value != None else "-- km"

# ══════════════════════════════════════════════════════════════════════════════
#  Road scene (everything is fine)
# ══════════════════════════════════════════════════════════════════════════════

def render_scene(data, label):
    """Car cruising towards a fuel pump; the pump gets closer as range drops."""
    fuel_pct = data["fuel_pct"]
    range_km = data["range_km"]
    locked = len(data["unlocked"]) == 0
    fuel_safe = fuel_pct if fuel_pct != None else 0
    fuel_color = _fuel_color(fuel_safe) if fuel_pct != None else LABEL_COLOR

    car_y = GROUND_Y - 9
    hills = _hills_strip()
    near = _near_strip()
    pump = _pump(fuel_color)
    pump_x = _pump_x(range_km)
    lights = data["lights"]
    cars = [_car(0, lights), _car(1, lights)]
    light_effects = _light_effects(lights, CAR_X, car_y)
    hazards = _hazards(UNLOCK_COLOR)

    # Sky line: odometer, alternating with the label when one is set.
    odo_text = render.Text(content = _fmt_km(data["odo_km"]), font = "tom-thumb", color = LABEL_COLOR)
    label_text = odo_text
    if label:
        chars = list(label.codepoints())[:LABEL_MAX_CHARS]
        label_text = render.Text(content = "".join(chars), font = "tom-thumb", color = ACCENT_COLOR)

    frames = []
    for f in range(SCENE_FRAMES):
        layers = [render.Box(color = BG_COLOR)]
        layers.extend(_stars())
        layers.append(_at(hills, -((f // 2) % 32), GROUND_Y - 5))
        layers.append(_at(near, -f, GROUND_Y - 9))
        layers.extend(light_effects)
        layers.append(_at(pump, pump_x, GROUND_Y - 9))
        layers.append(_at(cars[(f // 2) % 2], CAR_X, car_y))
        if (not locked or lights["hazard"]) and (f // 4) % 2 == 0:
            layers.append(_at(hazards, CAR_X, car_y))
        layers.extend(_road(f % 8))
        layers.append(_at(odo_text if f < SCENE_FRAMES // 2 else label_text, 1, 10))
        frames.append(render.Stack(children = layers))

    lock_icon = _sprite(
        LOCK_CLOSED if locked else LOCK_OPEN,
        {"c": ACCENT_COLOR if locked else UNLOCK_COLOR},
    )
    range_text = "%dkm" % int(range_km) if range_km != None else "--km"
    fuel_text = "%d%%" % int(fuel_pct) if fuel_pct != None else "?%"

    return render.Root(
        delay = FRAME_DELAY,
        child = render.Stack(
            children = [
                render.Animation(children = frames),
                render.Row(
                    expanded = True,
                    main_align = "space_between",
                    children = [
                        render.Text(content = range_text, font = "tb-8", color = TEXT_COLOR),
                        render.Text(content = fuel_text, font = "tb-8", color = fuel_color),
                    ],
                ),
                _at(lock_icon, 30, 1),
                _at(_fuel_bar(fuel_safe, fuel_color), 0, 8),
            ],
        ),
    )

# ══════════════════════════════════════════════════════════════════════════════
#  Alert screen (unlocked / open / low fuel) — replaces the road scene
# ══════════════════════════════════════════════════════════════════════════════

def find_alerts(data, low_fuel):
    """Return the active alerts, most important first."""
    alerts = []
    if data["opened"]:
        alerts.append("open")
    if data["unlocked"]:
        alerts.append("unlocked")
    if low_fuel > 0 and data["fuel_pct"] != None and data["fuel_pct"] <= low_fuel:
        alerts.append("fuel")
    return alerts

def _door_list(keys):
    return ", ".join([DOOR_NAMES.get(k, k) for k in keys])

def _unlocked_text(keys):
    """Unlocking the car unlocks every door, so keep that common case short."""
    lockable = [k for k in DOOR_KEYS if k != "hood"]
    if len([k for k in lockable if k in keys]) == len(lockable):
        return "Odemčeno celé auto"
    return "Odemčeno: " + _door_list(keys)

def render_alert(data, alerts):
    """Car stopped with hazard lights, red banner and a scrolling detail line."""
    titles = {"open": "OTEVŘENO", "unlocked": "ODEMČENO", "fuel": "MÁLO PALIVA"}
    title = titles[alerts[0]]

    details = []
    if "open" in alerts:
        details.append("Otevřeno: " + _door_list(data["opened"]))
    if "unlocked" in alerts:
        details.append(_unlocked_text(data["unlocked"]))
    if "fuel" in alerts:
        details.append("Palivo %d %%, dojezd %s" % (int(data["fuel_pct"]), _fmt_km(data["range_km"])))

    # Door zones to paint: open (red) wins over unlocked (amber).
    zone_colors = {}
    for key in data["unlocked"]:
        zone = DOOR_ZONE.get(key, "")
        if zone in ZONE_RECT:
            zone_colors[zone] = UNLOCK_COLOR
    for key in data["opened"]:
        zone = DOOR_ZONE.get(key, "")
        if zone in ZONE_RECT:
            zone_colors[zone] = WARN_COLOR
    highlights = zone_colors.items()

    doors_alert = "open" in alerts or "unlocked" in alerts
    car_x = 22 if doors_alert else 14
    car_y = GROUND_Y - 9
    lights = data["lights"]
    car_plain = _car(0, lights)
    car_marked = _car(0, lights, highlights)
    hazards = _hazards(UNLOCK_COLOR)
    pump_on = _pump(FUEL_LOW_COLOR)
    pump_off = _pump("#5A1A10")

    banner = []
    scene = []
    half = BLINK_FRAMES // 2
    for f in range(BLINK_FRAMES):
        on = f < half
        banner.append(
            render.Box(
                width = 64,
                height = 9,
                color = WARN_COLOR if on else "#3A0808",
                child = render.Text(
                    content = title,
                    font = "tb-8",
                    color = "#FFFFFF" if on else WARN_COLOR,
                ),
            ),
        )

        layers = []
        if "fuel" in alerts:
            layers.append(_at(pump_on if on else pump_off, car_x + 22, GROUND_Y - 9))
        layers.append(_at(car_marked if on else car_plain, car_x, car_y))
        if doors_alert and on:
            layers.append(_at(hazards, car_x, car_y))
        scene.append(render.Stack(children = layers))

    static = [render.Box(color = BG_COLOR)]
    static.extend(_stars())
    static.extend(_light_effects(lights, car_x, car_y))
    static.extend(_road(0))

    return render.Root(
        delay = ALERT_DELAY,
        show_full_animation = True,
        child = render.Stack(
            children = static + [
                # Animations are siblings of the Marquee, never its ancestors.
                render.Animation(children = scene),
                render.Animation(children = banner),
                _at(
                    render.Marquee(
                        width = 64,
                        offset_start = 16,
                        child = render.Text(
                            content = "  ·  ".join(details),
                            font = "tb-8",
                            color = TEXT_COLOR,
                        ),
                    ),
                    0,
                    9,
                ),
            ],
        ),
    )

# ══════════════════════════════════════════════════════════════════════════════
#  Error / splash screen
# ══════════════════════════════════════════════════════════════════════════════

def _error_screen(title, msg):
    return render.Root(
        child = render.Stack(
            children = [
                render.Box(color = BG_COLOR),
                render.Column(
                    children = [
                        render.Box(
                            height = 9,
                            child = render.Row(
                                cross_align = "center",
                                children = [
                                    render.Box(width = 2, height = 9, color = ACCENT_COLOR),
                                    render.Box(width = 2, height = 9),
                                    render.Text(content = title, font = "tb-8", color = ACCENT_COLOR),
                                ],
                            ),
                        ),
                        render.Box(height = 1, color = ACCENT_COLOR),
                        render.Box(
                            height = 22,
                            child = render.Row(
                                expanded = True,
                                main_align = "center",
                                cross_align = "center",
                                children = [
                                    render.WrappedText(
                                        content = msg,
                                        font = "tb-8",
                                        color = "#FFA500",
                                        width = 60,
                                    ),
                                ],
                            ),
                        ),
                    ],
                ),
            ],
        ),
    )

# ══════════════════════════════════════════════════════════════════════════════
#  Main
# ══════════════════════════════════════════════════════════════════════════════

def render_dashboard(data, config):
    """Alert screen when something needs attention, otherwise the road scene."""
    if config.bool("alerts", True):
        low_fuel = int(config.str("low_fuel", "15"))
        alerts = find_alerts(data, low_fuel)
        if alerts:
            return render_alert(data, alerts)
    return render_scene(data, config.str("label", ""))

def main(config):
    refresh_token = config.str("refresh_token", "")
    vin = config.str("vin", "")

    if not refresh_token or not vin:
        return _error_screen("Toyota", "Set token & VIN")

    # ── Auth ─────────────────────────────────────────────────────────────────
    access_token = get_access_token(refresh_token)
    if not access_token:
        return _error_screen("Toyota", "Auth failed. Re-login required.")

    # guid = "sub" claim from the access_token JWT payload
    at_payload = decode_jwt_payload(access_token)
    guid = at_payload.get("sub", "")
    if not guid:
        return _error_screen("Toyota", "Cannot read token sub")

    # ── Vehicle data ─────────────────────────────────────────────────────────
    vs_payload = get_vehicle_status(access_token, guid, vin)
    if not vs_payload:
        return _error_screen("Toyota", "No vehicle data")

    tel_payload = get_telemetry(access_token, guid, vin)

    (fuel_pct, range_km, odo_km) = parse_telemetry(tel_payload) if tel_payload else (None, None, None)
    (unlocked, opened) = parse_doors(vs_payload)
    lights = parse_lights(vs_payload)

    return render_dashboard(
        {
            "fuel_pct": fuel_pct,
            "range_km": range_km,
            "odo_km": odo_km,
            "unlocked": unlocked,
            "opened": opened,
            "lights": lights,
        },
        config,
    )

# ══════════════════════════════════════════════════════════════════════════════
#  Schema
# ══════════════════════════════════════════════════════════════════════════════

def get_schema():
    return schema.Schema(
        version = "1",
        fields = [
            schema.Text(
                id = "refresh_token",
                name = "Toyota Refresh Token",
                desc = "Obtain from Toyota app OAuth2 login (see toyota_api_info.py). The app manages rotation automatically.",
                icon = "key",
                secret = True,
            ),
            schema.Text(
                id = "vin",
                name = "Vehicle VIN",
                desc = "Your 17-character vehicle identification number.",
                icon = "car",
            ),
            schema.Text(
                id = "label",
                name = "Display Label",
                desc = "Name shown in the scene, alternating with the odometer (e.g. 'Yaris Cross'). Optional.",
                icon = "tag",
                default = "",
            ),
            schema.Toggle(
                id = "alerts",
                name = "Alert screen",
                desc = "Replace the road scene with a warning when a door is unlocked or open, or fuel is low.",
                icon = "triangleExclamation",
                default = True,
            ),
            schema.Dropdown(
                id = "low_fuel",
                name = "Low fuel alert",
                desc = "Warn when the fuel level is at or below this value.",
                icon = "gasPump",
                default = "15",
                options = [
                    schema.Option(display = "Off", value = "0"),
                    schema.Option(display = "10 %", value = "10"),
                    schema.Option(display = "15 %", value = "15"),
                    schema.Option(display = "20 %", value = "20"),
                    schema.Option(display = "25 %", value = "25"),
                ],
            ),
        ],
    )
