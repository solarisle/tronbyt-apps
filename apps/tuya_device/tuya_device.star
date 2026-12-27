"""
Applet: TuyaDevice
Summary: Display Tuya device temperature
Description: Shows temperature and humidity of a Tuya / Smart Life device, read from the Smart Life Web console with your browser session cookie.
Author: ponbee
"""

load("cache.star", "cache")
load("encoding/json.star", "json")
load("hash.star", "hash")
load("http.star", "http")
load("render.star", "render")
load("schema.star", "schema")

DEFAULT_HOST = "sg.device.tuya.ai"
DEVICE_APP_ID = "2031674148454924334"  # "Device management" micro app of Smart Life Web
DEVICE_TTL = 300
INFO_TTL = 3600
HOME_TTL = 86400

# Smart Life Web uses double-submit CSRF protection (csurf): the token is
# derived from the "_csrf" cookie, so we pick our own cookie value and compute
# the matching token instead of scraping it from a 500 KB page.
CSRF_SECRET = "tronbytTuyaDevice0000000"
CSRF_SALT = "tronbyt0"
B64URL = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"

LOGIN_EXPIRED = "expired"

# Known Tuya DP codes that carry temperature values
TEMP_CODES = ["temp_current", "va_temperature", "temp", "temperature", "cur_temperature"]
HUMIDITY_CODES = ["va_humidity", "humidity", "cur_humidity", "humid", "humidity_value"]

def hex_to_b64url(hx):
    # hex digest -> unpadded base64url
    out = ""
    n = 0
    nbits = 0
    for i in range(len(hx)):
        n = n * 16 + int(hx[i], 16)
        nbits += 4
        if nbits >= 6:
            nbits -= 6
            out += B64URL[(n >> nbits) & 63]
            n = n & ((1 << nbits) - 1)
    if nbits > 0:
        out += B64URL[(n << (6 - nbits)) & 63]
    return out

def csrf_token():
    return CSRF_SALT + "-" + hex_to_b64url(hash.sha1(CSRF_SALT + "-" + CSRF_SECRET))

def parse_session(raw):
    # Accepts the bare connect.sid value, "connect.sid=...", or a whole
    # "Cookie: a=b; connect.sid=...; ..." line copied from the browser.
    raw = raw.strip()
    marker = "connect.sid="
    idx = raw.find(marker)
    if idx >= 0:
        raw = raw[idx + len(marker):]
        end = raw.find(";")
        if end >= 0:
            raw = raw[:end]
    return raw.strip()

def clean_host(raw):
    host = raw.strip().removeprefix("https://").removeprefix("http://")
    slash = host.find("/")
    if slash >= 0:
        host = host[:slash]
    return host or DEFAULT_HOST

def web_headers(host, sid, home_id = ""):
    base = "https://" + host
    headers = {
        "Accept": "application/json",
        "Content-Type": "application/json",
        "Cookie": "connect.sid=" + sid + "; _csrf=" + CSRF_SECRET,
        "x-csrf-token": csrf_token(),
        "micro-app-id": DEVICE_APP_ID,
        "Origin": base,
        "Referer": base + "/",
    }
    if home_id:
        headers["project-id"] = home_id
    return headers

def web_result(resp):
    # Returns (result, error). A dead session answers 401 with code 1010.
    if resp.status_code == 401:
        return None, LOGIN_EXPIRED
    if resp.status_code != 200:
        return None, "HTTP %d" % resp.status_code
    data = resp.json()
    if not data.get("success", False):
        if data.get("code", 0) == 1010:
            return None, LOGIN_EXPIRED
        return None, "API error"
    return data.get("result", None), None

def get_homes(host, sid):
    cache_key = "tuya_web_homes_" + hash.sha256(host + sid)
    cached = cache.get(cache_key)
    if cached:
        return json.decode(cached), None

    resp = http.get(
        "https://" + host + "/open-api/v2.0/m/sdf/smart-home/projects/sample?search_type=all",
        headers = web_headers(host, sid),
    )
    result, err = web_result(resp)
    if err:
        return None, err

    homes = [str(h.get("home_id", "")) for h in (result or {}).get("homes", []) if h.get("home_id", "")]
    if homes:
        cache.set(cache_key, json.encode(homes), ttl_seconds = HOME_TTL)
    return homes, None

def get_device_properties(host, sid, device_id, homes):
    # Returns ({"home": id, "properties": [...]}, error). The device lives in
    # one of the account's homes; the first home that knows it wins.
    cache_key = "tuya_web_props_" + hash.sha256(host + sid + device_id)
    cached = cache.get(cache_key)
    if cached:
        return json.decode(cached), None

    err = "Device not found"
    for home_id in homes:
        resp = http.post(
            "https://" + host + "/open-api/v2.0/m/sdf/ss/devices/properties",
            headers = web_headers(host, sid, home_id),
            json_body = {"device_ids": [device_id]},
        )
        result, call_err = web_result(resp)
        if call_err == LOGIN_EXPIRED:
            return None, call_err
        if call_err:
            err = call_err
            continue
        props = (result or {}).get(device_id, None)
        if props:
            data = {"home": home_id, "properties": props}
            cache.set(cache_key, json.encode(data), ttl_seconds = DEVICE_TTL)
            return data, None
    return None, err

def get_device_info(host, sid, device_id, home_id):
    # Name and online state; optional, the display falls back without it.
    cache_key = "tuya_web_info_" + hash.sha256(host + sid + device_id)
    cached = cache.get(cache_key)
    if cached:
        return json.decode(cached)

    resp = http.get(
        "https://" + host + "/open-api/v1.0/m/sdf/device/index/" + device_id + "?project_id=" + home_id,
        headers = web_headers(host, sid, home_id),
    )
    result, err = web_result(resp)
    if err or not result:
        return {}

    cache.set(cache_key, json.encode(result), ttl_seconds = INFO_TTL)
    return result

def find_value(properties, codes):
    for prop in properties:
        if prop.get("code", "") in codes:
            val = prop.get("value_object", None)
            if val == None:
                val = prop.get("value", None)
            return val
    return None

def get_temp_celsius(properties):
    val = find_value(properties, TEMP_CODES)
    if val == None:
        return None
    return float(val) / 10.0

def get_humidity(properties):
    val = find_value(properties, HUMIDITY_CODES)
    if val == None:
        return None
    h = float(val)
    if h > 100:
        h = h / 10.0
    return h

def format_temperature(celsius, unit):
    if celsius == None:
        return "N/A"
    if unit == "Fahrenheit":
        f = celsius * 9.0 / 5.0 + 32.0
        return "%s°F" % math_round(f)
    return "%s°C" % math_round(celsius)

def temp_color(celsius):
    if celsius == None:
        return "#AAAAAA"
    if celsius < 10:
        return "#4FC3F7"  # ice blue
    elif celsius < 18:
        return "#81D4FA"  # cool blue
    elif celsius < 26:
        return "#69F0AE"  # comfortable green
    elif celsius < 32:
        return "#FFAB40"  # warm amber
    else:
        return "#FF5252"  # hot red

def math_round(val):
    factor = 10
    rounded = int(val * factor + 0.5) if val >= 0 else -int(-val * factor + 0.5)
    whole = rounded // factor
    frac = abs(rounded) % factor
    return "%d.%d" % (whole, frac)

def error_screen(line1, line2):
    return render.Root(
        child = render.Stack(
            children = [
                render.Box(color = "#0D1B2A"),
                render.Column(
                    children = [
                        render.Box(
                            height = 12,
                            child = render.Row(
                                cross_align = "center",
                                children = [
                                    render.Box(width = 3, height = 12, color = "#FF3C00"),
                                    render.Box(width = 2, height = 12),
                                    render.Text(content = line1, font = "tb-8", color = "#FF5252"),
                                ],
                            ),
                        ),
                        render.Box(height = 1, color = "#FF3C00"),
                        render.Box(
                            height = 19,
                            child = render.Row(
                                expanded = True,
                                main_align = "center",
                                cross_align = "center",
                                children = [
                                    render.WrappedText(content = line2, font = "tb-8", color = "#FFA500", width = 58),
                                ],
                            ),
                        ),
                    ],
                ),
            ],
        ),
    )

def setup_screen(message):
    return render.Root(
        child = render.Stack(
            children = [
                render.Box(color = "#0D1B2A"),
                render.Column(
                    children = [
                        render.Box(
                            height = 12,
                            child = render.Row(
                                cross_align = "center",
                                children = [
                                    render.Box(width = 3, height = 12, color = "#FF6B35"),
                                    render.Box(width = 2, height = 12),
                                    render.Text(content = "Tuya Device", font = "tb-8", color = "#FFFFFF"),
                                ],
                            ),
                        ),
                        render.Box(height = 1, color = "#FF6B35"),
                        render.Box(
                            height = 19,
                            child = render.Row(
                                expanded = True,
                                main_align = "center",
                                cross_align = "center",
                                children = [
                                    render.WrappedText(content = message, font = "tb-8", color = "#888888", width = 58),
                                ],
                            ),
                        ),
                    ],
                ),
            ],
        ),
    )

def failure_screen(err):
    if err == LOGIN_EXPIRED:
        return error_screen("Re-login", "Paste a new cookie")
    return error_screen("Tuya Error", err)

def main(config):
    sid = parse_session(config.str("session", ""))
    device_id = config.str("device_id", "").strip()
    host = clean_host(config.str("host", DEFAULT_HOST))
    unit = config.str("temperature_unit", "Celsius")

    if not sid or not device_id:
        return setup_screen("Set cookie & Device ID")

    homes, err = get_homes(host, sid)
    if err:
        return failure_screen(err)
    if not homes:
        return error_screen("Tuya Error", "No home found")

    device_data, err = get_device_properties(host, sid, device_id, homes)
    if err:
        return failure_screen(err)

    info = get_device_info(host, sid, device_id, device_data["home"])
    device_label = info.get("device_name", "").strip() or "Tuya Device"

    # device_status 1 = online; anything else is shown as offline
    is_online = int(info.get("device_status", 1)) == 1

    properties = device_data["properties"]
    celsius = get_temp_celsius(properties)
    temperature = format_temperature(celsius, unit)
    t_color = temp_color(celsius)
    humidity = get_humidity(properties)
    humidity_str = "%d%%" % int(humidity) if humidity != None else None

    if is_online:
        # Accent bar pulses through orange shades for a "breathing" glow effect
        accent_bar = render.Animation(
            children = [
                render.Box(width = 3, height = 15, color = "#FF6B35"),
                render.Box(width = 3, height = 15, color = "#FF8C00"),
                render.Box(width = 3, height = 15, color = "#FFD700"),
                render.Box(width = 3, height = 15, color = "#FF8C00"),
                render.Box(width = 3, height = 15, color = "#FF6B35"),
                render.Box(width = 3, height = 15, color = "#CC4400"),
                render.Box(width = 3, height = 15, color = "#FF3300"),
                render.Box(width = 3, height = 15, color = "#CC4400"),
            ],
        )
    else:
        # Device offline: steady red block instead of the breathing animation
        accent_bar = render.Box(width = 3, height = 15, color = "#FF2020")

    return render.Root(
        delay = 120,
        child = render.Stack(
            children = [
                render.Box(color = "#0D1B2A"),
                render.Column(
                    children = [
                        # Header: pulsing accent bar + scrolling device name
                        render.Box(
                            height = 15,
                            child = render.Row(
                                cross_align = "center",
                                children = [
                                    accent_bar,
                                    render.Box(width = 2, height = 15),
                                    render.Marquee(
                                        width = 59,
                                        child = render.Text(
                                            content = device_label,
                                            font = "6x13",
                                            color = "#FFFFFF",
                                        ),
                                    ),
                                ],
                            ),
                        ),
                        # Divider
                        render.Box(height = 1, color = "#FF6B35"),
                        # Temperature + Humidity
                        render.Box(
                            height = 16,
                            child = render.Row(
                                expanded = True,
                                main_align = "center",
                                cross_align = "center",
                                children = [
                                    render.Text(
                                        content = temperature,
                                        font = "6x13",
                                        color = t_color,
                                    ),
                                ] + ([
                                    render.Box(width = 4, height = 16),
                                    render.Text(
                                        content = humidity_str,
                                        font = "6x13",
                                        color = "#64B5F6",
                                    ),
                                ] if humidity_str else []),
                            ),
                        ),
                    ],
                ),
            ],
        ),
    )

def get_schema():
    return schema.Schema(
        version = "1",
        fields = [
            schema.Text(
                id = "session",
                name = "Session cookie",
                desc = "Value of the connect.sid cookie from Smart Life Web (or the whole Cookie header)",
                icon = "cookie",
                secret = True,
            ),
            schema.Text(
                id = "device_id",
                name = "Device ID",
                desc = "The Tuya device ID to monitor",
                icon = "microchip",
            ),
            schema.Text(
                id = "host",
                name = "Web console host",
                desc = "Smart Life Web host you log in to",
                icon = "globe",
                default = DEFAULT_HOST,
            ),
            schema.Dropdown(
                id = "temperature_unit",
                name = "Temperature Unit",
                desc = "Display temperature in Celsius or Fahrenheit",
                icon = "thermometer",
                default = "Celsius",
                options = [
                    schema.Option(display = "Celsius", value = "Celsius"),
                    schema.Option(display = "Fahrenheit", value = "Fahrenheit"),
                ],
            ),
        ],
    )
