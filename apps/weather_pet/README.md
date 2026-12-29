# Weather Pet

A virtual pet that lives in your real weather.

- Rain, drizzle, snow, fog and wind are drawn over the garden; the ground turns
  white when snow is lying.
- The pet goes indoors for thunderstorms, heavy rain, the night and weather that
  is too cold for it - the window then shows the sky outside.
- Each pet has its own comfort range (the penguin loves frost, the lizard loves
  heat; the turtle and the penguin enjoy rain).
- A thought bubble warns of a change in the next three hours: rain, snow or a
  storm coming, the rain stopping, or the temperature moving by 4 degrees or more.

Weather data by [Open-Meteo.com](https://open-meteo.com/) (CC BY 4.0), no key needed.

## Images

Everything in `images/` is built by `python3 tools/make_assets.py` from the
original Virtual Pets artwork:

- `ground_<season>_<sun>.png` - the garden with its trees lifted out and the
  tree and house shadows redrawn for six positions of the sun
- `trees_<season>_<n>.webp` - the trees alone, still or swaying in the wind
- `<pet>_walkl.webp`, `<pet>_idle_snow.webp`, `<pet>_sleep_snow.webp` - walking
  to the left and dusted with snow, derived from the original animations
- pinwheel, sunflower, snowman, puddle and butterfly - new props

## Image attribution

Based on [Virtual Pets](../virtualpets) by frame-shift.

**Environments** are © 2024 by [Franuka](https://franuka.itch.io/), licensed under
[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

**Animals** are © 2024 by [Elthen](https://elthen.itch.io/), licensed under
[CC BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/) with
[supplement permissions](https://www.patreon.com/posts/licensing-27430241).
