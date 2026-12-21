class_name MusicScoreExtra
extends RefCounted
## Additional original 16-bar playlist tracks for Kanto Life (CC0 1.0 Universal, composed for this project).
## Each track uses the shared MusicScore builder helpers and MusicVoices instruments (no downloaded audio).
## Every bar is 4/4 (8 eighth notes). Keep melodies distinct in key, tempo, feel and instrumentation.

const SH_LIGHT: Array = [[0.0, 0.42], [0.5, 0.2], [1.0, 0.35], [1.5, 0.2], [2.0, 0.42], [2.5, 0.2], [3.0, 0.35], [3.5, 0.2]]
const SH_OFF: Array = [[0.5, 0.3], [1.5, 0.35], [2.5, 0.3], [3.5, 0.38]]
const STRUM_SOFT: Array = [[0.0, 1], [1.5, -1], [2.0, 1], [3.5, -1]]
const STRUM_BOUNCE: Array = [[0.0, 1], [0.5, -1], [1.0, 1], [2.0, 1], [2.5, -1], [3.0, 1], [3.5, -1]]
const STRUM_LILT: Array = [[0.0, 1], [1.0, 1], [1.5, -1], [2.5, -1], [3.0, 1]]

const IDS: Array[StringName] = [
	&"bgm_title_parol",
	&"bgm_title_simbang",
	&"bgm_morning_pandesal",
	&"bgm_morning_hamog",
	&"bgm_afternoon_siesta",
	&"bgm_afternoon_taho",
	&"bgm_afternoon_banderitas",
	&"bgm_evening_dapithapon",
	&"bgm_evening_parol",
	&"bgm_evening_merienda",
	&"bgm_night_carol",
	&"bgm_night_bituin",
	&"bgm_pogs_taya",
	&"bgm_pogs_hataw",
	&"bgm_patintero_habol",
	&"bgm_patintero_linya",
	&"bgm_store_tingi",
	&"bgm_store_sukli",
	&"bgm_bunot_swerte",
	&"bgm_bunot_papel",
	&"bgm_bunot_premyo",
	&"bgm_loading",
]


static func meta(id: StringName) -> Dictionary:
	match id:
		&"bgm_title_parol":
			return {"bpm": 108.0, "bars": 16, "swing": 0.56, "tail": 0.0, "loop": true, "key": "G major", "form": "A(1-8) B(9-16), parol glow"}
		&"bgm_title_simbang":
			return {"bpm": 96.0, "bars": 16, "swing": 0.54, "tail": 0.0, "loop": true, "key": "F major", "form": "A(1-8) B(9-16), dawn bells"}
		&"bgm_morning_pandesal":
			return {"bpm": 106.0, "bars": 16, "swing": 0.58, "tail": 0.0, "loop": true, "key": "G major", "form": "A(1-8) A'(9-16), sunny walk"}
		&"bgm_morning_hamog":
			return {"bpm": 94.0, "bars": 16, "swing": 0.56, "tail": 0.0, "loop": true, "key": "D major", "form": "A(1-8) B(9-16), morning breeze"}
		&"bgm_afternoon_siesta":
			return {"bpm": 90.0, "bars": 16, "swing": 0.60, "tail": 0.0, "loop": true, "key": "F major", "form": "A(1-8) B(9-16), warm hammock"}
		&"bgm_afternoon_taho":
			return {"bpm": 110.0, "bars": 16, "swing": 0.58, "tail": 0.0, "loop": true, "key": "C major", "form": "A(1-8) B(9-16), cheerful stroll"}
		&"bgm_afternoon_banderitas":
			return {"bpm": 102.0, "bars": 16, "swing": 0.56, "tail": 0.0, "loop": true, "key": "G major", "form": "A(1-8) B(9-16), swaying street"}
		&"bgm_evening_dapithapon":
			return {"bpm": 88.0, "bars": 16, "swing": 0.58, "tail": 0.0, "loop": true, "key": "Bb major", "form": "A(1-8) B(9-16), golden sunset"}
		&"bgm_evening_parol":
			return {"bpm": 94.0, "bars": 16, "swing": 0.56, "tail": 0.0, "loop": true, "key": "F major", "form": "A(1-8) B(9-16), lantern dusk"}
		&"bgm_evening_merienda":
			return {"bpm": 98.0, "bars": 16, "swing": 0.58, "tail": 0.0, "loop": true, "key": "D major", "form": "A(1-8) B(9-16), amber hour"}
		&"bgm_night_carol":
			return {"bpm": 86.0, "bars": 16, "swing": 0.56, "tail": 0.0, "loop": true, "key": "G major", "form": "A(1-8) B(9-16), quiet carol"}
		&"bgm_night_bituin":
			return {"bpm": 82.0, "bars": 16, "swing": 0.54, "tail": 0.0, "loop": true, "key": "F major", "form": "A(1-8) B(9-16), starry lullaby"}
		&"bgm_pogs_taya":
			return {"bpm": 124.0, "bars": 16, "swing": 0.52, "tail": 0.0, "loop": true, "key": "D minor", "form": "A(1-8) B(9-16), sneaky duel"}
		&"bgm_pogs_hataw":
			return {"bpm": 130.0, "bars": 16, "swing": 0.50, "tail": 0.0, "loop": true, "key": "E minor", "form": "A(1-8) B(9-16), fast showdown"}
		&"bgm_patintero_habol":
			return {"bpm": 124.0, "bars": 16, "swing": 0.52, "tail": 0.0, "loop": true, "key": "C major", "form": "A(1-8) B(9-16), playful tag"}
		&"bgm_patintero_linya":
			return {"bpm": 128.0, "bars": 16, "swing": 0.50, "tail": 0.0, "loop": true, "key": "D major", "form": "A(1-8) B(9-16), chalk line"}
		&"bgm_store_tingi":
			return {"bpm": 114.0, "bars": 16, "swing": 0.56, "tail": 0.0, "loop": true, "key": "C major", "form": "A(1-8) B(9-16), corner shop"}
		&"bgm_store_sukli":
			return {"bpm": 118.0, "bars": 16, "swing": 0.54, "tail": 0.0, "loop": true, "key": "Bb major", "form": "A(1-8) B(9-16), jingling coins"}
		&"bgm_bunot_swerte":
			return {"bpm": 108.0, "bars": 16, "swing": 0.54, "tail": 0.0, "loop": true, "key": "A minor", "form": "A(1-8) B(9-16), lucky mystery"}
		&"bgm_bunot_papel":
			return {"bpm": 104.0, "bars": 16, "swing": 0.52, "tail": 0.0, "loop": true, "key": "G minor", "form": "A(1-8) B(9-16), paper suspense"}
		&"bgm_bunot_premyo":
			return {"bpm": 116.0, "bars": 16, "swing": 0.56, "tail": 0.0, "loop": true, "key": "C major", "form": "A(1-8) B(9-16), bright prize"}
		&"bgm_loading":
			return {"bpm": 96.0, "bars": 16, "swing": 0.54, "tail": 0.0, "loop": true, "key": "F major", "form": "A(1-8) B(9-16), warm loading anticipation"}
	return {}


static func build(id: StringName) -> void:
	match id:
		&"bgm_title_parol": _title_parol()
		&"bgm_title_simbang": _title_simbang()
		&"bgm_morning_pandesal": _morning_pandesal()
		&"bgm_morning_hamog": _morning_hamog()
		&"bgm_afternoon_siesta": _afternoon_siesta()
		&"bgm_afternoon_taho": _afternoon_taho()
		&"bgm_afternoon_banderitas": _afternoon_banderitas()
		&"bgm_evening_dapithapon": _evening_dapithapon()
		&"bgm_evening_parol": _evening_parol()
		&"bgm_evening_merienda": _evening_merienda()
		&"bgm_night_carol": _night_carol()
		&"bgm_night_bituin": _night_bituin()
		&"bgm_pogs_taya": _pogs_taya()
		&"bgm_pogs_hataw": _pogs_hataw()
		&"bgm_patintero_habol": _patintero_habol()
		&"bgm_patintero_linya": _patintero_linya()
		&"bgm_store_tingi": _store_tingi()
		&"bgm_store_sukli": _store_sukli()
		&"bgm_bunot_swerte": _bunot_swerte()
		&"bgm_bunot_papel": _bunot_papel()
		&"bgm_bunot_premyo": _bunot_premyo()
		&"bgm_loading": _loading()


# ---- Title / menu

static func _title_parol() -> void:
	var ch: Array = MusicScore._chart("G Em C D7 | G Em Am7 D7 | C D Bm7 Em | Am7 D7 G D7")
	var a: String = "B4.2 D5.2 G5.2 F#5.2 | E5.2 D5.2 B4.4 | C5.2 E5.2 G5.2 E5.2 | F#5.4 r.2 D5.2"
	var b: String = "G5.2 A5.2 B5.2 A5.2 | G5.2 E5.2 B4.4 | C5.2 E5.2 A5.2 G5.2 | F#5.6 r.2"
	var c: String = "E5.3 G5.1 C6.2 B5.2 | A5.3 F#5.1 D5.4 | D5.2 G5.2 B5.2 G5.2 | E5.2 D5.2 B4.4"
	var d: String = "C5.2 E5.2 G5.2 F#5.2 | E5.2 D5.2 C5.2 A4.2 | G5.4 D5.4 | r.4 D5.2 F#5.2"
	MusicScore._mel(MusicVoices.BANDURRIA, 0, a + " | " + b, 0.78)
	MusicScore._mel(MusicVoices.BELL, 0, a + " | " + b, 0.32, 12)
	MusicScore._mel(MusicVoices.KALIMBA, 8, c + " | " + d, 0.85)
	MusicScore._mel(MusicVoices.BELL, 8, c + " | " + d, 0.28, 12)
	MusicScore._arp(MusicVoices.GUITAR, ch, 0, 16, [0, 2, 1, 2, 3, 2, 1, 2], 0.5, 0.45, 48)
	MusicScore._walk(MusicVoices.BASS, ch, 0, 16, 0.72, 1)
	MusicScore._pad(ch, 8, 16, 0.42, 55)
	MusicScore._jingle(0, 16, [1.0, 3.0], 0.65, 1)
	MusicScore._music_box(ch, 0, 16, 0.32)
	MusicScore._dyn([[0, 8, 0.9, 1.0], [8, 16, 1.05, 0.92]])


static func _title_simbang() -> void:
	var ch: Array = MusicScore._chart("Fmaj7 Dm7 Bbmaj7 C7 | Fmaj7 Am7 Gm7 C7 | Bbmaj7 C Am7 Dm7 | Gm7 C7 Fmaj7 C7")
	var a: String = "C5.4 F5.2 A5.2 | G5.2 F5.2 D5.4 | D5.2 F5.2 A5.2 G5.2 | E5.6 r.2"
	var b: String = "C5.2 F5.2 A5.2 C6.2 | A5.2 G5.2 E5.4 | G5.2 A5.2 Bb5.2 A5.2 | G5.6 r.2"
	var c: String = "D6.3 C6.1 Bb5.2 A5.2 | G5.3 A5.1 G5.4 | C6.2 Bb5.2 A5.2 G5.2 | F5.4 D5.4"
	var d: String = "G5.2 F5.2 D5.2 F5.2 | E5.2 G5.2 C6.2 Bb5.2 | A5.6 r.2 | G5.4 E5.4"
	MusicScore._mel(MusicVoices.KALIMBA, 0, a + " | " + b, 0.82)
	MusicScore._mel(MusicVoices.SOFTBELL, 0, a + " | " + b, 0.38, 12, true, 1.2)
	MusicScore._mel(MusicVoices.MARIMBA, 8, c + " | " + d, 0.78)
	MusicScore._mel(MusicVoices.BELL, 8, c + " | " + d, 0.25, 12)
	MusicScore._arp(MusicVoices.GUITAR, ch, 0, 16, [0, 1, 2, 3, 2, 1, 2, 3], 0.5, 0.42, 48)
	MusicScore._walk(MusicVoices.BASS, ch, 0, 16, 0.68, 1)
	MusicScore._pad(ch, 0, 16, 0.48, 53)
	MusicScore._jingle(0, 16, [2.0], 0.5, 2)
	MusicScore._add(MusicVoices.GONG, 32.0, 4.0, 53.0, 0.38)
	MusicScore._dyn([[0, 8, 0.85, 0.98], [8, 16, 1.05, 0.88]])


# ---- Street morning

static func _morning_pandesal() -> void:
	var ch: Array = MusicScore._chart("G D Em C | G D G D7 | C G Am7 D | G Em Am7 D7")
	var a: String = "D5.2 G5.1 A5.1 B5.2 G5.2 | A5.2 F#5.2 D5.4 | E5.2 G5.1 A5.1 B5.2 A5.2 | G5.4 r.2 E5.2"
	var b: String = "D5.2 G5.1 B5.1 D6.2 B5.2 | A5.2 F#5.2 D5.2 F#5.2 | G5.4 B5.2 G5.2 | A5.6 r.2"
	var c: String = "C6.2 B5.1 A5.1 G5.2 E5.2 | B5.2 A5.1 G5.1 D5.4 | A5.2 G5.1 F#5.1 E5.2 G5.2 | F#5.4 D5.4"
	var d: String = "G5.2 B5.1 D6.1 B5.2 G5.2 | E5.2 G5.1 B5.1 G5.4 | A5.2 C6.2 B5.2 A5.2 | G5.4 F#5.4"
	MusicScore._mel(MusicVoices.MARIMBA, 0, a + " | " + b, 0.88)
	MusicScore._mel(MusicVoices.BANDURRIA, 8, c + " | " + d, 0.84)
	MusicScore._mel(MusicVoices.KALIMBA, 8, c + " | " + d, 0.28, 12)
	MusicScore._strum(MusicVoices.UKE, ch, 0, 16, STRUM_LILT, 0.56, 55)
	MusicScore._walk(MusicVoices.BASS, ch, 0, 16, 0.78, 0)
	MusicScore._hits(MusicVoices.SHAKER, 0.0, 0, 16, SH_LIGHT)
	MusicScore._jingle(0, 16, [1.0, 3.0], 0.55, 2)
	MusicScore._dyn([[0, 8, 0.92, 0.98], [8, 16, 1.05, 0.95]])


static func _morning_hamog() -> void:
	var ch: Array = MusicScore._chart("Dmaj7 Bm7 Gmaj7 A7 | Dmaj7 F#m7 Em7 A7 | Gmaj7 A F#m7 Bm7 | Em7 A7 Dmaj7 A7")
	var a: String = "F#5.3 A5.1 D6.2 A5.2 | B5.2 F#5.2 D5.4 | G5.2 B5.2 D6.2 B5.2 | A5.6 r.2"
	var b: String = "F#5.2 A5.2 C#6.2 A5.2 | A5.2 F#5.2 C#5.4 | E5.2 G5.2 B5.2 G5.2 | A5.6 r.2"
	var c: String = "B5.3 D6.1 B5.2 G5.2 | A5.3 C#6.1 A5.4 | A5.2 F#5.2 C#6.2 A5.2 | B5.4 F#5.4"
	var d: String = "G5.2 B5.2 A5.2 G5.2 | E5.2 G5.2 A5.2 C#6.2 | D6.6 r.2 | C#6.4 A5.4"
	MusicScore._mel(MusicVoices.KALIMBA, 0, a + " | " + b, 0.84)
	MusicScore._mel(MusicVoices.GUITAR, 0, a + " | " + b, 0.3, 0, false, 1.1)
	MusicScore._mel(MusicVoices.MARIMBA, 8, c + " | " + d, 0.8)
	MusicScore._arp(MusicVoices.GUITAR, ch, 0, 16, [0, 2, 1, 3, 2, 1, 0, 2], 0.5, 0.44, 50)
	MusicScore._walk(MusicVoices.BASS, ch, 0, 16, 0.7, 1)
	MusicScore._pad(ch, 8, 16, 0.38, 50)
	MusicScore._sparkle(ch, 0, 16, 2, 74, 0.42, [[3.0, 2, 0], [3.5, 3, 0]])
	MusicScore._dyn([[0, 8, 0.88, 0.96], [8, 16, 1.02, 0.9]])


# ---- Street afternoon

static func _afternoon_siesta() -> void:
	var ch: Array = MusicScore._chart("Fmaj7 Gm7 Am7 Bbmaj7 | Am7 Dm7 Gm7 C7 | Bbmaj7 Am7 Gm7 Fmaj7 | Gm7 C7 Fmaj7 C7")
	var a: String = "A5.4 G5.2 F5.2 | G5.4 D5.4 | E5.2 G5.2 C6.2 A5.2 | Bb5.6 r.2"
	var b: String = "A5.4 E5.4 | F5.2 A5.2 D6.2 A5.2 | G5.4 Bb5.2 A5.2 | G5.6 r.2"
	var c: String = "F5.2 Bb5.2 D6.2 Bb5.2 | C6.4 A5.4 | Bb5.2 A5.2 G5.2 F5.2 | A5.6 r.2"
	var d: String = "D5.2 G5.2 Bb5.2 G5.2 | E5.2 G5.2 C6.4 | A5.4 F5.4 | G5.6 r.2"
	MusicScore._mel(MusicVoices.GUITAR, 0, a + " | " + b, 0.84, 0, false, 1.15)
	MusicScore._mel(MusicVoices.SOFTBELL, 8, c + " | " + d, 0.72, 0, true, 1.25)
	MusicScore._mel(MusicVoices.KALIMBA, 8, c + " | " + d, 0.48)
	MusicScore._strum(MusicVoices.UKE, ch, 0, 16, STRUM_SOFT, 0.46, 53)
	MusicScore._walk(MusicVoices.BASS, ch, 0, 16, 0.68, 1)
	MusicScore._pad(ch, 0, 16, 0.36, 53)
	MusicScore._hits(MusicVoices.SHAKER, 0.0, 0, 16, SH_OFF)
	MusicScore._dyn([[0, 8, 0.86, 0.92], [8, 16, 0.96, 0.84]])


static func _afternoon_taho() -> void:
	var ch: Array = MusicScore._chart("C G7 Am F | C F G7 C | F G Em Am | Dm7 G7 C G7")
	var a: String = "G5.2 E5.1 G5.1 C6.2 G5.2 | B5.2 G5.2 D5.4 | A5.2 E5.1 A5.1 C6.2 A5.2 | F5.4 r.2 A5.2"
	var b: String = "G5.2 E5.1 G5.1 C6.2 E5.2 | F5.2 A5.2 C6.2 A5.2 | B5.2 G5.2 D6.2 B5.2 | C6.6 r.2"
	var c: String = "A5.2 C6.1 D6.1 C6.2 A5.2 | B5.2 D6.1 E6.1 D6.2 B5.2 | G5.2 B5.2 E6.2 D6.2 | C6.4 A5.4"
	var d: String = "F5.2 A5.2 D6.2 C6.2 | B5.2 G5.2 D5.2 F5.2 | E5.2 G5.2 C6.4 | B5.4 G5.4"
	MusicScore._mel(MusicVoices.BANDURRIA, 0, a + " | " + b, 0.86)
	MusicScore._mel(MusicVoices.MARIMBA, 8, c + " | " + d, 0.88)
	MusicScore._mel(MusicVoices.BELL, 8, c + " | " + d, 0.22, 12)
	MusicScore._strum(MusicVoices.UKE, ch, 0, 16, STRUM_BOUNCE, 0.54, 55)
	MusicScore._walk(MusicVoices.BASS, ch, 0, 16, 0.8, 0)
	MusicScore._hits(MusicVoices.SHAKER, 0.0, 0, 16, SH_LIGHT)
	MusicScore._hits(MusicVoices.WOOD, 76.0, 8, 16, [[1.0, 0.4], [3.0, 0.4]])
	MusicScore._jingle(0, 16, [1.0, 3.0], 0.55, 2)
	MusicScore._dyn([[0, 8, 0.94, 1.0], [8, 16, 1.08, 0.96]])


static func _afternoon_banderitas() -> void:
	var ch: Array = MusicScore._chart("G C G D7 | Em C Am7 D7 | C D Bm7 Em | Am7 D7 G D7")
	var a: String = "G5.3 B5.1 D6.2 B5.2 | C6.3 G5.1 E5.4 | G5.2 B5.2 A5.2 G5.2 | F#5.6 r.2"
	var b: String = "E5.3 G5.1 B5.2 G5.2 | E5.2 G5.2 C6.2 G5.2 | A5.2 E5.2 C6.2 A5.2 | F#5.6 r.2"
	var c: String = "G5.2 C6.2 E6.2 C6.2 | D6.2 A5.2 F#5.4 | F#5.2 B5.2 D6.2 B5.2 | G5.4 E5.4"
	var d: String = "C6.2 A5.2 E5.2 G5.2 | F#5.2 A5.2 D6.2 C6.2 | B5.6 r.2 | A5.4 F#5.4"
	MusicScore._mel(MusicVoices.MARIMBA, 0, a + " | " + b, 0.84)
	MusicScore._mel(MusicVoices.BANDURRIA, 8, c + " | " + d, 0.82)
	MusicScore._strum(MusicVoices.UKE, ch, 0, 16, STRUM_LILT, 0.54, 55)
	MusicScore._walk(MusicVoices.BASS, ch, 0, 16, 0.76, 0)
	MusicScore._hits(MusicVoices.SHAKER, 0.0, 0, 16, SH_LIGHT)
	MusicScore._sparkle(ch, 0, 16, 2, 79, 0.45, [[2.5, 0, 0], [3.5, 2, 0]])
	MusicScore._jingle(8, 16, [1.0, 3.0], 0.65, 1)
	MusicScore._dyn([[0, 8, 0.9, 0.98], [8, 16, 1.06, 0.94]])


# ---- Street evening / golden hour

static func _evening_dapithapon() -> void:
	var ch: Array = MusicScore._chart("Bbmaj7 Gm7 Ebmaj7 F7 | Bbmaj7 Dm7 Cm7 F7 | Ebmaj7 F Dm7 Gm7 | Cm7 F7 Bbmaj7 F7")
	var a: String = "D5.4 F5.2 Bb5.2 | A5.2 G5.2 D5.4 | Eb5.2 G5.2 Bb5.2 G5.2 | F5.6 r.2"
	var b: String = "F5.2 Bb5.2 D6.2 Bb5.2 | A5.2 F5.2 D5.4 | G5.2 Eb5.2 C6.2 Bb5.2 | A5.6 r.2"
	var c: String = "Bb5.4 G5.2 Eb5.2 | C6.4 A5.4 | A5.2 F5.2 D6.2 C6.2 | Bb5.6 r.2"
	var d: String = "G5.2 Eb5.2 C5.2 Eb5.2 | F5.2 A5.2 C6.4 | Bb5.4 F5.4 | A5.6 r.2"
	MusicScore._mel(MusicVoices.GUITAR, 0, a + " | " + b, 0.82, 0, false, 1.15)
	MusicScore._mel(MusicVoices.SOFTBELL, 0, a + " | " + b, 0.3, 12, true, 1.3)
	MusicScore._mel(MusicVoices.KALIMBA, 8, c + " | " + d, 0.8)
	MusicScore._arp(MusicVoices.GUITAR, ch, 0, 16, [0, 2, 1, 2, 3, 2, 1, 2], 0.5, 0.42, 46)
	MusicScore._walk(MusicVoices.BASS, ch, 0, 16, 0.7, 1)
	MusicScore._pad(ch, 0, 16, 0.5, 50)
	MusicScore._add(MusicVoices.GONG, 32.0, 4.0, 46.0, 0.35)
	MusicScore._dyn([[0, 8, 0.88, 0.96], [8, 16, 1.0, 0.86]])


static func _evening_parol() -> void:
	var ch: Array = MusicScore._chart("F Dm7 Bb C7 | Am7 Dm7 Gm7 C7 | Bb C Am7 Dm7 | Gm7 C7 F C7")
	var a: String = "A5.3 C6.1 A5.2 F5.2 | F5.3 A5.1 D5.4 | Bb5.2 A5.2 G5.2 F5.2 | G5.6 r.2"
	var b: String = "C6.3 A5.1 E5.4 | A5.2 G5.2 F5.2 D5.2 | G5.2 Bb5.2 A5.2 G5.2 | E5.6 r.2"
	var c: String = "D6.2 C6.2 Bb5.2 F5.2 | C6.2 Bb5.2 A5.2 G5.2 | C6.2 A5.2 E5.2 A5.2 | F5.6 r.2"
	var d: String = "G5.2 A5.2 Bb5.2 G5.2 | C6.2 Bb5.2 G5.2 E5.2 | F5.4 A5.4 | G5.6 r.2"
	MusicScore._mel(MusicVoices.MARIMBA, 0, a + " | " + b, 0.76)
	MusicScore._mel(MusicVoices.BELL, 0, a + " | " + b, 0.36, 12)
	MusicScore._mel(MusicVoices.KALIMBA, 8, c + " | " + d, 0.82)
	MusicScore._arp(MusicVoices.GUITAR, ch, 0, 16, [0, 1, 2, 3, 2, 1, 2, 1], 0.5, 0.42, 48)
	MusicScore._walk(MusicVoices.BASS, ch, 0, 16, 0.68, 1)
	MusicScore._pad(ch, 0, 16, 0.44, 53)
	MusicScore._music_box(ch, 8, 16, 0.38)
	MusicScore._jingle(0, 16, [3.0], 0.52, 2)
	MusicScore._dyn([[0, 8, 0.88, 0.96], [8, 16, 1.04, 0.88]])


static func _evening_merienda() -> void:
	var ch: Array = MusicScore._chart("D Bm7 G A7 | F#m7 Bm7 Em7 A7 | G A F#m7 Bm7 | Em7 A7 D A7")
	var a: String = "A5.2 F#5.2 D5.2 F#5.2 | B5.2 F#5.2 D5.4 | B5.2 G5.2 D6.2 B5.2 | A5.6 r.2"
	var b: String = "C#6.2 A5.2 F#5.4 | B5.2 A5.2 F#5.2 D5.2 | E5.2 G5.2 B5.2 A5.2 | C#6.6 r.2"
	var c: String = "D6.2 B5.2 G5.2 B5.2 | C#6.2 A5.2 E5.4 | A5.2 F#5.2 C#6.2 A5.2 | B5.6 r.2"
	var d: String = "G5.2 B5.2 D6.2 B5.2 | A5.2 G5.2 E5.2 G5.2 | F#5.4 D5.4 | E5.6 r.2"
	MusicScore._mel(MusicVoices.KALIMBA, 0, a + " | " + b, 0.84)
	MusicScore._mel(MusicVoices.GUITAR, 8, c + " | " + d, 0.8, 0, false, 1.1)
	MusicScore._strum(MusicVoices.UKE, ch, 0, 16, STRUM_SOFT, 0.44, 50)
	MusicScore._walk(MusicVoices.BASS, ch, 0, 16, 0.72, 1)
	MusicScore._pad(ch, 8, 16, 0.4, 50)
	MusicScore._hits(MusicVoices.SHAKER, 0.0, 0, 16, SH_OFF)
	MusicScore._dyn([[0, 8, 0.9, 0.96], [8, 16, 1.0, 0.88]])


# ---- Street night

static func _night_carol() -> void:
	var ch: Array = MusicScore._chart("Em7 Cmaj7 Am7 B7 | Em7 Cmaj7 Am7 D7 | Gmaj7 Em7 Cmaj7 D7 | Am7 D7 Gmaj7 D7")
	var a: String = "B4.4 E5.2 G5.2 | F#5.4 E5.4 | C5.2 E5.2 A5.2 G5.2 | F#5.6 r.2"
	var b: String = "B4.4 G5.2 F#5.2 | E5.4 C5.4 | A4.2 C5.2 E5.2 G5.2 | F#5.6 r.2"
	var c: String = "B5.4 A5.2 G5.2 | G5.4 E5.4 | E5.2 G5.2 C6.2 B5.2 | A5.6 r.2"
	var d: String = "C6.2 B5.2 A5.2 E5.2 | F#5.4 D5.4 | B4.4 G5.4 | F#5.6 r.2"
	MusicScore._mel(MusicVoices.SOFTBELL, 0, a + " | " + b, 0.78, 0, true, 1.3)
	MusicScore._mel(MusicVoices.BELL, 8, c + " | " + d, 0.52, 0, false, 1.15)
	MusicScore._arp(MusicVoices.GUITAR, ch, 0, 16, [0, 2, 1, 3], 1.0, 0.36, 48)
	MusicScore._walk(MusicVoices.BASS, ch, 0, 16, 0.62, 1)
	MusicScore._pad(ch, 0, 16, 0.54, 52)
	MusicScore._music_box(ch, 0, 16, 0.44)
	MusicScore._jingle(0, 16, [0.0], 0.4, 4)
	MusicScore._dyn([[0, 8, 0.82, 0.9], [8, 16, 0.95, 0.8]])


static func _night_bituin() -> void:
	var ch: Array = MusicScore._chart("Dm7 Bbmaj7 Gm7 A7 | Dm7 Bbmaj7 C7 Fmaj7 | Bbmaj7 Gm7 C7 Am7 | Dm7 Gm7 A7 Dm7")
	var a: String = "A5.4 F5.2 D5.2 | F5.4 Bb4.4 | G5.4 E5.2 D5.2 | E5.6 r.2"
	var b: String = "A5.4 G5.2 F5.2 | D5.4 F5.4 | G5.4 E5.2 C5.2 | F5.6 r.2"
	var c: String = "Bb5.4 A5.2 F5.2 | G5.4 D5.4 | G5.4 C6.2 Bb5.2 | A5.6 r.2"
	var d: String = "F5.4 D5.2 A4.2 | Bb4.4 D5.4 | E5.4 C#5.4 | D5.6 r.2"
	MusicScore._mel(MusicVoices.SOFTBELL, 0, a + " | " + b, 0.76, 0, true, 1.35)
	MusicScore._mel(MusicVoices.KALIMBA, 8, c + " | " + d, 0.68)
	MusicScore._mel(MusicVoices.SOFTBELL, 8, c + " | " + d, 0.34, 12, true, 1.35)
	MusicScore._arp(MusicVoices.GUITAR, ch, 0, 16, [0, 1, 2, 1], 1.0, 0.32, 48)
	MusicScore._walk(MusicVoices.BASS, ch, 0, 16, 0.58, 1)
	MusicScore._pad(ch, 0, 16, 0.58, 50)
	MusicScore._sparkle(ch, 0, 16, 4, 74, 0.38, [[0.0, 2, 12], [2.0, 0, 12]])
	MusicScore._dyn([[0, 8, 0.8, 0.88], [8, 16, 0.92, 0.78]])


# ---- Pogs

static func _pogs_taya() -> void:
	var ch: Array = MusicScore._chart("Dm Bb Gm A7 | Dm Bb C A7 | Gm Dm Bb A7 | Gm A7 Dm A7")
	var a: String = "D5.1 r.1 F5.1 r.1 A5.2 G5.2 | F5.2 D5.2 Bb4.4 | G5.1 r.1 Bb5.1 r.1 A5.2 G5.2 | A5.4 r.4"
	var b: String = "D5.1 r.1 F5.1 r.1 A5.2 C6.2 | Bb5.2 F5.2 D5.4 | E5.2 G5.2 C6.2 Bb5.2 | A5.4 r.4"
	var c: String = "Bb5.2 G5.2 D5.2 G5.2 | A5.2 F5.2 D5.4 | D6.2 Bb5.2 F5.2 Bb5.2 | A5.4 C#5.4"
	var d: String = "G5.2 Bb5.2 A5.2 G5.2 | E5.2 G5.2 A5.2 C#6.2 | D6.4 r.2 A5.2 | C#6.4 A5.4"
	MusicScore._mel(MusicVoices.PIZZ, 0, a + " | " + b, 0.92)
	MusicScore._mel(MusicVoices.BANDURRIA, 8, c + " | " + d, 0.88)
	MusicScore._walk(MusicVoices.BASS, ch, 0, 16, 0.85, 2)
	MusicScore._hits(MusicVoices.KICK, 48.0, 0, 16, [[0.0, 0.72], [2.0, 0.65]])
	MusicScore._hits(MusicVoices.WOOD, 78.0, 0, 16, [[1.0, 0.55], [2.5, 0.4], [3.0, 0.58]])
	MusicScore._hits(MusicVoices.RIM, 82.0, 8, 16, [[0.5, 0.35], [1.5, 0.4], [3.5, 0.42]])
	MusicScore._sparkle(ch, 0, 16, 2, 74, 0.35, [[0.0, 0, 12]])
	MusicScore._dyn([[0, 8, 0.95, 1.02], [8, 16, 1.1, 1.18]])


static func _pogs_hataw() -> void:
	var ch: Array = MusicScore._chart("Em C Am B7 | Em G Am B7 | C D Em C | Am B7 Em B7")
	var a: String = "E5.2 G5.1 B5.1 E6.2 B5.2 | C6.2 G5.2 E5.4 | A5.2 C6.1 B5.1 A5.2 G5.2 | F#5.4 r.2 B4.2"
	var b: String = "E5.2 G5.1 B5.1 D6.2 B5.2 | B5.2 G5.2 D5.4 | A5.2 C6.2 B5.2 A5.2 | B5.6 r.2"
	var c: String = "E6.2 C6.2 G5.2 C6.2 | F#6.2 D6.2 A5.4 | G6.2 E6.2 B5.2 E6.2 | C6.4 G5.4"
	var d: String = "A5.2 C6.2 B5.2 A5.2 | F#5.2 A5.2 B5.2 D#6.2 | E6.4 B5.4 | D#6.4 B5.4"
	MusicScore._mel(MusicVoices.BANDURRIA, 0, a + " | " + b, 0.9)
	MusicScore._mel(MusicVoices.BANDURRIA, 8, c + " | " + d, 0.92)
	MusicScore._mel(MusicVoices.BELL, 8, c + " | " + d, 0.28, 0)
	MusicScore._strum(MusicVoices.UKE, ch, 8, 16, STRUM_BOUNCE, 0.48, 52)
	MusicScore._walk(MusicVoices.BASS, ch, 0, 16, 0.88, 2)
	MusicScore._hits(MusicVoices.KICK, 46.0, 0, 16, [[0.0, 0.78], [1.5, 0.48], [2.0, 0.72]])
	MusicScore._hits(MusicVoices.RIM, 84.0, 0, 16, [[1.0, 0.52], [3.0, 0.56], [3.5, 0.4]])
	MusicScore._add(MusicVoices.GONG, 32.0, 3.0, 52.0, 0.42)
	MusicScore._dyn([[0, 8, 0.96, 1.05], [8, 16, 1.12, 1.2]])


# ---- Patintero

static func _patintero_habol() -> void:
	var ch: Array = MusicScore._chart("C Am F G | C Em F G7 | F G Em Am | Dm7 G7 C G7")
	var a: String = "C5.2 E5.1 G5.1 C6.2 G5.2 | A5.2 E5.1 A5.1 C6.4 | A5.2 F5.1 A5.1 C6.2 A5.2 | B5.4 G5.4"
	var b: String = "C6.2 G5.1 E5.1 C5.2 E5.2 | G5.2 B5.1 G5.1 E5.4 | F5.2 A5.2 C6.2 A5.2 | G5.6 r.2"
	var c: String = "F5.2 A5.1 C6.1 F6.2 C6.2 | G5.2 B5.1 D6.1 G6.4 | E6.2 B5.1 G5.1 B5.2 E6.2 | C6.4 A5.4"
	var d: String = "D6.2 A5.2 F5.2 A5.2 | B5.2 G5.2 D5.2 G5.2 | C6.4 G5.4 | B5.4 G5.4"
	MusicScore._mel(MusicVoices.MARIMBA, 0, a + " | " + b, 0.92)
	MusicScore._mel(MusicVoices.BANDURRIA, 8, c + " | " + d, 0.88)
	MusicScore._strum(MusicVoices.UKE, ch, 0, 16, STRUM_BOUNCE, 0.56, 55)
	MusicScore._walk(MusicVoices.BASS, ch, 0, 16, 0.84, 2)
	MusicScore._hits(MusicVoices.KICK, 50.0, 0, 16, [[0.0, 0.65], [2.0, 0.62]])
	MusicScore._hits(MusicVoices.WOOD, 80.0, 0, 16, [[1.0, 0.52], [3.0, 0.52]])
	MusicScore._hits(MusicVoices.SHAKER, 0.0, 0, 16, SH_LIGHT)
	MusicScore._sparkle(ch, 0, 16, 2, 76, 0.42, [[1.5, 1, 0], [3.5, 2, 12]])
	MusicScore._dyn([[0, 8, 0.95, 1.02], [8, 16, 1.1, 1.02]])


static func _patintero_linya() -> void:
	var ch: Array = MusicScore._chart("D A Bm G | D F#m G A7 | G A F#m Bm | Em A7 D A7")
	var a: String = "D5.2 F#5.1 A5.1 D6.2 A5.2 | C#6.2 A5.2 E5.4 | B5.2 F#5.1 B5.1 D6.2 B5.2 | G5.4 r.2 B5.2"
	var b: String = "A5.2 F#5.1 D5.1 F#5.2 A5.2 | C#6.2 A5.1 F#5.1 A5.4 | B5.2 G5.2 D6.2 B5.2 | A5.6 r.2"
	var c: String = "G5.2 B5.1 D6.1 G6.2 D6.2 | E6.2 C#6.2 A5.4 | F#6.2 C#6.2 A5.2 C#6.2 | D6.4 B5.4"
	var d: String = "E6.2 B5.2 G5.2 B5.2 | C#6.2 A5.2 E5.2 A5.2 | D6.4 A5.4 | C#6.4 A5.4"
	MusicScore._mel(MusicVoices.BANDURRIA, 0, a + " | " + b, 0.9)
	MusicScore._mel(MusicVoices.MARIMBA, 8, c + " | " + d, 0.9)
	MusicScore._strum(MusicVoices.UKE, ch, 0, 16, STRUM_BOUNCE, 0.54, 57)
	MusicScore._walk(MusicVoices.BASS, ch, 0, 16, 0.85, 2)
	MusicScore._hits(MusicVoices.KICK, 50.0, 0, 16, [[0.0, 0.68], [2.0, 0.64]])
	MusicScore._hits(MusicVoices.RIM, 82.0, 0, 16, [[1.0, 0.48], [3.0, 0.5]])
	MusicScore._jingle(8, 16, [0.5, 2.5], 0.5, 1)
	MusicScore._dyn([[0, 8, 0.96, 1.04], [8, 16, 1.12, 1.04]])


# ---- Sari-Sari Store

static func _store_tingi() -> void:
	var ch: Array = MusicScore._chart("C G7 Am7 G7 | F C Dm7 G7 | F G7 Em7 Am7 | Dm7 G7 C G7")
	var a: String = "E5.1 r.1 G5.1 r.1 C6.2 A5.2 | G5.2 F5.2 D5.4 | C5.1 r.1 E5.1 r.1 A5.2 G5.2 | F5.4 r.2 D5.2"
	var b: String = "F5.2 A5.1 C6.1 A5.2 F5.2 | E5.2 G5.2 C6.4 | D6.2 C6.2 A5.2 F5.2 | G5.6 r.2"
	var c: String = "A5.2 C6.2 F5.2 A5.2 | B5.2 D6.2 G5.4 | G5.2 B5.2 E6.2 D6.2 | C6.4 A5.4"
	var d: String = "F5.2 A5.2 C6.2 A5.2 | B5.2 G5.2 D5.2 F5.2 | E5.4 C6.4 | B5.4 G5.4"
	MusicScore._mel(MusicVoices.PIZZ, 0, a + " | " + b, 0.88)
	MusicScore._mel(MusicVoices.BELL, 0, a + " | " + b, 0.28, 12)
	MusicScore._mel(MusicVoices.MARIMBA, 8, c + " | " + d, 0.84)
	MusicScore._strum(MusicVoices.UKE, ch, 0, 16, STRUM_LILT, 0.52, 55)
	MusicScore._walk(MusicVoices.BASS, ch, 0, 16, 0.78, 0)
	MusicScore._hits(MusicVoices.SHAKER, 0.0, 0, 16, SH_OFF)
	MusicScore._sparkle(ch, 0, 16, 1, 72, 0.45, [[1.0, 2, 12], [3.0, 1, 12]])
	MusicScore._dyn([[0, 8, 0.92, 0.98], [8, 16, 1.04, 0.94]])


static func _store_sukli() -> void:
	var ch: Array = MusicScore._chart("Bb F7 Gm7 F7 | Eb Bb Cm7 F7 | Eb F7 Dm7 Gm7 | Cm7 F7 Bb F7")
	var a: String = "D5.2 F5.1 Bb5.1 D6.2 Bb5.2 | C6.2 A5.2 F5.4 | G5.2 Bb5.1 D6.1 Bb5.2 G5.2 | A5.6 r.2"
	var b: String = "Eb5.2 G5.2 Bb5.2 G5.2 | F5.2 Bb5.2 D6.4 | C6.2 Bb5.2 G5.2 Eb5.2 | F5.6 r.2"
	var c: String = "G5.2 Bb5.2 Eb6.2 Bb5.2 | A5.2 C6.2 F5.4 | F5.2 A5.2 D6.2 C6.2 | Bb5.4 G5.4"
	var d: String = "Eb5.2 G5.2 C6.2 Bb5.2 | A5.2 F5.2 C5.2 A5.2 | Bb5.4 D6.4 | C6.4 A5.4"
	MusicScore._mel(MusicVoices.KALIMBA, 0, a + " | " + b, 0.86)
	MusicScore._mel(MusicVoices.BANDURRIA, 8, c + " | " + d, 0.84)
	MusicScore._strum(MusicVoices.UKE, ch, 0, 16, STRUM_BOUNCE, 0.5, 58)
	MusicScore._walk(MusicVoices.BASS, ch, 0, 16, 0.78, 0)
	MusicScore._hits(MusicVoices.WOOD, 82.0, 0, 16, [[1.0, 0.35], [3.0, 0.38]])
	MusicScore._jingle(0, 16, [1.0, 3.0], 0.58, 1)
	MusicScore._dyn([[0, 8, 0.92, 0.98], [8, 16, 1.04, 0.94]])


# ---- Bunot-Bunot

static func _bunot_swerte() -> void:
	var ch: Array = MusicScore._chart("Am F Dm E7 | Am F G E7 | Dm Am F E7 | Dm E7 Am E7")
	var a: String = "A5.1 r.1 E5.1 r.1 C6.2 B5.2 | A5.2 F5.2 C5.4 | D5.1 r.1 F5.1 r.1 A5.2 F5.2 | E5.6 r.2"
	var b: String = "A5.1 r.1 E5.1 r.1 C6.2 E6.2 | C6.2 A5.2 F5.4 | B5.2 G5.2 D6.2 B5.2 | E6.6 r.2"
	var c: String = "F5.2 A5.2 D6.2 C6.2 | C6.2 A5.2 E5.4 | A5.2 F5.2 C6.2 A5.2 | G#5.6 r.2"
	var d: String = "D6.2 C6.2 B5.2 A5.2 | G#5.2 B5.2 E6.2 D6.2 | C6.4 A5.4 | G#5.4 E5.4"
	MusicScore._mel(MusicVoices.PIZZ, 0, a + " | " + b, 0.88)
	MusicScore._mel(MusicVoices.KALIMBA, 0, a + " | " + b, 0.38, 12)
	MusicScore._mel(MusicVoices.KALIMBA, 8, c + " | " + d, 0.86)
	MusicScore._arp(MusicVoices.GUITAR, ch, 0, 16, [0, 2, 1, 2, 3, 2, 1, 2], 0.5, 0.38, 45)
	MusicScore._walk(MusicVoices.BASS, ch, 0, 16, 0.74, 1)
	MusicScore._hits(MusicVoices.WOOD, 80.0, 0, 16, [[0.0, 0.38], [1.0, 0.28], [2.0, 0.42], [3.0, 0.28]])
	MusicScore._sparkle(ch, 0, 16, 2, 76, 0.42, [[3.0, 2, 0], [3.5, 3, 0]])
	MusicScore._dyn([[0, 8, 0.9, 0.98], [8, 16, 1.04, 0.92]])


static func _bunot_papel() -> void:
	var ch: Array = MusicScore._chart("Gm Eb Cm D7 | Gm Eb F D7 | Cm Gm Eb D7 | Cm D7 Gm D7")
	var a: String = "G5.2 Bb5.1 A5.1 G5.2 D5.2 | Eb5.2 G5.2 Bb5.4 | C6.2 Bb5.1 A5.1 G5.2 Eb5.2 | F#5.6 r.2"
	var b: String = "G5.2 D5.1 G5.1 Bb5.2 G5.2 | Bb5.2 G5.2 Eb5.4 | A5.2 F5.2 C6.2 A5.2 | D6.6 r.2"
	var c: String = "Eb6.2 C6.2 G5.2 C6.2 | D6.2 Bb5.2 G5.4 | Bb5.2 G5.2 Eb5.2 G5.2 | F#5.6 r.2"
	var d: String = "C6.2 Bb5.2 A5.2 G5.2 | F#5.2 A5.2 D6.2 C6.2 | Bb5.4 G5.4 | F#5.4 D5.4"
	MusicScore._mel(MusicVoices.PIZZ, 0, a + " | " + b, 0.86)
	MusicScore._mel(MusicVoices.MARIMBA, 8, c + " | " + d, 0.84)
	MusicScore._walk(MusicVoices.BASS, ch, 0, 16, 0.72, 1)
	MusicScore._hits(MusicVoices.RIM, 84.0, 0, 16, [[0.0, 0.4], [1.0, 0.3], [2.0, 0.42], [3.0, 0.3]])
	MusicScore._music_box(ch, 8, 16, 0.36)
	MusicScore._dyn([[0, 8, 0.88, 0.96], [8, 16, 1.02, 0.9]])


static func _bunot_premyo() -> void:
	var ch: Array = MusicScore._chart("C F G7 C | Am7 Dm7 G7 C | F G Em7 Am7 | Dm7 G7 C G7")
	var a: String = "E5.2 G5.1 A5.1 G5.2 C6.2 | A5.2 F5.2 C6.4 | B5.2 G5.1 A5.1 B5.2 D6.2 | C6.6 r.2"
	var b: String = "A5.2 E5.1 A5.1 C6.2 A5.2 | F5.2 A5.2 D6.4 | B5.2 G5.2 D6.2 B5.2 | C6.6 r.2"
	var c: String = "F6.2 C6.2 A5.2 C6.2 | D6.2 B5.2 G5.4 | E6.2 B5.2 G5.2 B5.2 | C6.4 A5.4"
	var d: String = "D6.2 C6.2 A5.2 F5.2 | G5.2 B5.2 D6.2 F6.2 | E6.4 C6.4 | D6.4 B5.4"
	MusicScore._mel(MusicVoices.MARIMBA, 0, a + " | " + b, 0.88)
	MusicScore._mel(MusicVoices.BELL, 0, a + " | " + b, 0.3, 12)
	MusicScore._mel(MusicVoices.KALIMBA, 8, c + " | " + d, 0.86)
	MusicScore._strum(MusicVoices.UKE, ch, 0, 16, STRUM_LILT, 0.52, 55)
	MusicScore._walk(MusicVoices.BASS, ch, 0, 16, 0.78, 0)
	MusicScore._hits(MusicVoices.SHAKER, 0.0, 0, 16, SH_LIGHT)
	MusicScore._sparkle(ch, 0, 16, 1, 79, 0.45, [[2.0, 1, 0], [3.0, 3, 0]])
	MusicScore._jingle(8, 16, [1.0, 3.0], 0.55, 1)
	MusicScore._dyn([[0, 8, 0.92, 1.0], [8, 16, 1.08, 0.96]])


# ---- Loading screen

static func _loading() -> void:
	var ch: Array = MusicScore._chart("Fmaj7 Dm7 Gm7 C7 | Fmaj7 Am7 Bbmaj7 C7 | Bbmaj7 C7 Am7 Dm7 | Gm7 C7 Fmaj7 C7")
	var a: String = "A5.2 C6.2 F6.2 E6.2 | D6.3 C6.1 A5.4 | G5.2 A5.2 Bb5.2 D6.2 | C6.6 r.2"
	var b: String = "A5.2 C6.1 D6.1 F6.2 E6.2 | E6.2 C6.2 A5.4 | D6.2 C6.2 Bb5.2 A5.2 | G5.6 r.2"
	var c: String = "D6.2 F6.2 D6.2 Bb5.2 | C6.2 E6.2 G6.2 E6.2 | C6.2 A5.2 E5.2 A5.2 | D6.6 r.2"
	var d: String = "Bb5.2 D6.2 C6.2 Bb5.2 | A5.2 G5.2 E5.2 G5.2 | F5.4 A5.4 | G5.4 C6.2 r.2"
	MusicScore._mel(MusicVoices.KALIMBA, 0, a + " | " + b, 0.84)
	MusicScore._mel(MusicVoices.BELL, 0, a + " | " + b, 0.28, 12)
	MusicScore._mel(MusicVoices.MARIMBA, 8, c + " | " + d, 0.80)
	MusicScore._mel(MusicVoices.KALIMBA, 8, c + " | " + d, 0.34, 12)
	MusicScore._arp(MusicVoices.GUITAR, ch, 0, 16, [0, 2, 1, 2, 3, 2, 1, 2], 0.5, 0.44, 48)
	MusicScore._pad(ch, 0, 16, 0.42, 53)
	MusicScore._walk(MusicVoices.BASS, ch, 0, 16, 0.68, 1)
	MusicScore._hits(MusicVoices.SHAKER, 0.0, 0, 16, SH_LIGHT, 0.7, 0.85)
	MusicScore._music_box(ch, 0, 8, 0.32)
	MusicScore._sparkle(ch, 8, 16, 2, 77, 0.36, [[2.0, 1, 0], [3.5, 2, 0]])
	MusicScore._dyn([[0, 8, 0.86, 0.96], [8, 16, 1.0, 0.88]])
