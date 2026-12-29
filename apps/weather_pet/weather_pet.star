"""
Applet: Weather Pet
Summary: Pet that lives your weather
Description: A virtual pet that reacts to the real weather outside: rain, snow, fog and wind fall over its garden, it hides indoors from storms and the night, and a thought bubble warns of changes in the next three hours.
Author: solarisle

Based on Virtual Pets by frame-shift (backgrounds by Franuka, CC BY 4.0;
animals by Elthen, CC BY-NC 4.0). Weather data by Open-Meteo.com.
"""

load("animation.star", "animation")
load("encoding/json.star", "json")
load("http.star", "http")
load("images/butterfly.webp", BUTTERFLY_ASSET = "file")
load("images/cat_idle.gif", CAT_IDLE_ASSET = "file")
load("images/cat_idle_snow.webp", CAT_IDLE_SNOW_ASSET = "file")
load("images/cat_play.gif", CAT_PLAY_ASSET = "file")
load("images/cat_sleep.gif", CAT_SLEEP_ASSET = "file")
load("images/cat_sleep_snow.webp", CAT_SLEEP_SNOW_ASSET = "file")
load("images/cat_walk.gif", CAT_WALK_ASSET = "file")
load("images/cat_walkl.webp", CAT_WALKL_ASSET = "file")
load("images/dog_idle.gif", DOG_IDLE_ASSET = "file")
load("images/dog_idle_snow.webp", DOG_IDLE_SNOW_ASSET = "file")
load("images/dog_play.gif", DOG_PLAY_ASSET = "file")
load("images/dog_sleep.gif", DOG_SLEEP_ASSET = "file")
load("images/dog_sleep_snow.webp", DOG_SLEEP_SNOW_ASSET = "file")
load("images/dog_walk.gif", DOG_WALK_ASSET = "file")
load("images/dog_walkl.webp", DOG_WALKL_ASSET = "file")
load("images/fox_idle.gif", FOX_IDLE_ASSET = "file")
load("images/fox_idle_snow.webp", FOX_IDLE_SNOW_ASSET = "file")
load("images/fox_play.gif", FOX_PLAY_ASSET = "file")
load("images/fox_sleep.gif", FOX_SLEEP_ASSET = "file")
load("images/fox_sleep_snow.webp", FOX_SLEEP_SNOW_ASSET = "file")
load("images/fox_walk.gif", FOX_WALK_ASSET = "file")
load("images/fox_walkl.webp", FOX_WALKL_ASSET = "file")
load("images/ground_autumn_am.png", GROUND_AUTUMN_AM_ASSET = "file")
load("images/ground_autumn_am_long.png", GROUND_AUTUMN_AM_LONG_ASSET = "file")
load("images/ground_autumn_none.png", GROUND_AUTUMN_NONE_ASSET = "file")
load("images/ground_autumn_noon.png", GROUND_AUTUMN_NOON_ASSET = "file")
load("images/ground_autumn_pm.png", GROUND_AUTUMN_PM_ASSET = "file")
load("images/ground_autumn_pm_long.png", GROUND_AUTUMN_PM_LONG_ASSET = "file")
load("images/ground_spring_am.png", GROUND_SPRING_AM_ASSET = "file")
load("images/ground_spring_am_long.png", GROUND_SPRING_AM_LONG_ASSET = "file")
load("images/ground_spring_none.png", GROUND_SPRING_NONE_ASSET = "file")
load("images/ground_spring_noon.png", GROUND_SPRING_NOON_ASSET = "file")
load("images/ground_spring_pm.png", GROUND_SPRING_PM_ASSET = "file")
load("images/ground_spring_pm_long.png", GROUND_SPRING_PM_LONG_ASSET = "file")
load("images/ground_summer_am.png", GROUND_SUMMER_AM_ASSET = "file")
load("images/ground_summer_am_long.png", GROUND_SUMMER_AM_LONG_ASSET = "file")
load("images/ground_summer_none.png", GROUND_SUMMER_NONE_ASSET = "file")
load("images/ground_summer_noon.png", GROUND_SUMMER_NOON_ASSET = "file")
load("images/ground_summer_pm.png", GROUND_SUMMER_PM_ASSET = "file")
load("images/ground_summer_pm_long.png", GROUND_SUMMER_PM_LONG_ASSET = "file")
load("images/ground_winter_am.png", GROUND_WINTER_AM_ASSET = "file")
load("images/ground_winter_am_long.png", GROUND_WINTER_AM_LONG_ASSET = "file")
load("images/ground_winter_none.png", GROUND_WINTER_NONE_ASSET = "file")
load("images/ground_winter_noon.png", GROUND_WINTER_NOON_ASSET = "file")
load("images/ground_winter_pm.png", GROUND_WINTER_PM_ASSET = "file")
load("images/ground_winter_pm_long.png", GROUND_WINTER_PM_LONG_ASSET = "file")
load("images/hedgehog_idle.gif", HEDGEHOG_IDLE_ASSET = "file")
load("images/hedgehog_idle_snow.webp", HEDGEHOG_IDLE_SNOW_ASSET = "file")
load("images/hedgehog_play.gif", HEDGEHOG_PLAY_ASSET = "file")
load("images/hedgehog_sleep.gif", HEDGEHOG_SLEEP_ASSET = "file")
load("images/hedgehog_sleep_snow.webp", HEDGEHOG_SLEEP_SNOW_ASSET = "file")
load("images/hedgehog_walk.gif", HEDGEHOG_WALK_ASSET = "file")
load("images/hedgehog_walkl.webp", HEDGEHOG_WALKL_ASSET = "file")
load("images/inside_22e413c6.png", INSIDE_ASSET = "file")
load("images/lizard_idle.gif", LIZARD_IDLE_ASSET = "file")
load("images/lizard_idle_snow.webp", LIZARD_IDLE_SNOW_ASSET = "file")
load("images/lizard_play.gif", LIZARD_PLAY_ASSET = "file")
load("images/lizard_sleep.gif", LIZARD_SLEEP_ASSET = "file")
load("images/lizard_sleep_snow.webp", LIZARD_SLEEP_SNOW_ASSET = "file")
load("images/lizard_walk.gif", LIZARD_WALK_ASSET = "file")
load("images/lizard_walkl.webp", LIZARD_WALKL_ASSET = "file")
load("images/parrot_idle.gif", PARROT_IDLE_ASSET = "file")
load("images/parrot_idle_snow.webp", PARROT_IDLE_SNOW_ASSET = "file")
load("images/parrot_play.gif", PARROT_PLAY_ASSET = "file")
load("images/parrot_sleep.gif", PARROT_SLEEP_ASSET = "file")
load("images/parrot_sleep_snow.webp", PARROT_SLEEP_SNOW_ASSET = "file")
load("images/parrot_walk.gif", PARROT_WALK_ASSET = "file")
load("images/parrot_walkl.webp", PARROT_WALKL_ASSET = "file")
load("images/penguin_idle.gif", PENGUIN_IDLE_ASSET = "file")
load("images/penguin_idle_snow.webp", PENGUIN_IDLE_SNOW_ASSET = "file")
load("images/penguin_play.gif", PENGUIN_PLAY_ASSET = "file")
load("images/penguin_sleep.gif", PENGUIN_SLEEP_ASSET = "file")
load("images/penguin_sleep_snow.webp", PENGUIN_SLEEP_SNOW_ASSET = "file")
load("images/penguin_walk.gif", PENGUIN_WALK_ASSET = "file")
load("images/penguin_walkl.webp", PENGUIN_WALKL_ASSET = "file")
load("images/pinwheel.webp", PINWHEEL_ASSET = "file")
load("images/puddle.webp", PUDDLE_ASSET = "file")
load("images/raccoon_idle.gif", RACCOON_IDLE_ASSET = "file")
load("images/raccoon_idle_snow.webp", RACCOON_IDLE_SNOW_ASSET = "file")
load("images/raccoon_play.gif", RACCOON_PLAY_ASSET = "file")
load("images/raccoon_sleep.gif", RACCOON_SLEEP_ASSET = "file")
load("images/raccoon_sleep_snow.webp", RACCOON_SLEEP_SNOW_ASSET = "file")
load("images/raccoon_walk.gif", RACCOON_WALK_ASSET = "file")
load("images/raccoon_walkl.webp", RACCOON_WALKL_ASSET = "file")
load("images/skunk_idle.gif", SKUNK_IDLE_ASSET = "file")
load("images/skunk_idle_snow.webp", SKUNK_IDLE_SNOW_ASSET = "file")
load("images/skunk_play.gif", SKUNK_PLAY_ASSET = "file")
load("images/skunk_sleep.gif", SKUNK_SLEEP_ASSET = "file")
load("images/skunk_sleep_snow.webp", SKUNK_SLEEP_SNOW_ASSET = "file")
load("images/skunk_walk.gif", SKUNK_WALK_ASSET = "file")
load("images/skunk_walkl.webp", SKUNK_WALKL_ASSET = "file")
load("images/snowman.webp", SNOWMAN_ASSET = "file")
load("images/sunflower_am.webp", SUNFLOWER_AM_ASSET = "file")
load("images/sunflower_noon.webp", SUNFLOWER_NOON_ASSET = "file")
load("images/sunflower_pm.webp", SUNFLOWER_PM_ASSET = "file")
load("images/trees_autumn_0.webp", TREES_AUTUMN_0_ASSET = "file")
load("images/trees_autumn_1.webp", TREES_AUTUMN_1_ASSET = "file")
load("images/trees_autumn_2.webp", TREES_AUTUMN_2_ASSET = "file")
load("images/trees_spring_0.webp", TREES_SPRING_0_ASSET = "file")
load("images/trees_spring_1.webp", TREES_SPRING_1_ASSET = "file")
load("images/trees_spring_2.webp", TREES_SPRING_2_ASSET = "file")
load("images/trees_summer_0.webp", TREES_SUMMER_0_ASSET = "file")
load("images/trees_summer_1.webp", TREES_SUMMER_1_ASSET = "file")
load("images/trees_summer_2.webp", TREES_SUMMER_2_ASSET = "file")
load("images/trees_winter_0.webp", TREES_WINTER_0_ASSET = "file")
load("images/trees_winter_1.webp", TREES_WINTER_1_ASSET = "file")
load("images/trees_winter_2.webp", TREES_WINTER_2_ASSET = "file")
load("images/turtle_idle.gif", TURTLE_IDLE_ASSET = "file")
load("images/turtle_idle_snow.webp", TURTLE_IDLE_SNOW_ASSET = "file")
load("images/turtle_play.gif", TURTLE_PLAY_ASSET = "file")
load("images/turtle_sleep.gif", TURTLE_SLEEP_ASSET = "file")
load("images/turtle_sleep_snow.webp", TURTLE_SLEEP_SNOW_ASSET = "file")
load("images/turtle_walk.gif", TURTLE_WALK_ASSET = "file")
load("images/turtle_walkl.webp", TURTLE_WALKL_ASSET = "file")
load("math.star", "math")
load("random.star", "random")
load("render.star", "canvas", "render")
load("schema.star", "schema")

DEFAULT_PET = "cat"
DEFAULT_NAME = "Fluffy"
DEFAULT_LOCATION = """
{
    "lat": "49.19",
    "lng": "16.25",
    "description": "Rapotice, Czechia",
    "locality": "Rapotice",
    "timezone": "Europe/Prague"
}
"""

WIDTH = 64
HEIGHT = 32
DELAY_MS = 100
DEFAULT_DWELL_MS = 15000
WEATHER_TTL = 600

HAS_DWELL = hasattr(canvas, "max_duration_ms")

# Every bundled image by name; built by tools/make_assets.py.
IMAGES = {
    "butterfly": BUTTERFLY_ASSET,
    "cat_idle": CAT_IDLE_ASSET,
    "cat_idle_snow": CAT_IDLE_SNOW_ASSET,
    "cat_play": CAT_PLAY_ASSET,
    "cat_sleep": CAT_SLEEP_ASSET,
    "cat_sleep_snow": CAT_SLEEP_SNOW_ASSET,
    "cat_walk": CAT_WALK_ASSET,
    "cat_walkl": CAT_WALKL_ASSET,
    "dog_idle": DOG_IDLE_ASSET,
    "dog_idle_snow": DOG_IDLE_SNOW_ASSET,
    "dog_play": DOG_PLAY_ASSET,
    "dog_sleep": DOG_SLEEP_ASSET,
    "dog_sleep_snow": DOG_SLEEP_SNOW_ASSET,
    "dog_walk": DOG_WALK_ASSET,
    "dog_walkl": DOG_WALKL_ASSET,
    "fox_idle": FOX_IDLE_ASSET,
    "fox_idle_snow": FOX_IDLE_SNOW_ASSET,
    "fox_play": FOX_PLAY_ASSET,
    "fox_sleep": FOX_SLEEP_ASSET,
    "fox_sleep_snow": FOX_SLEEP_SNOW_ASSET,
    "fox_walk": FOX_WALK_ASSET,
    "fox_walkl": FOX_WALKL_ASSET,
    "ground_autumn_am": GROUND_AUTUMN_AM_ASSET,
    "ground_autumn_am_long": GROUND_AUTUMN_AM_LONG_ASSET,
    "ground_autumn_none": GROUND_AUTUMN_NONE_ASSET,
    "ground_autumn_noon": GROUND_AUTUMN_NOON_ASSET,
    "ground_autumn_pm": GROUND_AUTUMN_PM_ASSET,
    "ground_autumn_pm_long": GROUND_AUTUMN_PM_LONG_ASSET,
    "ground_spring_am": GROUND_SPRING_AM_ASSET,
    "ground_spring_am_long": GROUND_SPRING_AM_LONG_ASSET,
    "ground_spring_none": GROUND_SPRING_NONE_ASSET,
    "ground_spring_noon": GROUND_SPRING_NOON_ASSET,
    "ground_spring_pm": GROUND_SPRING_PM_ASSET,
    "ground_spring_pm_long": GROUND_SPRING_PM_LONG_ASSET,
    "ground_summer_am": GROUND_SUMMER_AM_ASSET,
    "ground_summer_am_long": GROUND_SUMMER_AM_LONG_ASSET,
    "ground_summer_none": GROUND_SUMMER_NONE_ASSET,
    "ground_summer_noon": GROUND_SUMMER_NOON_ASSET,
    "ground_summer_pm": GROUND_SUMMER_PM_ASSET,
    "ground_summer_pm_long": GROUND_SUMMER_PM_LONG_ASSET,
    "ground_winter_am": GROUND_WINTER_AM_ASSET,
    "ground_winter_am_long": GROUND_WINTER_AM_LONG_ASSET,
    "ground_winter_none": GROUND_WINTER_NONE_ASSET,
    "ground_winter_noon": GROUND_WINTER_NOON_ASSET,
    "ground_winter_pm": GROUND_WINTER_PM_ASSET,
    "ground_winter_pm_long": GROUND_WINTER_PM_LONG_ASSET,
    "hedgehog_idle": HEDGEHOG_IDLE_ASSET,
    "hedgehog_idle_snow": HEDGEHOG_IDLE_SNOW_ASSET,
    "hedgehog_play": HEDGEHOG_PLAY_ASSET,
    "hedgehog_sleep": HEDGEHOG_SLEEP_ASSET,
    "hedgehog_sleep_snow": HEDGEHOG_SLEEP_SNOW_ASSET,
    "hedgehog_walk": HEDGEHOG_WALK_ASSET,
    "hedgehog_walkl": HEDGEHOG_WALKL_ASSET,
    "inside": INSIDE_ASSET,
    "lizard_idle": LIZARD_IDLE_ASSET,
    "lizard_idle_snow": LIZARD_IDLE_SNOW_ASSET,
    "lizard_play": LIZARD_PLAY_ASSET,
    "lizard_sleep": LIZARD_SLEEP_ASSET,
    "lizard_sleep_snow": LIZARD_SLEEP_SNOW_ASSET,
    "lizard_walk": LIZARD_WALK_ASSET,
    "lizard_walkl": LIZARD_WALKL_ASSET,
    "parrot_idle": PARROT_IDLE_ASSET,
    "parrot_idle_snow": PARROT_IDLE_SNOW_ASSET,
    "parrot_play": PARROT_PLAY_ASSET,
    "parrot_sleep": PARROT_SLEEP_ASSET,
    "parrot_sleep_snow": PARROT_SLEEP_SNOW_ASSET,
    "parrot_walk": PARROT_WALK_ASSET,
    "parrot_walkl": PARROT_WALKL_ASSET,
    "penguin_idle": PENGUIN_IDLE_ASSET,
    "penguin_idle_snow": PENGUIN_IDLE_SNOW_ASSET,
    "penguin_play": PENGUIN_PLAY_ASSET,
    "penguin_sleep": PENGUIN_SLEEP_ASSET,
    "penguin_sleep_snow": PENGUIN_SLEEP_SNOW_ASSET,
    "penguin_walk": PENGUIN_WALK_ASSET,
    "penguin_walkl": PENGUIN_WALKL_ASSET,
    "pinwheel": PINWHEEL_ASSET,
    "puddle": PUDDLE_ASSET,
    "raccoon_idle": RACCOON_IDLE_ASSET,
    "raccoon_idle_snow": RACCOON_IDLE_SNOW_ASSET,
    "raccoon_play": RACCOON_PLAY_ASSET,
    "raccoon_sleep": RACCOON_SLEEP_ASSET,
    "raccoon_sleep_snow": RACCOON_SLEEP_SNOW_ASSET,
    "raccoon_walk": RACCOON_WALK_ASSET,
    "raccoon_walkl": RACCOON_WALKL_ASSET,
    "skunk_idle": SKUNK_IDLE_ASSET,
    "skunk_idle_snow": SKUNK_IDLE_SNOW_ASSET,
    "skunk_play": SKUNK_PLAY_ASSET,
    "skunk_sleep": SKUNK_SLEEP_ASSET,
    "skunk_sleep_snow": SKUNK_SLEEP_SNOW_ASSET,
    "skunk_walk": SKUNK_WALK_ASSET,
    "skunk_walkl": SKUNK_WALKL_ASSET,
    "snowman": SNOWMAN_ASSET,
    "sunflower_am": SUNFLOWER_AM_ASSET,
    "sunflower_noon": SUNFLOWER_NOON_ASSET,
    "sunflower_pm": SUNFLOWER_PM_ASSET,
    "trees_autumn_0": TREES_AUTUMN_0_ASSET,
    "trees_autumn_1": TREES_AUTUMN_1_ASSET,
    "trees_autumn_2": TREES_AUTUMN_2_ASSET,
    "trees_spring_0": TREES_SPRING_0_ASSET,
    "trees_spring_1": TREES_SPRING_1_ASSET,
    "trees_spring_2": TREES_SPRING_2_ASSET,
    "trees_summer_0": TREES_SUMMER_0_ASSET,
    "trees_summer_1": TREES_SUMMER_1_ASSET,
    "trees_summer_2": TREES_SUMMER_2_ASSET,
    "trees_winter_0": TREES_WINTER_0_ASSET,
    "trees_winter_1": TREES_WINTER_1_ASSET,
    "trees_winter_2": TREES_WINTER_2_ASSET,
    "turtle_idle": TURTLE_IDLE_ASSET,
    "turtle_idle_snow": TURTLE_IDLE_SNOW_ASSET,
    "turtle_play": TURTLE_PLAY_ASSET,
    "turtle_sleep": TURTLE_SLEEP_ASSET,
    "turtle_sleep_snow": TURTLE_SLEEP_SNOW_ASSET,
    "turtle_walk": TURTLE_WALK_ASSET,
    "turtle_walkl": TURTLE_WALKL_ASSET,
}

# The window of the indoor background: glass rows 0-5 are free, rows 6-7 are
# partly covered by the flower pot.
WINDOW = (21, 0, 24, 6)
WINDOW_SILL = [(21, 6, 16, 2), (41, 6, 4, 2)]

WET = ("drizzle", "rain", "storm", "snow")

# Feels-like temperature (deg C) each pet is comfortable in: (cold, hot).
COMFORT = {
    "cat": (2, 29),
    "dog": (-5, 27),
    "fox": (-10, 26),
    "hedgehog": (3, 28),
    "lizard": (10, 38),
    "parrot": (8, 35),
    "penguin": (-30, 15),
    "raccoon": (-5, 28),
    "skunk": (-3, 28),
    "turtle": (8, 35),
}
RAIN_LOVERS = ("penguin", "turtle")

# Top row of each sprite, used to place the emote above the head.
PET_TOP = {
    "cat": {"idle": 20, "play": 20, "sleep": 24},
    "dog": {"idle": 18, "play": 18, "sleep": 20},
    "fox": {"idle": 17, "play": 14, "sleep": 21},
    "hedgehog": {"idle": 22, "play": 18, "sleep": 22},
    "lizard": {"idle": 17, "play": 15, "sleep": 18},
    "parrot": {"idle": 7, "play": 16, "sleep": 17},
    "penguin": {"idle": 17, "play": 14, "sleep": 17},
    "raccoon": {"idle": 20, "play": 18, "sleep": 20},
    "skunk": {"idle": 17, "play": 14, "sleep": 16},
    "turtle": {"idle": 20, "play": 18, "sleep": 21},
}

# What the pet does for one cycle. The first four are the plain GIFs; the
# others are composed from them: "visit" walks in, sits a while and walks on,
# "arrive" walks in and settles down, "hop" plays while jumping, "pace" walks
# in, turns round and walks back.
ACTIONS = ("idle", "play", "sleep", "walk", "visit", "arrive", "hop", "pace")
MOOD_WEIGHTS = {
    "happy": (1, 2, 1, 2, 2, 3, 3, 2),
    "ok": (2, 1, 1, 2, 2, 2, 1, 2),
    "snow": (2, 2, 0, 2, 2, 2, 3, 1),
    "chilly": (3, 0, 0, 3, 2, 1, 0, 3),
    "hot": (2, 0, 5, 0, 0, 2, 0, 0),
    "bored": (3, 1, 2, 1, 1, 2, 0, 3),
    "cold": (3, 0, 3, 0, 0, 0, 0, 0),
    "sleepy": (1, 0, 6, 0, 0, 2, 0, 0),
    "scared": (1, 0, 0, 0, 0, 0, 0, 1),
}

# What an arriving pet settles into.
REST_ACTION = {"happy": "play", "hot": "sleep", "sleepy": "sleep", "bored": "sleep"}

# Height of a hop over the first frames of every 20-frame beat.
HOP = (0, -2, -4, -5, -4, -2)

# Sprites are drawn this far into their own layer so a shadow can reach left.
PET_MARGIN = 12

# Frames each GIF frame is held at the 100 ms root delay.
ACTION_HOLD = {"idle": 2, "play": 2, "sleep": 12, "walk": 1, "walkl": 1}

SKY = {
    "clear": "#6EC6FF",
    "partly": "#8CCBF0",
    "clouds": "#8A98A8",
    "fog": "#C0C8D0",
    "drizzle": "#6F8092",
    "rain": "#5A6878",
    "storm": "#3A4250",
    "snow": "#B8C4D0",
}

ICONS = {
    "rain": (["..#..", ".###.", "#####", "#####", ".###."], {"#": "#2979FF"}),
    "snow": (["#.#.#", ".###.", "#####", ".###.", "#.#.#"], {"#": "#4FC3F7"}),
    "storm": (["..##.", ".##..", "####.", "..##.", ".#..."], {"#": "#FF9100"}),
    "sun": (["#.#.#", ".###.", "#####", ".###.", "#.#.#"], {"#": "#FFA000"}),
    "cloud": ([".....", ".##..", "####.", "#####", "....."], {"#": "#78909C"}),
    "up": (["..#..", ".###.", "#####", "..#..", "..#.."], {"#": "#E53935"}),
    "down": (["..#..", "..#..", "#####", ".###.", "..#.."], {"#": "#1E88E5"}),
}

def main(config):
    pet = config.str("pet", DEFAULT_PET)
    if pet not in COMFORT:
        pet = DEFAULT_PET
    name = config.str("name", DEFAULT_NAME)
    loc = json.decode(config.get("location", DEFAULT_LOCATION))

    if config.get("demo_kind"):
        weather = demo_weather(config)
    else:
        weather = fetch_weather(loc["lat"], loc["lng"])
    if weather == None:
        return error_display("No weather")

    state = decide(pet, weather, float(loc["lat"]) < 0)
    action = config.get("action") or pick_action(state["mood"])
    total = frame_count()

    layers = scene_layers(state, weather, total)
    layers.extend(render_pet(pet, action, state, weather, total))
    layers.extend(front_layers(state, weather))
    if config.bool("show_name", True) and name != "":
        layers.extend(render_name(name))
    corner = render_corner(weather, config.bool("show_temp", True), config.str("units", "metric"))
    if corner != None:
        layers.append(corner)

    return render.Root(
        delay = DELAY_MS,
        child = render.Stack(children = layers),
    )

def frame_count():
    dwell = canvas.max_duration_ms() if HAS_DWELL else DEFAULT_DWELL_MS
    if dwell <= 0 or dwell > DEFAULT_DWELL_MS:
        dwell = DEFAULT_DWELL_MS
    return max(50, dwell // DELAY_MS)

# ---------------------------------------------------------------- data

def wmo_kind(code):
    code = int(code)
    if code == 0:
        return "clear"
    if code <= 2:
        return "partly"
    if code == 3:
        return "clouds"
    if code in (45, 48):
        return "fog"
    if code >= 51 and code <= 57:
        return "drizzle"
    if (code >= 71 and code <= 77) or code in (85, 86):
        return "snow"
    if code >= 95:
        return "storm"
    if code >= 61 and code <= 82:
        return "rain"
    return "clouds"

def clock_minutes(stamp):
    # "2026-12-29T18:15" -> minutes since local midnight
    return int(stamp[11:13]) * 60 + int(stamp[14:16])

def fetch_weather(lat, lng):
    url = "https://api.open-meteo.com/v1/forecast?latitude=%s&longitude=%s" % (lat, lng)
    url += "&current=temperature_2m,apparent_temperature,weather_code,is_day,wind_gusts_10m,snow_depth"
    url += "&hourly=temperature_2m,weather_code&forecast_hours=4"
    url += "&daily=sunrise,sunset&forecast_days=1&timezone=auto"
    rep = http.get(url, ttl_seconds = WEATHER_TTL)
    if rep.status_code != 200:
        return None
    body = rep.json()
    current = body.get("current")
    if not current or current.get("weather_code") == None:
        return None

    hourly = body.get("hourly") or {}
    codes = hourly.get("weather_code") or []
    temps = hourly.get("temperature_2m") or []
    ahead = []
    for i in range(1, min(len(codes), len(temps))):
        if codes[i] != None and temps[i] != None:
            ahead.append({"hours": i, "kind": wmo_kind(codes[i]), "temp": temps[i]})

    now_min = clock_minutes(current["time"])
    daily = body.get("daily") or {}
    sunrise = daily.get("sunrise") or []
    sunset = daily.get("sunset") or []
    is_day = int(current.get("is_day", 1)) == 1
    phase = "day" if is_day else "night"
    if len(sunrise) > 0 and len(sunset) > 0:
        phase = light_phase(now_min, clock_minutes(sunrise[0]), clock_minutes(sunset[0]), is_day)

    sun = None
    if len(sunrise) > 0 and len(sunset) > 0:
        sun = sun_position(now_min, clock_minutes(sunrise[0]), clock_minutes(sunset[0]))

    temp = current["temperature_2m"]
    return {
        "kind": wmo_kind(current["weather_code"]),
        "temp": temp,
        "feels": current.get("apparent_temperature") or temp,
        "gust": current.get("wind_gusts_10m") or 0,
        "snow_depth": current.get("snow_depth") or 0,
        "phase": phase,
        "sun": sun if phase != "night" else None,
        "month": int(current["time"][5:7]),
        "ahead": ahead,
    }

def light_phase(now_min, sunrise, sunset, is_day):
    if abs(now_min - sunrise) <= 40:
        return "dawn"
    if abs(now_min - sunset) <= 40:
        return "dusk"
    return "day" if is_day else "night"

def sun_position(now_min, sunrise, sunset):
    """Where the sun is on its way across the sky: 0 = sunrise, 1 = sunset."""
    if sunset <= sunrise:
        return 0.5
    return min(1.0, max(0.0, (now_min - sunrise) * 1.0 / (sunset - sunrise)))

def demo_weather(config):
    # Test hook (not in the schema): demo_kind=rain demo_temp=12 demo_phase=day
    # demo_gust=50 demo_snow=0.1 demo_month=7 demo_next=storm demo_next_temp=3
    # demo_sun=0.2 (0 = sunrise, 1 = sunset)
    phase = config.get("demo_phase", "day")
    sun = float(config.get("demo_sun", "0.03" if phase == "dawn" else ("0.97" if phase == "dusk" else "0.3")))
    temp = float(config.get("demo_temp", "15"))
    ahead = []
    next_kind = config.get("demo_next")
    next_temp = float(config.get("demo_next_temp", str(temp)))
    if next_kind or next_temp != temp:
        hours = int(config.get("demo_hours", "2"))
        for i in range(1, 4):
            later = i >= hours
            ahead.append({
                "hours": i,
                "kind": (next_kind or config.get("demo_kind")) if later else config.get("demo_kind"),
                "temp": next_temp if later else temp,
            })
    return {
        "kind": config.get("demo_kind"),
        "temp": temp,
        "feels": float(config.get("demo_feels", str(temp))),
        "gust": float(config.get("demo_gust", "5")),
        "snow_depth": float(config.get("demo_snow", "0")),
        "phase": phase,
        "sun": sun if phase != "night" else None,
        "month": int(config.get("demo_month", "6")),
        "ahead": ahead,
    }

# ---------------------------------------------------------------- behaviour

def season_of(month, south):
    if south:
        month = (month + 5) % 12 + 1
    if month >= 3 and month <= 5:
        return "spring"
    if month >= 6 and month <= 8:
        return "summer"
    if month >= 9 and month <= 11:
        return "autumn"
    return "winter"

def decide(pet, weather, south):
    """Where the pet is and how it feels about the weather."""
    kind = weather["kind"]
    feels = weather["feels"]
    cold, hot = COMFORT[pet]
    snowy = kind == "snow" or weather["snow_depth"] >= 0.01

    inside = True
    if kind == "storm":
        mood = "scared"
    elif weather["phase"] == "night":
        mood = "sleepy"
    elif feels < cold:
        mood = "cold"
    elif kind == "rain" and pet not in RAIN_LOVERS:
        mood = "bored"
    else:
        inside = False
        if feels > hot:
            mood = "hot"
        elif snowy:
            mood = "snow"
        elif feels < cold + 4:
            mood = "chilly"
        elif kind in ("clear", "partly") or (kind in ("rain", "drizzle") and pet in RAIN_LOVERS):
            mood = "happy"
        else:
            mood = "ok"

    season = season_of(weather["month"], south)
    if inside:
        background = "inside"
    elif snowy or (season == "winter" and weather["temp"] <= 0):
        background = "winter"
    elif season == "winter":
        # a winter without snow or frost looks like late autumn
        background = "autumn"
    else:
        background = season

    return {"mood": mood, "inside": inside, "background": background}

def pick_action(mood):
    weights = MOOD_WEIGHTS[mood]
    total = 0
    for weight in weights:
        total += weight
    roll = random.number(0, total - 1)
    for i in range(len(ACTIONS)):
        if roll < weights[i]:
            return ACTIONS[i]
        roll -= weights[i]
    return "idle"

def forecast_hint(weather):
    """The most important change in the next three hours: (icon, text) or None."""
    ahead = weather["ahead"]
    if len(ahead) == 0:
        return None
    kind = weather["kind"]
    for step in ahead:
        if step["kind"] == "storm" and kind != "storm":
            return ("storm", "%dh" % step["hours"])
    if kind in WET:
        for step in ahead:
            if step["kind"] not in WET:
                icon = "sun" if step["kind"] in ("clear", "partly") else "cloud"
                return (icon, "%dh" % step["hours"])
            if step["kind"] == "snow" and kind != "snow":
                return ("snow", "%dh" % step["hours"])
    else:
        for step in ahead:
            if step["kind"] in WET:
                icon = "snow" if step["kind"] == "snow" else "rain"
                return (icon, "%dh" % step["hours"])
    change = ahead[-1]["temp"] - weather["temp"]
    if abs(change) >= 4:
        return ("up" if change > 0 else "down", "%d" % int(math.round(abs(change))))
    return None

# ---------------------------------------------------------------- drawing helpers

def at(widget, x, y):
    return render.Padding(pad = (x, y, 0, 0), child = widget)

def dot(x, y, w, h, color):
    return at(render.Box(width = w, height = h, color = color), x, y)

def tint(color):
    return render.Box(width = WIDTH, height = HEIGHT, color = color)

def frac(v):
    return v - math.floor(v)

def sprite(rows, palette):
    lines = []
    for row in rows:
        cells = []
        run = 0
        run_char = ""
        for ch in row.elems():
            if ch == run_char:
                run += 1
                continue
            if run > 0:
                cells.append(sprite_cell(run_char, run, palette))
            run_char = ch
            run = 1
        cells.append(sprite_cell(run_char, run, palette))
        lines.append(render.Row(children = cells))
    return render.Column(children = lines)

def sprite_cell(ch, width, palette):
    if ch in palette:
        return render.Box(width = width, height = 1, color = palette[ch])
    return render.Box(width = width, height = 1)

def clipped(region, x, y, color):
    """One pixel at region-relative (x, y), or None outside the region."""
    rx, ry, rw, rh = region
    if x < 0 or y < 0 or x >= rw or y >= rh:
        return None
    return dot(rx + x, ry + y, 1, 1, color)

def clipped_box(region, x, y, w, h, color):
    """A box at region-relative (x, y), cut to the region; None when outside."""
    rx, ry, rw, rh = region
    x0 = max(0, x)
    y0 = max(0, y)
    x1 = min(rw, x + w)
    y1 = min(rh, y + h)
    if x1 <= x0 or y1 <= y0:
        return None
    return dot(rx + x0, ry + y0, x1 - x0, y1 - y0, color)

def hex2(n):
    s = "%X" % max(0, min(255, int(n)))
    return s if len(s) >= 2 else "0" + s

def wind_level(gust):
    if gust >= 60:
        return 3
    if gust >= 35:
        return 2
    if gust >= 20:
        return 1
    return 0

def frames_of(build, count):
    frames = []
    for i in range(count):
        cells = [c for c in build(i) if c != None]
        if len(cells) == 0:
            cells = [render.Box(width = 1, height = 1)]
        frames.append(render.Stack(children = cells))
    return render.Animation(children = frames)

# ---------------------------------------------------------------- weather layers

def rain_layer(region, count, length, color):
    loop = 10
    _, _, rw, rh = region
    span = rh + length + 2

    def build(i):
        cells = []
        for k in range(count):
            base = (k * 37 + 11) % (rw + 8)
            y = int(frac(i * 1.0 / loop + k * 0.618) * span) - length
            for j in range(length):
                yy = y + j
                cells.append(clipped(region, base - yy // 3, yy, color))
        return cells

    return frames_of(build, loop)

def snow_layer(region, count, color):
    loop = 50
    _, _, rw, rh = region

    def build(i):
        cells = []
        t = i * 1.0 / loop
        for k in range(count):
            base = (k * 29 + 5) % rw
            y = int(frac(t + k * 0.382) * (rh + 2)) - 1
            x = base + int(math.round(math.sin(2 * math.pi * (t * 2 + k * 0.3)) * 1.5))
            cells.append(clipped(region, x, y, color))
        return cells

    return frames_of(build, loop)

def fog_layer():
    loop = 50
    bands = [(4, 5, 40), (16, 4, 52), (25, 5, 36)]

    def build(i):
        cells = []
        t = i * 1.0 / loop
        for k in range(len(bands)):
            y, h, w = bands[k]
            x = int(math.round((WIDTH - w) / 2 + math.sin(2 * math.pi * (t + k * 0.33)) * 10))
            cells.append(dot(x, y, w, h, "#E8EEF244"))
            cells.append(dot(x + 4, y + 1, w - 8, h - 2, "#E8EEF244"))
        return cells

    return frames_of(build, loop)

def wind_layer(level, leaf_color):
    """Leaves, and from level 2 up streaks of wind, racing across the garden."""
    loop = (30, 15, 10)[level - 1]
    rows = ([20], [9, 24], [6, 17, 27])[level - 1]

    def build(i):
        cells = []
        for k in range(len(rows)):
            t = i * 1.0 / loop + k * 0.37
            if level >= 2:
                x = int(frac(t) * 90) - 12
                cells.append(dot(x, rows[k], 6, 1, "#FFFFFF66"))
                cells.append(dot(x + 7, rows[k], 2, 1, "#FFFFFF33"))
            leaf_x = int(frac(t + 0.5) * 90) - 12
            leaf_y = rows[k] + 3 + int(math.round(math.sin(2 * math.pi * (i * 2.0 / loop + k * 0.4)) * 2))
            cells.append(dot(leaf_x, leaf_y, 2, 1, leaf_color))
        return cells

    return frames_of(build, loop)

def shadow_layer(total, laps, blobs, color):
    """Cloud shadows crossing the ground; blobs = [(start phase, top row)]."""
    shape = [(5, 10), (2, 16), (0, 20), (0, 20), (2, 16), (5, 10)]

    def build(i):
        cells = []
        for phase, top in blobs:
            # one step every other frame keeps the WebP small
            x = int(frac((i // 2 * 2) * laps * 1.0 / total + phase) * (WIDTH + 24)) - 22
            for row, (inset, w) in enumerate(shape):
                cells.append(dot(x + inset, top + row * 2, w, 2, color))
        return cells

    return frames_of(build, total)

def sunbeam_layer(sun, strength, color):
    """Slanted shafts of light. They lean with the sun: from the left in the
    morning, straight down at noon, from the right in the evening."""
    loop = 40
    lean = math.cos(math.pi * sun) * 0.9

    def build(i):
        cells = []
        for k in range(4):
            # the shimmer moves in a few steps only, which keeps the WebP small
            step = (i * 4 // loop + k) % 4
            alpha = strength * (0.55, 0.8, 1.0, 0.8)[step]
            shade = color + hex2(alpha)
            for y in range(0, HEIGHT, 2):
                x = int(math.round(-10 + k * 24 + lean * (y - 16)))
                cells.append(clipped_box((0, 0, WIDTH, HEIGHT), x, y, 5, 2, shade))
        return cells

    return frames_of(build, loop)

def splash_layer():
    """Raindrops hitting the ground."""
    loop = 10
    spots = [(6, 22), (15, 28), (24, 19), (31, 25), (40, 29), (12, 17), (22, 30), (36, 21)]

    def build(i):
        cells = []
        for k in range(len(spots)):
            x, y = spots[k]
            step = (i + k * 3) % loop
            if step == 0:
                cells.append(dot(x + 1, y, 1, 1, "#FFFFFFB0"))
            elif step == 1:
                cells.append(dot(x, y, 3, 1, "#FFFFFF70"))
        return cells

    return frames_of(build, loop)

def fire_layer(night):
    """The fireplace flickers, and at night it lights the floor in front of it."""
    looks = [
        [(58, 9, 4, 1, "#FFEE83"), (59, 8, 2, 1, "#FF8933")],
        [(57, 9, 4, 1, "#FF8933"), (59, 10, 2, 1, "#FFEE83"), (60, 8, 1, 1, "#FFEE83")],
        [(58, 9, 3, 1, "#FFEE83"), (58, 8, 2, 1, "#F0B541"), (60, 7, 1, 1, "#FF8933")],
    ]
    glow = ["#FF893320", "#FF893312", "#FF89331A"]
    frames = []
    for k in range(len(looks)):
        cells = [dot(x, y, w, h, color) for x, y, w, h, color in looks[k]]
        if night:
            cells.append(dot(46, 13, 18, 8, glow[k]))
            cells.append(dot(50, 21, 14, 4, glow[k]))
        frames.extend([render.Stack(children = cells)] * 2)
    return render.Animation(children = frames)

def window_cloud_layer(level, color, count):
    """Clouds drifting past the window, faster in the wind."""
    loop = 60
    laps = level + 1
    _, _, rw, _ = WINDOW

    def build(i):
        cells = []
        for k in range(count):
            x = int(frac(i * laps * 1.0 / loop + k * 0.45) * (rw + 12)) - 10
            y = 1 + k * 2
            cells.append(clipped_box(WINDOW, x + 2, y, 5, 1, color))
            cells.append(clipped_box(WINDOW, x, y + 1, 9, 2, color))
        return cells

    return frames_of(build, loop)

def flash_layer(region, color):
    loop = 50
    rx, ry, rw, rh = region
    frames = []
    for i in range(loop):
        if i in (6, 8, 31):
            frames.append(dot(rx, ry, rw, rh, color))
        else:
            frames.append(render.Box(width = 1, height = 1))
    return render.Animation(children = frames)

def window_layers(weather):
    kind = weather["kind"]
    phase = weather["phase"]
    cloudy = kind not in ("clear", "partly")
    if phase == "night":
        sky = "#1B2030" if cloudy else "#0B1030"
    elif phase == "dawn":
        sky = "#9C8A80" if cloudy else "#F0A860"
    elif phase == "dusk":
        sky = "#4E4458" if cloudy else "#8A4E8C"
    else:
        sky = SKY[kind]

    x, y, w, h = WINDOW
    layers = [dot(x, y, w, h, sky)]
    for sx, sy, sw, sh in WINDOW_SILL:
        layers.append(dot(sx, sy, sw, sh, sky))

    level = wind_level(weather["gust"])
    sun = weather["sun"]
    if phase == "night" and not cloudy:
        for sx, sy in [(3, 1), (9, 4), (14, 1), (20, 3)]:
            layers.append(dot(x + sx, y + sy, 1, 1, "#FFFFFF"))
        layers.append(dot(x + 17, y + 1, 2, 2, "#F2EFC4"))
    elif sun != None and not cloudy:
        # the sun crosses the window from left to right during the day
        sun_x = 1 + int(math.round(sun * (w - 5)))
        sun_y = 3 - int(math.round(math.sin(math.pi * sun) * 3))
        layers.append(clipped_box(WINDOW, sun_x, sun_y, 3, 3, "#FFD21A"))
        if kind == "partly":
            layers.append(window_cloud_layer(level, "#F2F6FA", 1))
    elif phase != "night" and kind in ("clouds", "drizzle", "rain", "storm"):
        layers.append(window_cloud_layer(level, "#FFFFFF30", 2))

    if kind in ("rain", "storm"):
        layers.append(rain_layer(WINDOW, 7, 2, "#CFEAFF"))
    elif kind == "drizzle":
        layers.append(rain_layer(WINDOW, 4, 1, "#CFEAFF"))
    elif kind == "snow":
        layers.append(snow_layer(WINDOW, 7, "#FFFFFF"))
    if kind == "storm":
        layers.append(flash_layer(WINDOW, "#FFFFFF"))
        layers.append(flash_layer((0, 0, WIDTH, HEIGHT), "#FFFFFF30"))
    return layers

def image(name, hold = 1):
    return render.Image(src = IMAGES[name].readall(), hold_frames = hold)

def sun_slot(weather):
    """Which of the pre-drawn shadow directions fits the sun right now."""
    sun = weather["sun"]
    if sun == None or weather["kind"] not in ("clear", "partly"):
        return "none"
    if sun < 0.12:
        return "am_long"
    if sun < 0.4:
        return "am"
    if sun <= 0.6:
        return "noon"
    if sun <= 0.88:
        return "pm"
    return "pm_long"

def flutter(total):
    """A butterfly wandering over the lawn."""
    keyframes = []
    for f in range(total + 1):
        t = f * 1.0 / total
        x = 36 + 16 * math.sin(2 * math.pi * t)
        y = 17 + 4 * math.sin(2 * math.pi * (3 * t + 0.2))
        keyframes.append(animation.Keyframe(
            percentage = t,
            transforms = [animation.Translate(int(math.round(x)), int(math.round(y)))],
        ))
    return animation.Transformation(child = image("butterfly", 2), duration = total, keyframes = keyframes)

def garden_layers(state, weather, total):
    """The garden itself: ground with the right shadows, props, then trees."""
    season = state["background"]
    kind = weather["kind"]
    level = wind_level(weather["gust"])
    slot = sun_slot(weather)
    layers = [image("ground_%s_%s" % (season, slot))]

    if kind in ("drizzle", "rain"):
        for x, y in [(6, 26), (33, 21), (47, 28)]:
            layers.append(at(image("puddle", 3), x, y))
    if season == "winter":
        if weather["snow_depth"] >= 0.02:
            layers.append(at(image("snowman"), 19, 14))
    else:
        side = "am" if slot in ("am", "am_long") else ("pm" if slot in ("pm", "pm_long") else "noon")
        layers.append(at(image("sunflower_" + side), 19, 13))

    # the pinwheel stands still in calm air and spins faster with the wind
    layers.append(at(image("pinwheel", (100000, 4, 2, 1)[level]), 3, 12))
    if state["mood"] == "happy" and level == 0 and slot != "none" and weather["temp"] >= 14:
        layers.append(flutter(total))

    # the trees sway: a gentle nod in a breeze, a hard lean in a gale
    sway = min(level, 2)
    layers.append(image("trees_%s_%d" % (season, sway), (1, 6, 3, 2)[level]))
    return layers

def scene_layers(state, weather, total):
    """Everything drawn behind the pet."""
    kind = weather["kind"]
    phase = weather["phase"]
    if state["inside"]:
        layers = [image("inside")]
        layers.extend(window_layers(weather))
        if phase == "night":
            layers.append(tint("#0A103050"))
        elif kind in ("rain", "storm", "clouds", "fog", "drizzle"):
            layers.append(tint("#0A102030"))
        layers.append(fire_layer(phase == "night"))
        return layers

    level = wind_level(weather["gust"])
    layers = garden_layers(state, weather, total)
    if kind in ("clouds", "drizzle", "rain", "snow"):
        layers.append(tint("#1A223040"))
    if kind == "partly" and phase == "day":
        layers.append(shadow_layer(total, min(level, 1) + 1, [(0.0, 14)], "#00102030"))
    elif kind == "clouds":
        # an overcast sky: heavy shadows follow each other without a break
        layers.append(shadow_layer(total, min(level, 1) + 1, [(0.0, 3), (0.35, 19), (0.7, 9)], "#00102028"))
    if phase == "dawn":
        layers.append(tint("#EEA93338"))
    elif phase == "dusk":
        layers.append(tint("#582C5060"))
    return layers

def front_layers(state, weather):
    """Weather drawn in front of the pet (outdoors only)."""
    if state["inside"]:
        return []
    kind = weather["kind"]
    phase = weather["phase"]
    everywhere = (0, 0, WIDTH, HEIGHT)
    layers = []
    if weather["sun"] != None and kind in ("clear", "partly"):
        color = "#FFC680" if phase in ("dawn", "dusk") else "#FFF2B0"
        layers.append(sunbeam_layer(weather["sun"], 56 if kind == "clear" else 28, color))
    if kind == "drizzle":
        layers.append(rain_layer(everywhere, 12, 2, "#D6F0FFB0"))
    elif kind == "rain":
        layers.append(splash_layer())
        layers.append(rain_layer(everywhere, 24, 3, "#D6F0FF"))
    elif kind == "snow":
        layers.append(snow_layer(everywhere, 18, "#FFFFFF"))
    elif kind == "fog":
        layers.append(tint("#C8D0D860"))
        layers.append(fog_layer())
    level = wind_level(weather["gust"])
    if level >= 1:
        leaf = "#FFFFFF" if state["background"] == "winter" else "#D9772B"
        layers.append(wind_layer(level, leaf))
    return layers

# ---------------------------------------------------------------- pet

def pet_image(pet, gif, snowing):
    name = "%s_%s" % (pet, gif)
    if snowing and gif in ("idle", "sleep"):
        name += "_snow"
    return image(name, ACTION_HOLD[gif])

def held(widgets, hold):
    frames = []
    for widget in widgets:
        frames.extend([widget] * hold)
    return render.Animation(children = frames)

def emote(mood, action):
    """A small animated mark above the pet, or None."""
    blank = render.Box(width = 7, height = 7)
    if action == "sleep" and mood != "hot":
        small = at(render.Text("z", font = "tom-thumb", color = "#BFE6FF"), 0, 1)
        big = at(render.Text("Z", font = "tom-thumb", color = "#FFFFFF"), 3, 0)
        return held([blank, small, render.Stack(children = [small, big]), big], 5)
    if mood == "scared":
        mark = at(sprite(["#", "#", "#", ".", "#"], {"#": "#FFE000"}), 3, 0)
        return held([mark, mark, blank], 2)
    if mood == "hot":
        drop = sprite([".#.", "###", "###"], {"#": "#4FC3F7"})
        return held([at(drop, 4, 0), at(drop, 4, 2), at(drop, 4, 4), blank], 3)
    if mood in ("chilly", "cold"):
        left = sprite(["#.", ".#", "#."], {"#": "#B3E5FC"})
        right = sprite([".#", "#.", ".#"], {"#": "#B3E5FC"})
        return held([
            render.Stack(children = [at(left, 0, 2), at(right, 5, 2)]),
            render.Stack(children = [at(right, 0, 2), at(left, 5, 2)]),
        ], 2)
    if mood in ("happy", "snow") and action == "play":
        heart = sprite(["#.#", "###", ".#."], {"#": "#FF5C8A"})
        return held([at(heart, 2, 2), at(heart, 2, 1), at(heart, 2, 0), at(heart, 2, 1)], 3)
    return None

def track(child, start, end, x0, x1, total, hop = False, shake = False):
    """Shows child from frame start to end, moving it from x0 to x1; outside
    that span it is parked below the screen."""
    keyframes = []
    last = end >= total
    for f in range(total + 1):
        if f < start or (f >= end and not last):
            x = 0
            y = HEIGHT + 8
        else:
            x = x0 + (x1 - x0) * (f - start) // max(1, end - start)
            y = 0
            if hop and f % 20 < len(HOP):
                y = HOP[f % 20]
            if shake:
                x += (f // 2) % 2
        keyframes.append(animation.Keyframe(
            percentage = f * 1.0 / total,
            transforms = [animation.Translate(x - PET_MARGIN, y)],
        ))
    return animation.Transformation(child = child, duration = total, keyframes = keyframes)

def ground_shadow(width, weather):
    """The pet's own shadow: long and sideways at a low sun, short at noon."""
    sun = weather["sun"]
    if sun == None or weather["kind"] not in ("clear", "partly"):
        return None
    lean = math.cos(math.pi * sun)
    reach = int(math.round(abs(lean) * 8))
    body = width * 2 // 3
    x = PET_MARGIN + width // 6 - (reach if lean < 0 else 0)
    return dot(x, HEIGHT - 2, body + reach, 2, "#00000040")

def script_for(action, mood, x, total):
    """Turns an action into GIF segments: (gif, start, end, x0, x1, hop)."""
    left = -24
    right = WIDTH + 2
    if action == "walk":
        if random.number(0, 1) == 1:
            return [("walkl", 0, total, right, left, False)]
        return [("walk", 0, total, left, right, False)]
    if action == "hop":
        return [("play", 0, total, x, x, True)]
    walk_in = min(total * 2 // 3, (x - left) * 8 // 5)
    if action == "arrive":
        rest = REST_ACTION.get(mood, "idle")
        return [("walk", 0, walk_in, left, x, False), (rest, walk_in, total, x, x, False)]
    if action == "visit":
        leave = min(total - 20, walk_in + 30)
        return [
            ("walk", 0, walk_in, left, x, False),
            ("idle", walk_in, leave, x, x, False),
            ("walk", leave, total, x, right, False),
        ]
    if action == "pace":
        turn = min(total - 20, walk_in + 16)
        return [
            ("walk", 0, walk_in, left, x, False),
            ("idle", walk_in, turn, x, x, False),
            ("walkl", turn, total, x, left, False),
        ]
    return [(action, 0, total, x, x, False)]

def render_pet(pet, action, state, weather, total):
    """The pet's layers for one cycle: shadows first, then the sprites."""
    mood = state["mood"]
    if action not in ACTIONS:
        action = "idle"
    if mood == "cold":
        x = random.number(26, 34)  # warm up next to the fireplace
    elif mood == "bored":
        x = random.number(18, 30)  # watch the rain under the window
    elif action in ("arrive", "visit", "pace"):
        x = random.number(12, 34)
    else:
        x = random.number(0, 30)

    shadows = []
    sprites = []
    for gif, start, end, x0, x1, hop in script_for(action, mood, x, total):
        snowing = weather["kind"] == "snow" and not state["inside"]
        picture = pet_image(pet, gif, snowing)
        width = picture.size()[0]
        shake = gif == "idle" and mood in ("cold", "chilly", "scared")
        children = [at(picture, PET_MARGIN, 0)]
        mark = None if gif in ("walk", "walkl") else emote(mood, gif)
        if mark != None:
            top = PET_TOP[pet].get(gif, 20)
            children.append(at(mark, PET_MARGIN + width // 2 - 3, max(0, top - 7)))
        sprites.append(track(render.Stack(children = children), start, end, x0, x1, total, hop, shake))
        if not state["inside"]:
            shadow = ground_shadow(width, weather)
            if shadow != None:
                shadows.append(track(shadow, start, end, x0, x1, total, False, shake))
    return shadows + sprites

# ---------------------------------------------------------------- texts

def render_name(name):
    font = "CG-pixel-3x5-mono"
    text = name.upper()
    return [
        at(render.Text(text, font = font, color = "#000000"), 3, 3),
        at(render.Text(text, font = font, color = "#FFFFFF"), 2, 2),
    ]

def render_bubble(icon, text):
    rows, palette = ICONS[icon]
    width = 5 + 1 + len(text) * 4 + 3
    x = WIDTH - width - 1
    return render.Stack(
        children = [
            dot(x + 1, 1, width - 2, 9, "#F4F4F4"),
            dot(x, 2, width, 7, "#F4F4F4"),
            at(sprite(rows, palette), x + 2, 3),
            at(render.Text(text, font = "tom-thumb", color = "#202020"), x + 8, 3),
            dot(x + 1, 11, 2, 2, "#F4F4F4"),
            dot(x - 1, 14, 1, 1, "#F4F4F4"),
        ],
    )

def render_temp(weather, units):
    temp = weather["temp"]
    if units == "imperial":
        temp = temp * 9 / 5 + 32
    text = "%d°" % int(math.round(temp))
    width = len(list(text.codepoints())) * 5
    return render.Stack(
        children = [
            at(render.Text(text, font = "tb-8", color = "#000000"), WIDTH - width, 1),
            at(render.Text(text, font = "tb-8", color = "#FFFFFF"), WIDTH - width - 1, 0),
        ],
    )

def render_corner(weather, show_temp, units):
    """Top-right corner: the temperature, alternating with the forecast bubble."""
    hint = forecast_hint(weather)
    temp = render_temp(weather, units) if show_temp else None
    if hint == None:
        return temp
    bubble = render_bubble(hint[0], hint[1])
    if temp == None:
        return bubble
    return render.Animation(children = [bubble] * 35 + [temp] * 15)

def error_display(message):
    return render.Root(
        child = render.Box(
            child = render.Text(message, font = "tom-thumb", color = "#FF5555"),
        ),
    )

def get_schema():
    pets = ["Cat", "Dog", "Fox", "Hedgehog", "Lizard", "Parrot", "Penguin", "Raccoon", "Skunk", "Turtle"]
    units = [
        schema.Option(display = "Celsius", value = "metric"),
        schema.Option(display = "Fahrenheit", value = "imperial"),
    ]
    return schema.Schema(
        version = "1",
        fields = [
            schema.Dropdown(
                id = "pet",
                name = "Pet",
                desc = "Each pet has its own idea of good weather.",
                icon = "paw",
                options = [schema.Option(display = p, value = p.lower()) for p in pets],
                default = DEFAULT_PET,
            ),
            schema.Text(
                id = "name",
                name = "Pet name",
                desc = "Name your pet.",
                icon = "pencil",
                default = DEFAULT_NAME,
            ),
            schema.Toggle(
                id = "show_name",
                name = "Show name",
                desc = "Show the pet's name in the corner.",
                icon = "eye",
                default = True,
            ),
            schema.Location(
                id = "location",
                name = "Location",
                desc = "Where the pet lives - its weather, seasons and daylight.",
                icon = "locationDot",
            ),
            schema.Toggle(
                id = "show_temp",
                name = "Show temperature",
                desc = "Show the current temperature in the corner.",
                icon = "temperatureHalf",
                default = True,
            ),
            schema.Dropdown(
                id = "units",
                name = "Units",
                desc = "Temperature units.",
                icon = "ruler",
                options = units,
                default = "metric",
            ),
        ],
    )
