# Polish baseline: walking, frame time, screenshots (world pass)

Measured with a SceneTree script, 1280x720, rendering on, before any change. Body height = 1.57 units (kid, 44 px / 28), adult 1.71.

## Walking, before and after

| | Before | After |
|---|---|---|
| Player top speed | 5.0 u/s = 3.18 body heights/s | 2.1 u/s = 1.34 body heights/s |
| Crossing the 36 unit street | 7.2 s | 17.1 s |
| Velocity change | instant | ease in 0.1 s, ease out 0.08 s (3 s run: 1.61 u/s at 0.25 s, 2.100 u/s from 0.5 s, stops with 0.000 coast) |
| Walk FPS (4 frames) | 8 fixed | 8 x speed_scale (0.875 at top speed = 7 fps) |
| Stride (ground per 4-frame cycle) | 5.0 / 2 = 2.5 u (feet skate) | 1.2 u (constant, = 0.76 body heights) |
| Buboy (kid) | 1.6 u/s, 1.02 H/s | 1.3 u/s, 0.83 H/s |
| Tisoy (kid) | 1.3 u/s, 0.83 H/s | 1.0 u/s, 0.64 H/s |
| Ineng (kid) | 1.9 u/s, 1.21 H/s | 1.6 u/s, 1.02 H/s |
| Diagonal speed | 5.0 | 2.100 (normalized, checked) |

## Frame time and hub start (same machine, 3 runs each)

| | Before | After |
|---|---|---|
| Hub start (load + 25 frames) | 2.86, 2.92 s | 2.49, 2.52, 2.65, 2.70, 2.95 s |
| Frame ms, vsync on (9.5 is the vsync floor) | 9.6 to 11.0 | 9.4 to 11.0 |
| Frame ms, vsync off, day / sunset / night | 1.7-2.1 / 1.5-1.6 / 2.2-2.9 | 1.5-1.8 / 1.4-1.8 / 1.1-1.2 |
| Draw calls day / night | 487 / 457 | 365 / 137 |

The "before" run is a copy of the main checkout's `game/` folder; it differs from this branch in the other agents' files only.

## Screenshots

`docs/assets/polish-world/`: `before_*` and `w2_*` (hub at sunset and night, after = `w2`), `closeup_before_vs_w2.png` (left before, right after: three crops at 3 PM, sunset, night),
`cloudsheet.png`, `title_clouds_old/new.png`, `sky_s2_*.png` (hub sky with the camera tilted up, since the shipped camera never sees it), `strip_w1.png` (20 frames of the walk).
