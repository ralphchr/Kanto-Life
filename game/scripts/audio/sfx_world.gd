class_name SfxWorld
extends RefCounted
## The newer / redesigned sounds, built from SfxVoices: footsteps, street sounds, pog tinks, slammer thuds,
## whistles, the sad trombone, paper / plastic / fabric rustles and the three ambience loops.
## SfxBank calls has(), length(), rate() and build(); build() ADDS into a buffer that is already sized and seeded.

const LOOP_SEC: float = 6.0
const XFADE_SEC: float = 0.3

const IDS: Array[StringName] = [
	&"step_road_1", &"step_road_2", &"step_road_3", &"step_sidewalk_1", &"step_sidewalk_2", &"step_sidewalk_3",
	&"step_grass_1", &"step_grass_2", &"step_grass_3",
	&"door_creak", &"tricycle_pass", &"jeepney_horn", &"ball_bounce", &"chalk_scratch", &"coin_pile", &"bottlecap_pop",
	&"cloth_rustle", &"pog_tink_common", &"pog_tink_uncommon", &"pog_tink_rare", &"pog_tink_legendary",
	&"slam_bigat", &"slam_gilid",
	# redesigned (the old ids stay)
	&"store_bag", &"bunot_shuffle", &"bunot_unfold", &"pila_shuffle", &"bunot_sayang", &"pat_whistle_start", &"pat_whistle_end",
	&"amb_day", &"amb_night", &"amb_videoke",
	&"ui_error", &"ui_coin", &"pat_dash",
	# christmas street: kids singing (no words), a tin-can tambourine, a sparkler
	&"xmas_caroling", &"xmas_tambourine", &"xmas_sparkler",
	# christmas ambience: far carolers, a radio, firecrackers, the chime when the lights come on
	&"xmas_far_carol", &"xmas_radio", &"xmas_firecracker", &"xmas_chime",
]


static func has(id: StringName) -> bool:
	return IDS.has(id)


static func length(id: StringName) -> float:
	var s: String = String(id)
	if s.begins_with("step_"):
		return 0.24
	if s.begins_with("amb_"):
		return LOOP_SEC + XFADE_SEC
	match id:
		&"door_creak":
			return 1.4
		&"tricycle_pass":
			return 3.2
		&"jeepney_horn":
			return 1.3
		&"ball_bounce":
			return 0.7
		&"chalk_scratch":
			return 0.55
		&"coin_pile":
			return 0.9
		&"bottlecap_pop":
			return 0.55
		&"cloth_rustle":
			return 0.3
		&"pog_tink_common":
			return 0.25
		&"pog_tink_uncommon":
			return 0.45
		&"pog_tink_rare":
			return 1.0
		&"pog_tink_legendary":
			return 2.0
		&"slam_bigat":
			return 0.55
		&"slam_gilid":
			return 0.3
		&"store_bag":
			return 0.7
		&"bunot_shuffle":
			return 0.9
		&"bunot_unfold":
			return 0.75
		&"pila_shuffle":
			return 1.1
		&"bunot_sayang":
			return 2.6
		&"pat_whistle_start", &"pat_whistle_end":
			return 0.7
		&"ui_error", &"ui_coin":
			return 0.5
		&"pat_dash":
			return 0.26
		&"xmas_caroling":
			return 3.2
		&"xmas_tambourine":
			return 0.7
		&"xmas_sparkler":
			return 1.6
		&"xmas_far_carol":
			return 4.0
		&"xmas_radio":
			return 3.2
		&"xmas_firecracker":
			return 2.0
		&"xmas_chime":
			return 1.8
	return 1.0


## Sample rate: ambience is band-limited, so it is built at a lower rate (faster to generate, smaller).
static func rate(id: StringName) -> float:
	match id:
		&"amb_day", &"amb_night":
			return 11025.0
		&"amb_videoke":
			return 8000.0
	return 22050.0


static func _p(a: Array) -> PackedFloat32Array:
	return PackedFloat32Array(a)


static func build(id: StringName, b: PackedFloat32Array) -> void:
	var s: String = String(id)
	if s.begins_with("step_"):
		_step(s.get_slice("_", 1), b)
		return
	match id:
		&"xmas_caroling":
			_caroling(b)
		&"xmas_far_carol":
			_caroling(b)
			SfxVoices.lowpass(b, 0.25)
			SfxVoices.reverb(b, 0.7)
		&"xmas_radio":
			_radio(b)
		&"xmas_firecracker":
			for k: int in range(7):
				var pop_at: float = 0.1 + SfxVoices.rng.randf() * 1.5
				SfxVoices.bandnoise(b, pop_at, 0.03, 0.9, 2500.0, 900.0, 0.8, 0.0005, 0.012)
				SfxVoices.modal(b, pop_at, _p([140.0, 320.0]), _p([1.0, 0.5]), _p([0.05, 0.03]), 0.5)
			SfxVoices.lowpass(b, 0.4)
		&"xmas_chime":
			var rise: Array = [1568.0, 1976.0, 2349.0, 2637.0]
			for k: int in range(rise.size()):
				SfxVoices.ding(b, 0.0 + k * 0.2, float(rise[k]), 0.5 - k * 0.07, 0.35)
		&"xmas_tambourine":
			for k: int in range(5):
				var t0: float = float(k) * 0.07
				SfxVoices.modal(b, t0, _p([5200.0, 6900.0, 8300.0]), _p([1.0, 0.7, 0.5]), _p([0.05, 0.04, 0.03]), 0.4 - k * 0.04)
				SfxVoices.bandnoise(b, t0, 0.05, 0.3, 6000.0, 7000.0, 1.0, 0.002, 0.03)
			SfxVoices.modal(b, 0.0, _p([420.0, 880.0]), _p([1.0, 0.4]), _p([0.04, 0.03]), 0.3)
		&"xmas_sparkler":
			for k: int in range(46):
				var t1: float = SfxVoices.rng.randf() * 1.4
				SfxVoices.bandnoise(b, t1, 0.012, 0.2 + 0.4 * SfxVoices.rng.randf(), 4000.0 + SfxVoices.rng.randf() * 3000.0, 6000.0, 1.0, 0.001, 0.006)
			SfxVoices.bandnoise(b, 0.0, 1.5, 0.08, 3500.0, 3000.0, 0.8, 0.1, 0.5)
		&"door_creak":
			_door_creak(b)
		&"tricycle_pass":
			_tricycle(b)
		&"jeepney_horn":
			SfxVoices.brass(b, 0.0, 0.2, 0.5, 392.0, 392.0, 1500.0, 2300.0, 0.0, 0.004, 3.0)
			SfxVoices.brass(b, 0.0, 0.2, 0.5, 494.0, 494.0, 1500.0, 2300.0, 0.0, 0.004, 3.0)
			SfxVoices.brass(b, 0.3, 0.7, 0.5, 392.0, 380.0, 1500.0, 2400.0, 0.0, 0.004, 3.0)
			SfxVoices.brass(b, 0.3, 0.7, 0.5, 494.0, 480.0, 1500.0, 2400.0, 0.0, 0.004, 3.0)
			SfxVoices.bandnoise(b, 0.3, 0.7, 0.05, 1200.0, 1200.0, 1.0, 0.02, 0.0, 1)
		&"ball_bounce":
			var t: float = 0.0
			var amp: float = 1.0
			var gap: float = 0.3
			for k: int in range(4):
				SfxVoices.modal(b, t, _p([180.0 + k * 12.0, 380.0, 700.0]), _p([0.8, 1.0, 0.5]), _p([0.05, 0.03, 0.02]), amp)
				SfxVoices.bandnoise(b, t, 0.012, amp * 0.5, 700.0, 900.0, 1.0, 0.001, 0.005)
				t += gap
				gap *= 0.62
				amp *= 0.5
		&"chalk_scratch":
			var c: PackedFloat32Array = SfxVoices.buf(0.45)
			SfxVoices.bandnoise(c, 0.0, 0.42, 0.7, 2600.0, 4300.0, 2.2, 0.03, 0.0, 1)
			var r: float = SfxVoices.rng.randf() * TAU
			for i: int in range(c.size()):
				var tt: float = float(i) / SfxVoices.sr
				c[i] *= clampf(0.55 + 0.55 * sin(TAU * 68.0 * tt + 3.0 * sin(TAU * 9.0 * tt + r)), 0.0, 1.0)
			SfxVoices.mix(b, c, 0.02)
		&"coin_pile":
			SfxVoices.modal(b, 0.0, _p([310.0, 700.0]), _p([1.0, 0.5]), _p([0.04, 0.025]), 0.5)
			for k: int in range(15):
				var t0: float = pow(SfxVoices.rng.randf(), 1.6) * 0.5
				SfxVoices.ding(b, t0, 2800.0 + SfxVoices.rng.randf() * 1900.0, 0.25 + 0.5 * SfxVoices.rng.randf(), 0.03 + SfxVoices.rng.randf() * 0.05)
		&"bottlecap_pop":
			SfxVoices.bandnoise(b, 0.0, 0.14, 0.5, 5200.0, 4200.0, 0.8, 0.01, 0.05)
			SfxVoices.modal(b, 0.1, _p([390.0, 780.0]), _p([1.0, 0.4]), _p([0.035, 0.015]), 0.9)
			SfxVoices.ding(b, 0.115, 2500.0, 0.5, 0.05)
			for k: int in range(4):
				SfxVoices.ding(b, 0.22 + k * 0.05 + k * k * 0.012, 3300.0 - k * 120.0, 0.35 / (k + 1.0), 0.03)
		&"cloth_rustle":
			SfxVoices.bandnoise(b, 0.0, 0.22, 0.7, 600.0, 1500.0, 0.8, 0.04, 0.0, 1)
			SfxVoices.bandnoise(b, 0.1, 0.16, 0.4, 900.0, 600.0, 0.8, 0.03, 0.0, 1)
		&"pog_tink_common":
			SfxVoices.modal(b, 0.0, _p([1180.0, 2430.0]), _p([1.0, 0.5]), _p([0.022, 0.012]), 0.9)
			SfxVoices.bandnoise(b, 0.0, 0.01, 0.3, 2000.0, 2000.0, 1.0, 0.001, 0.004)
		&"pog_tink_uncommon":
			SfxVoices.modal(b, 0.0, _p([1900.0, 4050.0, 6300.0]), _p([1.0, 0.6, 0.3]), _p([0.05, 0.03, 0.015]), 0.9)
			SfxVoices.bandnoise(b, 0.0, 0.01, 0.25, 4500.0, 4500.0, 1.0, 0.001, 0.004)
		&"pog_tink_rare":
			SfxVoices.modal(b, 0.0, _p([2600.0, 2634.0, 3900.0, 3948.0, 5600.0]), _p([1.0, 0.8, 0.5, 0.4, 0.3]), _p([0.3, 0.3, 0.2, 0.2, 0.12]), 0.8)
			for i: int in range(b.size()):
				b[i] *= 0.65 + 0.35 * sin(TAU * 11.0 * float(i) / SfxVoices.sr)
		&"pog_tink_legendary":
			for k: int in range(3):
				SfxVoices.fm_bell(b, k * 0.045, SfxVoices.hz(84.0 + [0, 4, 7][k]), 0.5, 0.35, 1.41, 1.8)
			SfxVoices.ding(b, 0.0, 3136.0, 0.25, 0.3)
			SfxVoices.reverb(b, 0.35, 1.5, 0.4, 0.8)
		&"slam_bigat":
			SfxVoices.modal(b, 0.0, _p([48.0, 70.0, 115.0, 230.0, 340.0, 620.0]), _p([1.0, 0.8, 0.6, 0.5, 0.6, 0.4]), _p([0.09, 0.07, 0.05, 0.04, 0.04, 0.025]), 1.0)
			SfxVoices.bandnoise(b, 0.0, 0.06, 0.5, 700.0, 300.0, 1.0, 0.002, 0.02)
			SfxVoices.modal(b, 0.0, _p([900.0, 1600.0]), _p([0.3, 0.2]), _p([0.01, 0.006]), 0.5)
		&"slam_gilid":
			SfxVoices.modal(b, 0.0, _p([160.0, 1250.0, 2300.0, 3800.0]), _p([0.8, 1.0, 0.7, 0.4]), _p([0.03, 0.012, 0.008, 0.005]), 1.0)
			SfxVoices.bandnoise(b, 0.0, 0.03, 0.6, 3000.0, 3000.0, 1.0, 0.001, 0.008)
		&"store_bag":
			_bag(b)
		&"bunot_shuffle":
			_riffle(b)
		&"bunot_unfold":
			_unfold(b)
		&"pila_shuffle":
			_shuffle(b)
		&"bunot_sayang":
			SfxVoices.brass(b, 0.0, 0.42, 0.5, 233.0, 228.0, 450.0, 1700.0)
			SfxVoices.brass(b, 0.5, 0.42, 0.5, 220.0, 216.0, 450.0, 1700.0)
			SfxVoices.brass(b, 1.0, 0.42, 0.5, 208.0, 204.0, 450.0, 1700.0)
			SfxVoices.brass(b, 1.5, 1.0, 0.5, 196.0, 135.0, 500.0, 2000.0, 5.5, 0.03)
			SfxVoices.echo(b, 0.06, 0.22)
		&"pat_whistle_start":
			_whistle(b, 0.02, 0.5, 2350.0, 2450.0)
		&"pat_whistle_end":
			_whistle(b, 0.02, 0.17, 2400.0, 2400.0)
			_whistle(b, 0.27, 0.36, 2400.0, 2150.0)
		&"ui_error":  # a soft double "bonk" instead of a buzzer
			for k: int in range(2):
				var f: float = 262.0 if k == 0 else 208.0
				SfxVoices.modal(b, k * 0.13, _p([f, f * 2.01, f * 3.2]), _p([1.0, 0.4, 0.15]), _p([0.09, 0.05, 0.03]), 0.9)
				SfxVoices.bandnoise(b, k * 0.13, 0.01, 0.2, 900.0, 900.0, 1.0, 0.001, 0.004)
		&"ui_coin":
			SfxVoices.ding(b, 0.0, 1976.0, 0.6, 0.07)
			SfxVoices.ding(b, 0.07, 2637.0, 0.6, 0.2)
		&"pat_dash":  # quick footfalls and a rush of air
			SfxVoices.bandnoise(b, 0.0, 0.24, 0.5, 500.0, 1800.0, 1.2, 0.03, 0.0, 1)
			for k: int in range(3):
				SfxVoices.modal(b, 0.015 + k * 0.08, _p([120.0, 260.0]), _p([1.0, 0.4]), _p([0.025, 0.015]), 0.7)
		&"amb_day":
			_amb_day(b)
		&"amb_night":
			_amb_night(b)
		&"amb_videoke":
			_karaoke(b, 0.5, 0.45, 0.8, 0.3)
			SfxVoices.lowpass(b, 0.6)  # as if heard through a wall
			SfxVoices.echo(b, 0.045, 0.3)


# ------------------------------------------------------------------ footsteps and street

static func _step(kind: String, b: PackedFloat32Array) -> void:
	var r: RandomNumberGenerator = SfxVoices.rng
	var j: float = 0.9 + r.randf() * 0.2
	var toe_t: float = 0.055 + r.randf() * 0.018  # heel strike at 0.0, toe slap ~55-73 ms later
	match kind:
		"road":  # asphalt: warm heel thud + body resonance + toe slap + granular gravel crunch
			SfxVoices.modal(b, 0.0, _p([78.0 * j, 155.0 * j, 310.0 * j]), _p([1.0, 0.55, 0.25]), _p([0.045, 0.028, 0.015]), 0.85)
			SfxVoices.modal(b, toe_t, _p([110.0 * j, 240.0 * j]), _p([0.7, 0.4]), _p([0.028, 0.016]), 0.65)
			SfxVoices.bandnoise(b, 0.004, 0.11, 0.45, 1100.0 * j, 2400.0 * j, 1.4, 0.004, 0.035)
			for k: int in range(6 + r.randi() % 4):
				var gt: float = 0.015 + r.randf() * 0.14
				var gf: float = 2000.0 + r.randf() * 2600.0
				SfxVoices.bandnoise(b, gt, 0.010, 0.55, gf, gf * 1.15, 2.8, 0.0015, 0.004)
		"sidewalk":  # concrete: crisp heel tap + body thump + sharp sandal toe slap
			SfxVoices.modal(b, 0.0, _p([115.0 * j, 520.0 * j, 1280.0 * j]), _p([0.85, 0.6, 0.35]), _p([0.032, 0.016, 0.010]), 0.8)
			SfxVoices.modal(b, toe_t, _p([165.0 * j, 860.0 * j, 1850.0 * j, 3200.0 * j]), _p([0.7, 0.9, 0.55, 0.25]), _p([0.025, 0.015, 0.010, 0.006]), 0.9)
			SfxVoices.bandnoise(b, toe_t, 0.028, 0.38, 3200.0 * j, 2600.0 * j, 1.3, 0.001, 0.008)
		_:  # grass: muted low heel thud + wide swishy brush + subtle blade crackle
			SfxVoices.modal(b, 0.0, _p([68.0 * j, 125.0 * j]), _p([0.8, 0.35]), _p([0.04, 0.025]), 0.42)
			SfxVoices.bandnoise(b, 0.0, 0.18, 0.65, 550.0 * j, 1750.0 * j, 0.85, 0.025, 0.06, 1)
			SfxVoices.bandnoise(b, toe_t, 0.12, 0.42, 950.0 * j, 2200.0 * j, 1.1, 0.015, 0.04, 1)
			for k: int in range(4):
				SfxVoices.bandnoise(b, 0.02 + r.randf() * 0.13, 0.007, 0.22, 3400.0 + r.randf() * 1400.0, 3800.0, 2.2, 0.001, 0.003)


static func _door_creak(b: PackedFloat32Array) -> void:
	var r: RandomNumberGenerator = SfxVoices.rng
	var ping: PackedFloat32Array = SfxVoices.buf(0.06)
	SfxVoices.modal(ping, 0.0, _p([620.0, 1250.0, 1900.0]), _p([1.0, 0.6, 0.3]), _p([0.012, 0.009, 0.006]), 1.0)
	var t: float = 0.05
	while t < 1.05:
		var u: float = (t - 0.05) / 1.0
		var f: float = 0.85 + 0.5 * sin(PI * u)  # the hinge's resonance sweeps up and back
		SfxVoices.mix(b, SfxVoices.resample(ping, f), t, pow(sin(PI * u), 0.7) * (0.5 + 0.5 * r.randf()))
		t += 1.0 / (lerpf(30.0, 85.0, sin(PI * 0.5 * u)) * (1.0 + (r.randf() - 0.5) * 0.3))
	SfxVoices.modal(b, 1.15, _p([480.0, 1100.0]), _p([1.0, 0.5]), _p([0.02, 0.012]), 0.5)
	SfxVoices.bandnoise(b, 1.15, 0.01, 0.3, 2000.0, 2000.0, 1.0, 0.001, 0.004)


static func _tricycle(b: PackedFloat32Array) -> void:
	var r: RandomNumberGenerator = SfxVoices.rng
	var putt: PackedFloat32Array = SfxVoices.buf(0.1)
	SfxVoices.modal(putt, 0.0, _p([88.0, 176.0, 352.0, 700.0]), _p([1.0, 0.7, 0.4, 0.15]), _p([0.03, 0.02, 0.012, 0.006]), 1.0)
	SfxVoices.bandnoise(putt, 0.0, 0.04, 0.5, 900.0, 900.0, 1.0, 0.001, 0.01)
	var t: float = 0.1
	while t < 2.95:
		var d: float = t - 1.5
		var shift: float = 0.1 * tanh(-d / 0.4)  # Doppler: higher and faster while approaching
		var gain: float = 0.12 + exp(-(d / 0.9) * (d / 0.9))
		SfxVoices.mix(b, SfxVoices.resample(putt, 1.0 + shift), t, gain * (0.85 + 0.3 * r.randf()))
		t += 1.0 / (24.0 * (1.0 + shift))
	var rattle: PackedFloat32Array = SfxVoices.buf(3.0)
	SfxVoices.bandnoise(rattle, 0.0, 2.9, 0.12, 450.0, 600.0, 1.0, 0.2, 0.0, 1)
	SfxVoices.mix(b, rattle, 0.1)


static func _bag(b: PackedFloat32Array) -> void:  # plastic bag: dense bright crackle, a few big crinkles
	var r: RandomNumberGenerator = SfxVoices.rng
	SfxVoices.bandnoise(b, 0.0, 0.62, 0.25, 2500.0, 4500.0, 0.8, 0.03, 0.0, 1)
	SfxVoices.bandnoise(b, 0.0, 0.12, 0.3, 320.0, 320.0, 1.0, 0.01, 0.05)
	for k: int in range(42):
		var t: float = pow(r.randf(), 0.8) * 0.58
		SfxVoices.bandnoise(b, t, 0.006 + r.randf() * 0.02, 0.4 + 0.6 * r.randf(), 3500.0 + r.randf() * 3500.0, 4500.0, 1.5, 0.001, 0.004)


static func _riffle(b: PackedFloat32Array) -> void:  # folded paper lots riffled: fast regular flaps
	var r: RandomNumberGenerator = SfxVoices.rng
	var t: float = 0.02
	var gap: float = 0.04
	while t < 0.75:
		SfxVoices.modal(b, t, _p([1100.0 + r.randf() * 300.0, 2300.0]), _p([1.0, 0.5]), _p([0.004, 0.003]), 0.5 + 0.5 * r.randf())
		SfxVoices.bandnoise(b, t, 0.01, 0.4, 2400.0, 2400.0, 1.0, 0.001, 0.004)
		t += gap
		gap = maxf(gap * 0.95, 0.017)
	SfxVoices.bandnoise(b, 0.0, 0.8, 0.12, 1500.0, 3000.0, 1.0, 0.05, 0.0, 1)


static func _unfold(b: PackedFloat32Array) -> void:  # paper opening: slow sparse crackle, then a soft flatten
	var r: RandomNumberGenerator = SfxVoices.rng
	for k: int in range(9):
		var t: float = 0.02 + k * 0.03 + r.randf() * 0.02
		SfxVoices.bandnoise(b, t, 0.015 + r.randf() * 0.025, 0.7, 1800.0 + r.randf() * 1200.0, 2600.0, 2.0, 0.002, 0.01)
	SfxVoices.bandnoise(b, 0.3, 0.2, 0.5, 800.0, 2500.0, 0.8, 0.05, 0.0, 1)
	for k: int in range(5):
		SfxVoices.bandnoise(b, 0.34 + k * 0.045, 0.012, 0.5, 2200.0, 2200.0, 2.0, 0.001, 0.006)
	SfxVoices.modal(b, 0.52, _p([210.0]), _p([1.0]), _p([0.03]), 0.3)


static func _shuffle(b: PackedFloat32Array) -> void:  # feet and fabric shuffling in a line
	var r: RandomNumberGenerator = SfxVoices.rng
	for k: int in range(6):
		var t: float = 0.02 + k * 0.17 + r.randf() * 0.03
		SfxVoices.bandnoise(b, t, 0.13, 0.6 + 0.2 * r.randf(), 400.0, 900.0, 0.7, 0.04, 0.0, 1)
		if k % 2 == 0:
			SfxVoices.modal(b, t + 0.03, _p([110.0]), _p([1.0]), _p([0.02]), 0.3)


static func _whistle(b: PackedFloat32Array, t0: float, dur: float, f0: float, f1: float) -> void:  # soft pea whistle
	var i0: int = int(t0 * SfxVoices.sr)
	var n: int = mini(int(dur * SfxVoices.sr), b.size() - i0)
	var ph: float = 0.0
	var na: int = int(0.04 * SfxVoices.sr)
	var nr: int = int(0.07 * SfxVoices.sr)
	for i: int in range(n):
		var t: float = float(i) / SfxVoices.sr
		var f: float = lerpf(f0, f1, float(i) / n) * (1.0 + 0.012 * sin(TAU * 30.0 * t))
		ph += TAU * f / SfxVoices.sr
		var am: float = 1.0 - 0.3 * (0.5 + 0.5 * sin(TAU * 30.0 * t))  # the pea
		var g: float = 1.0
		if i < na:
			g = float(i) / na
		elif i > n - nr:
			g = float(n - i) / nr
		b[i0 + i] += (sin(ph) + 0.1 * sin(2.0 * ph)) * am * g * 0.5
	SfxVoices.bandnoise(b, t0, dur, 0.2, f0, f1, 4.0, 0.04, 0.0, 1)
	var k: float = 0.0
	while k < dur - 0.03:
		SfxVoices.modal(b, t0 + k, _p([1800.0]), _p([1.0]), _p([0.003]), 0.15)
		k += 1.0 / 30.0


# ------------------------------------------------------------------ ambience loops (6 s + 0.3 s crossfade tail)

static func _amb_day(b: PackedFloat32Array) -> void:
	var r: RandomNumberGenerator = SfxVoices.rng
	var sr: float = SfxVoices.sr
	var y1: float = 0.0
	var y2: float = 0.0
	for i: int in range(b.size()):
		var x: float = r.randf() * 2.0 - 1.0
		y1 += 0.03 * (x - y1)
		y2 += 0.25 * (x - y2)
		var t: float = float(i) / sr
		b[i] = (y1 * 0.35 + (y2 - y1) * 0.5) * (0.6 + 0.4 * sin(TAU * 0.37 * t))
	# far-off chatter: a few syllables, voiced, softened
	var syl: Array[PackedFloat32Array] = []
	for v: StringName in [&"a", &"o", &"e", &"u"]:
		var s: PackedFloat32Array = SfxVoices.buf(0.3)
		var f0: float = 115.0 + r.randf() * 100.0
		SfxVoices.vowel(s, 0.0, 0.25, 0.5, f0, f0 * (0.85 + r.randf() * 0.3), v, 0.05, 0.09, 4.0, 0.01, 0.15)
		SfxVoices.lowpass(s, 0.6)
		syl.append(s)
	for start: float in [0.4, 2.2, 4.1]:
		var t: float = start
		for k: int in range(3 + r.randi() % 3):
			SfxVoices.mix(b, syl[r.randi() % 4], t, 0.5 + 0.5 * r.randf())
			t += 0.2 + r.randf() * 0.12
		t += 0.5
	# tricycle going by (distant)
	var putt: PackedFloat32Array = SfxVoices.buf(0.12)
	SfxVoices.modal(putt, 0.0, _p([88.0, 176.0, 352.0]), _p([1.0, 0.7, 0.4]), _p([0.03, 0.02, 0.012]), 1.0)
	var t: float = 1.1
	while t < 3.7:
		var d: float = t - 2.4
		var shift: float = 0.08 * tanh(-d / 0.4)
		SfxVoices.mix(b, SfxVoices.resample(putt, 1.0 + shift), t, 0.45 * exp(-(d / 0.9) * (d / 0.9)) * (0.85 + 0.3 * r.randf()))
		t += 1.0 / (22.0 * (1.0 + shift))
	# birds
	for ev: Array in [[0.5, 3, 3300.0], [2.75, 2, 4100.0], [5.0, 4, 3700.0]]:
		for k: int in range(int(ev[1])):
			var f: float = float(ev[2]) * (0.92 + r.randf() * 0.16)
			SfxVoices.chirp(b, float(ev[0]) + k * (0.13 + r.randf() * 0.05), 0.07 + r.randf() * 0.04, 0.35, f, f * (1.2 if k % 2 == 0 else 0.8), 0.08)
	# a distant radio
	var radio: PackedFloat32Array = SfxVoices.buf(2.0)
	var k2: int = 0
	for m: int in [67, 69, 72, 69, 64, 67]:
		SfxVoices.fm_bell(radio, k2 * 0.3, SfxVoices.hz(float(m)), 0.4, 0.2, 1.0, 1.2)
		k2 += 1
	SfxVoices.bandnoise(radio, 0.0, 1.9, 0.05, 1400.0, 1400.0, 0.6, 0.1, 0.0, 1)
	SfxVoices.lowpass(radio, 0.35)
	SfxVoices.mix(b, radio, 3.9, 0.6)


static func _amb_night(b: PackedFloat32Array) -> void:
	var r: RandomNumberGenerator = SfxVoices.rng
	var sr: float = SfxVoices.sr
	var y: float = 0.0
	for i: int in range(b.size()):
		y += 0.02 * ((r.randf() * 2.0 - 1.0) - y)
		b[i] = y * 0.5
	# crickets: pulses grouped into chirps. cricket A: 3-pulse chirps, B: longer trill, C: far and faint
	for cr: Array in [[4000.0, 0.6, 3, 34.0, 0.0, 0.3], [4450.0, 0.86, 7, 46.0, 0.2, 0.2], [3700.0, 1.2, 4, 28.0, 0.5, 0.12]]:
		var chirp_buf: PackedFloat32Array = SfxVoices.buf(float(cr[2]) / float(cr[3]) + 0.03)
		var w: float = TAU * float(cr[0]) / sr
		for p: int in range(int(cr[2])):
			var i0: int = int(p / float(cr[3]) * sr)
			var pn: int = int(0.011 * sr)
			for i: int in range(pn):
				if i0 + i < chirp_buf.size():
					chirp_buf[i0 + i] += sin(w * i) * sin(PI * float(i) / pn)
		var t: float = float(cr[4])
		while t < b.size() / sr - 0.2:
			SfxVoices.mix(b, chirp_buf, t, float(cr[5]))
			t += float(cr[1])
	# dogs: a close-ish pair of barks and a far answer
	var bark: PackedFloat32Array = SfxVoices.buf(0.3)
	SfxVoices.vowel(bark, 0.0, 0.17, 0.6, 340.0, 215.0, &"o", 0.008, 0.06, 5.0, 0.0, 0.2, 1.0, 5.0)
	SfxVoices.bandnoise(bark, 0.0, 0.05, 0.25, 900.0, 600.0, 1.0, 0.002, 0.015)
	SfxVoices.lowpass(bark, 0.45)
	var far: PackedFloat32Array = SfxVoices.resample(bark, 0.8)
	SfxVoices.lowpass(far, 0.3)
	for t0: float in [1.2, 1.55]:
		SfxVoices.mix(b, bark, t0, 0.9)
	for t0: float in [3.0, 3.5, 4.0]:
		SfxVoices.mix(b, far, t0, 0.45)
	# videoke bleeding in from a few houses away
	var old: float = SfxVoices.sr
	SfxVoices.sr = 5512.5
	var bleed: PackedFloat32Array = SfxVoices.buf(2.4)
	_karaoke(bleed, 0.5, 0.6, 0.0, 0.0, 6)
	SfxVoices.lowpass(bleed, 0.4)
	SfxVoices.sr = old
	SfxVoices.mix(b, SfxVoices.resample(bleed, 0.5), 3.2, 0.25)


## A karaoke track: a sung melody (formant vocal), plucked chords, a bass note per beat pair and crowd claps.
## note_limit cuts the melody short (for the faint bleed in the night loop).
static func _karaoke(b: PackedFloat32Array, vocal: float, backing: float, claps: float, t_start: float, note_limit: int = 12) -> void:
	var r: RandomNumberGenerator = SfxVoices.rng
	var notes: Array = [67, 69, 72, 69, 67, 64, 67, 69, 72, 76, 74, 72]
	var lens: Array = [1, 1, 2, 1, 1, 2, 1, 1, 2, 1, 1, 2]
	var vowels: Array[StringName] = [&"a", &"o", &"a", &"e"]
	var t: float = t_start + 0.1
	for k: int in range(mini(note_limit, notes.size())):
		var d: float = int(lens[k]) * 0.33
		var f: float = SfxVoices.hz(float(int(notes[k]) - 7))
		SfxVoices.vowel(b, t, d * 0.95, vocal, f, f, vowels[k % 4], 0.03, 0.06, 5.5, 0.018, 0.08)
		t += d
	if backing > 0.0:
		var roots: Array = [48, 53, 48, 55]
		for bar: int in range(4):
			var t0: float = t_start + 0.1 + bar * 1.32
			var root: int = int(roots[bar])
			SfxVoices.modal(b, t0, _p([SfxVoices.hz(float(root)), SfxVoices.hz(float(root + 12))]), _p([1.0, 0.4]), _p([0.25, 0.12]), backing * 0.7)
			SfxVoices.modal(b, t0 + 0.66, _p([SfxVoices.hz(float(root)), SfxVoices.hz(float(root + 12))]), _p([1.0, 0.4]), _p([0.2, 0.1]), backing * 0.5)
			for m: int in [0, 4, 7]:
				SfxVoices.pluck(b, t0 + 0.33, SfxVoices.hz(float(root + 24 + m)), backing * 0.25, 0.2, 0.5)
	if claps > 0.0:
		for k: int in range(8):
			var tc: float = t_start + 0.66 * (1.0 + k * 1.5) + r.randf() * 0.04
			for c: int in range(3):
				SfxVoices.bandnoise(b, tc + c * (0.008 + r.randf() * 0.01), 0.03, claps * 0.7, 1500.0, 1500.0, 1.2, 0.001, 0.015)


## Three kids humming a little made-up tune on "la" and "oh" (an original melody, no words).
static func _caroling(b: PackedFloat32Array) -> void:
	var tune: Array = [392.0, 440.0, 494.0, 587.0, 494.0, 440.0, 392.0, 330.0, 392.0]
	var vowels: Array[StringName] = [&"a", &"o", &"a", &"o", &"a", &"o", &"a", &"o", &"a"]
	for voice: int in range(3):
		var lift: float = [1.0, 1.0, 2.0][voice]
		var late: float = voice * 0.03
		for k: int in range(tune.size()):
			var f: float = float(tune[k]) * lift
			SfxVoices.vowel(b, late + k * 0.33, 0.3, 0.22, f, f, vowels[k], 0.04, 0.08, 5.5 + voice, 0.015)


## A small radio in a far window: a made-up little jingle on thin plucks, with the highs and lows cut off and a hiss.
static func _radio(b: PackedFloat32Array) -> void:
	var tune: Array = [72.0, 76.0, 79.0, 76.0, 74.0, 77.0, 81.0, 77.0, 76.0, 79.0, 84.0, 79.0]
	var voice: PackedFloat32Array = SfxVoices.buf(3.0)
	for k: int in range(tune.size()):
		SfxVoices.pluck(voice, k * 0.24, SfxVoices.hz(float(tune[k])), 0.6, 0.25, 0.8)
	SfxVoices.bandnoise(voice, 0.0, 3.0, 0.03, 3000.0, 3000.0, 0.7, 0.2, 0.0)
	SfxVoices.lowpass(voice, 0.35)
	SfxVoices.highpass(voice, 0.25)
	SfxVoices.mix(b, voice, 0.0)
