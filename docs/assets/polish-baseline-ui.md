# UI baseline (before the polish pass)

Screenshots at 1280x720, rendering on, taken before any UI change (`docs/assets/polish-baseline-ui/`):
`base_title.png`, `base_hub_day.png`, `base_hub_night.png` (hub paused, `apply_time_of_day(0.92)`, night dressing on),
`base_hud_changed.png` (HUD after the peso count changed), `base_pause.png`.

What was there: a static HUD (numbers jump, no feedback, text clock, album as text), a three-button pause menu (no settings, Quit
without a confirm), a title whose buttons only slid an arrow in on hover and whose hover sound could fire twice (mouse and focus),
toasts that stacked, tooltips on the engine default delay, scene-change fades of 0.8 s, in-game transitions of about 1.0 s.
No bus sliders, no persisted settings, no wrap-around focus on the title.
