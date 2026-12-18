class_name MusicScore
extends RefCounted
## The hand-written scores of Kanto Life's music. Melodies are text: "E5.3 G5.1 r.2 |" = note name + "." + length in
## eighth notes ("r" = rest, "|" = bar line, checked). C4 = 60. Chord charts are text too: one chord per bar, or
## "Dm7,G7" for two chords in one bar. Everything is written out; the only randomness is the tiny humanization
## that MusicSynth adds. Positions are in beats (quarter notes); MusicSynth turns them into seconds and swings them.
## Each track below has a SECTION MAP in its comment (bars are counted from 1).

# chord qualities: semitones above the root
const QUAL: Dictionary = {
	"": [0, 4, 7], "m": [0, 3, 7], "7": [0, 4, 7, 10], "m7": [0, 3, 7, 10], "maj7": [0, 4, 7, 11],
	"6": [0, 4, 7, 9], "m6": [0, 3, 7, 9], "sus": [0, 5, 7], "dim": [0, 3, 6],
}
const PC: Dictionary = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}

static var _ev: Array = []  # events: [instrument, beat, length in beats, midi, velocity]
static var _bpm: float = 100.0


## Tempo, form and key of a track (no notes), used by the renderer and by the measuring scripts.
static func meta(id: StringName) -> Dictionary:
	match id:
		&"bgm_hub_day":
			return {"bpm": 104.0, "bars": 32, "swing": 0.62, "tail": 0.0, "loop": true, "key": "C major", "form": "A(1-8) A'(9-16) B(17-24) A(25-28) bridge(29-32)"}
		&"bgm_hub_night":
			return {"bpm": 104.0, "bars": 32, "swing": 0.60, "tail": 0.0, "loop": true, "key": "C major", "form": "A(1-8) A'(9-16) B(17-24) A(25-28) bridge(29-32), Am-tinged"}
		&"bgm_store":
			return {"bpm": 128.0, "bars": 32, "swing": 0.54, "tail": 0.0, "loop": true, "key": "F major", "form": "A(1-8) A'(9-16) B(17-24) A(25-28) bridge(29-32)"}
		&"bgm_minigame":
			return {"bpm": 128.0, "bars": 32, "swing": 0.52, "tail": 0.0, "loop": true, "key": "G major", "form": "A(1-8) A'(9-16) B(17-24) A(25-28) bridge(29-32)"}
		&"bgm_pogs":
			return {"bpm": 128.0, "bars": 32, "swing": 0.50, "tail": 0.0, "loop": true, "key": "A minor", "form": "A(1-8) A'(9-16) B(17-24) A(25-28) rising bridge(29-32)"}
		&"bgm_title":
			return {"bpm": 120.0, "bars": 16, "swing": 0.54, "tail": 0.0, "loop": true, "key": "C major", "form": "A(1-8) A'(9-16), the hub melody"}
		&"bgm_story_intro":
			return {"bpm": 112.0, "bars": 5, "swing": 0.5, "tail": 1.6, "loop": false, "key": "C major", "form": "rising motif (1-4), resolve (5)"}
		&"bgm_story_ending":
			return {"bpm": 120.0, "bars": 6, "swing": 0.5, "tail": 2.4, "loop": false, "key": "C major", "form": "build (1-2), band (3-4), finale (5-6), fireworks tail"}
	return MusicScoreExtra.meta(id)


static func events(id: StringName, rng: RandomNumberGenerator) -> Array:
	_ev = []
	_bpm = float(meta(id)["bpm"])
	match id:
		&"bgm_hub_day":
			_hub_day()
		&"bgm_hub_night":
			_hub_night()
		&"bgm_store":
			_store()
		&"bgm_minigame":
			_minigame()
		&"bgm_pogs":
			_pogs()
		&"bgm_title":
			_title()
		&"bgm_story_intro":
			_intro()
		&"bgm_story_ending":
			_ending(rng)
		_:
			MusicScoreExtra.build(id)
	_festive(id)
	return _ev


# ================================================================ the hub melody (C major)
const DAY_A1: String = "E5.3 G5.1 E5.2 D5.2 | C5.3 E5.1 D5.2 C5.2 | A5.3 G5.1 F5.2 E5.2 | D5.4 r.2 B4.1 D5.1"
const DAY_A2: String = "E5.3 G5.1 C6.2 B5.2 | G5.3 E5.1 G5.2 A5.2 | A5.2 G5.2 F5.2 D5.2 | C6.4 r.2 G5.1 E5.1"
const DAY_A1P: String = "E5.2 G5.1 A5.1 G5.2 E5.2 | C6.3 A5.1 G5.2 E5.2 | A5.2 C6.2 A5.2 F5.2 | G5.3 F5.1 D5.2 B4.2"
const DAY_A2P: String = "G5.2 E5.2 C6.4 | B5.3 G5.1 E5.2 G5.2 | A5.2 C6.2 B5.2 D6.2 | C6.6 r.2"
const DAY_B: String = "C6.2 C6.1 D6.1 C6.2 A5.2 | B5.2 B5.1 C6.1 B5.2 G5.2 | G5.2 B5.2 E6.2 D6.2 | C6.4 E6.2 D6.1 C6.1 | " \
	+ "D6.2 D6.1 E6.1 F6.2 D6.2 | D6.2 B5.2 G5.2 B5.2 | C6.2 E6.2 G6.2 E6.2 | E6.1 D6.1 C6.2 Bb5.2 G5.2"
const DAY_BR: String = "A5.3 C6.1 A5.2 F5.2 | Ab5.3 C6.1 Ab5.2 F5.2 | E5.3 G5.1 E5.2 C5.2 | D5.4 r.2 B4.1 D5.1"

const CH_DAY: String = "C Am F G7 C Em Dm7,G7 C | C Am7 Fmaj7 G7 C Em7 Dm7,G7 C | F G Em Am Dm7 G7 C C7 | C Am F G7 | F Fm C/G G7"
const CH_NIGHT: String = "Am7 Fmaj7 Dm7 G Am7 Em7 Fmaj7,G Cmaj7 | Am7 Fmaj7 Dm7 G7 Am7 Em7 Dm7,G7 Cmaj7 | Dm7 Em7 Am7 Am7/G Fmaj7 G Cmaj7 C7 | Am7 Fmaj7 Dm7 G | Fmaj7 Fm Cmaj7/G G7"

const SH_BEATS: Array = [[0.0, 0.5], [0.5, 0.25], [1.0, 0.4], [1.5, 0.25], [2.0, 0.5], [2.5, 0.25], [3.0, 0.4], [3.5, 0.25]]
const STRUM_ISLAND: Array = [[0.0, 1], [1.0, 1], [1.5, -1], [2.5, -1], [3.0, 1], [3.5, -1]]


# bgm_hub_day. C major, 104 bpm, swing. 32 bars.
#  1-4   A   bandurria plays the call (a1), marimba fills in the rest at bar 4
#  5-8   A   marimba answers (a2) with a quiet bandurria behind; kalimba fill at bar 8
#  9-12  A'  bandurria, ornamented, kalimba an octave up; passing chords (Am7, Fmaj7)
#  13-16 A'  marimba answers, kalimba pickup into B
#  17-24 B   new tune (vi-IV feel), gong at bar 17, pad and woodblock join, bell doubles the lead
#  25-28 A   a1 comes home on marimba
#  29-32 bridge  Fm borrowed chord, kalimba + bell lead, nylon guitar arpeggios, V chord leads back to bar 1
static func _hub_day() -> void:
	var ch: Array = _chart(CH_DAY)
	_mel(MusicVoices.BANDURRIA, 0, DAY_A1, 0.85)
	_mel(MusicVoices.MARIMBA, 3, "r.4 F5.1 G5.1 r.2", 0.6)
	_mel(MusicVoices.MARIMBA, 4, DAY_A2, 0.9)
	_mel(MusicVoices.BANDURRIA, 4, DAY_A2, 0.3)
	_mel(MusicVoices.KALIMBA, 7, "r.4 E6.1 G6.1 r.2", 0.5)
	_mel(MusicVoices.BANDURRIA, 8, DAY_A1P, 0.85)
	_mel(MusicVoices.KALIMBA, 8, DAY_A1P, 0.3, 12)
	_mel(MusicVoices.MARIMBA, 12, DAY_A2P, 0.9)
	_mel(MusicVoices.BANDURRIA, 12, DAY_A2P, 0.3)
	_mel(MusicVoices.KALIMBA, 15, "r.6 A5.1 C6.1", 0.5)
	_mel(MusicVoices.BANDURRIA, 16, DAY_B, 0.8)
	_mel(MusicVoices.BELL, 16, DAY_B, 0.22, 12)
	_mel(MusicVoices.MARIMBA, 24, DAY_A1, 0.85)
	_mel(MusicVoices.KALIMBA, 27, "r.4 F5.1 G5.1 r.2", 0.55)
	_mel(MusicVoices.KALIMBA, 28, DAY_BR, 0.8)
	_mel(MusicVoices.BELL, 28, DAY_BR, 0.3, 12)
	_strum(MusicVoices.UKE, ch, 0, 28, STRUM_ISLAND, 0.55, 55)
	_arp(MusicVoices.GUITAR, ch, 28, 32, [0, 2, 1, 2, 3, 2, 1, 2], 0.5, 0.45, 48)
	_walk(MusicVoices.BASS, ch, 0, 32, 0.8, 0)
	_pad(ch, 16, 32, 0.5, 52)
	_hits(MusicVoices.SHAKER, 0.0, 0, 32, SH_BEATS)
	_hits(MusicVoices.WOOD, 79.0, 16, 28, [[1.0, 0.45], [3.0, 0.45]])
	_add(MusicVoices.GONG, 64.0, 4.0, 55.0, 0.5)
	_dyn([[0, 8, 0.92, 0.95], [8, 16, 0.98, 1.0], [16, 24, 1.15, 1.2], [24, 28, 0.95, 0.95], [28, 32, 0.9, 0.8]])


# bgm_hub_night. Same melody, tempo (104) and key (C) as the day, so the two crossfade bar for bar. Slower FEEL:
# the lead is thinned (short notes merged into the one before), soft bell instead of plucks, a pad all the way,
# slow nylon arpeggios, half-note bass, no shaker. Chords lean to the minor side (Am7, Dm7, Fm).
#  1-8 A, 9-16 A', 17-24 B (distant gong at 17), 25-28 A, 29-32 bridge (Fm) - same map as the day.
static func _hub_night() -> void:
	var ch: Array = _chart(CH_NIGHT)
	var sb: int = MusicVoices.SOFTBELL
	_mel(sb, 0, DAY_A1, 0.8, 0, true)
	_mel(sb, 4, DAY_A2, 0.8, 0, true)
	_mel(sb, 8, DAY_A1P, 0.8, 0, true)
	_mel(sb, 12, DAY_A2P, 0.8, 0, true)
	_mel(sb, 16, DAY_B, 0.75, 0, true)
	_mel(sb, 24, DAY_A1, 0.8, 0, true)
	_mel(sb, 28, DAY_BR, 0.75, 0, true)
	_mel(MusicVoices.KALIMBA, 3, "r.4 F5.1 G5.1 r.2", 0.3)
	_mel(MusicVoices.KALIMBA, 7, "r.4 E6.1 G6.1 r.2", 0.3)
	_mel(MusicVoices.KALIMBA, 15, "r.6 A5.1 C6.1", 0.3)
	_mel(MusicVoices.KALIMBA, 27, "r.4 F5.1 G5.1 r.2", 0.3)
	_pad(ch, 0, 32, 0.7, 52)
	_arp(MusicVoices.GUITAR, ch, 0, 32, [0, 2, 1, 2], 1.0, 0.4, 48)
	_walk(MusicVoices.BASS, ch, 0, 32, 0.65, 1)
	for b: int in range(3, 32, 4):
		_add(MusicVoices.WOOD, float(b) * 4.0 + 3.0, 0.2, 72.0, 0.22)
	_add(MusicVoices.GONG, 64.0, 4.0, 52.0, 0.35)
	_dyn([[0, 8, 0.9, 0.95], [8, 16, 0.98, 1.0], [16, 24, 1.1, 1.15], [24, 28, 0.92, 0.9], [28, 32, 0.85, 0.75]])


# bgm_title. The hub melody (bars 1-16 of the day), full band, straighter and a bit faster. Loops.
#  1-4 a1 (bandurria + marimba), 5-8 a2 (marimba answers), 9-12 a1' (+ kalimba, bell), 13-16 a2' (+ bell, pad). Gong at 1 and 9.
static func _title() -> void:
	var ch: Array = _chart("C Am F G7 C Em Dm7,G7 C | C Am7 Fmaj7 G7 C Em7 Dm7,G7 C")
	_mel(MusicVoices.BANDURRIA, 0, DAY_A1, 0.85)
	_mel(MusicVoices.MARIMBA, 0, DAY_A1, 0.45, -12)
	_mel(MusicVoices.MARIMBA, 3, "r.4 F5.1 G5.1 r.2", 0.6)
	_mel(MusicVoices.MARIMBA, 4, DAY_A2, 0.9)
	_mel(MusicVoices.BANDURRIA, 4, DAY_A2, 0.4)
	_mel(MusicVoices.KALIMBA, 7, "r.4 E6.1 G6.1 r.2", 0.55)
	_mel(MusicVoices.BANDURRIA, 8, DAY_A1P, 0.85)
	_mel(MusicVoices.KALIMBA, 8, DAY_A1P, 0.35, 12)
	_mel(MusicVoices.BELL, 8, DAY_A1P, 0.25, 12)
	_mel(MusicVoices.MARIMBA, 12, DAY_A2P, 0.9)
	_mel(MusicVoices.BANDURRIA, 12, DAY_A2P, 0.4)
	_mel(MusicVoices.BELL, 12, DAY_A2P, 0.3, 12)
	_mel(MusicVoices.KALIMBA, 15, "r.6 A5.1 C6.1", 0.5)
	_strum(MusicVoices.UKE, ch, 0, 16, STRUM_ISLAND, 0.6, 55)
	_walk(MusicVoices.BASS, ch, 0, 16, 0.8, 0)
	_pad(ch, 8, 16, 0.45, 52)
	_hits(MusicVoices.KICK, 0.0, 0, 16, [[0.0, 0.6], [2.0, 0.5]])
	_hits(MusicVoices.WOOD, 79.0, 0, 16, [[1.0, 0.4], [3.0, 0.4]])
	_hits(MusicVoices.SHAKER, 0.0, 0, 16, [[0.0, 0.5], [0.5, 0.3], [1.0, 0.45], [1.5, 0.3], [2.0, 0.5], [2.5, 0.3], [3.0, 0.45], [3.5, 0.3]])
	_add(MusicVoices.GONG, 0.0, 4.0, 55.0, 0.45)
	_add(MusicVoices.GONG, 32.0, 4.0, 55.0, 0.4)
	_dyn([[0, 8, 0.95, 1.0], [8, 16, 1.05, 1.15]])


# ================================================================ store (F major)
const ST_A1: String = "A5.1 C6.1 A5.1 F5.1 A5.2 C6.2 | D6.1 C6.1 A5.1 F5.1 D5.2 r.2 | G5.1 Bb5.1 D6.1 Bb5.1 G5.2 A5.2 | G5.2 A5.1 G5.1 E5.2 r.2"
const ST_A2: String = "A5.1 C6.1 A5.1 F5.1 A5.2 C6.2 | E6.1 D6.1 C6.1 A5.1 E5.2 r.2 | D6.2 C6.2 Bb5.1 G5.1 E5.2 | F5.2 A5.1 C6.1 F6.2 r.2"
const ST_A1P: String = "C6.1 A5.1 F5.1 A5.1 C6.2 F6.2 | D6.1 F6.1 A5.1 F5.1 D6.2 r.2 | Bb5.1 D6.1 G6.1 D6.1 Bb5.2 D6.2 | E6.2 D6.1 C6.1 Bb5.2 G5.2"
const ST_A2P: String = "A5.1 C6.1 F6.1 C6.1 A5.2 F6.2 | E6.2 C6.1 A5.1 C6.2 E6.2 | D6.1 F6.1 D6.1 Bb5.1 G5.1 Bb5.1 G5.1 E5.1 | F6.4 C6.2 A5.2"
const ST_B: String = "D6.2 D6.1 F6.1 D6.2 Bb5.2 | D6.2 D6.1 G6.1 D6.2 Bb5.2 | G5.2 Bb5.2 Eb6.2 Bb5.2 | G5.1 C6.1 E6.1 G6.1 E6.2 C6.2 | " \
	+ "A5.2 F5.1 A5.1 C6.2 A5.2 | D6.2 F6.2 A5.2 F5.2 | Bb5.2 D6.2 E6.1 G6.1 E6.1 C6.1 | F6.2 A5.1 C6.1 F6.4"
const ST_BR: String = "D6.3 F6.1 D6.2 Bb5.2 | Db6.3 F6.1 Db6.2 Bb5.2 | C6.3 A5.1 F5.2 A5.2 | G5.2 A5.1 G5.1 E5.2 r.2"
const CH_STORE: String = "F Dm Gm7 C7 F Am Bb,C7 F | F Dm7 Gm7 C7 F Am7 Bb,C7 F | Bb Gm Eb C7 F Dm Gm7,C7 F | F Dm Gm7 C7 | Bb Bbm F/C C7"


# bgm_store. F major, 128 bpm, light swing, jaunty. Kalimba lead, pizzicato chops and walking bass, woodblock, bells.
#  1-4 A kalimba (call) | 5-8 A marimba answers + kalimba | 9-12 A' marimba + kalimba octave up | 13-16 A' bell on top
#  17-24 B (Bb, Gm, Eb borrowed chord, gong at 17) kalimba + bandurria | 25-28 A | 29-32 bridge (Bbm) with pad
static func _store() -> void:
	var ch: Array = _chart(CH_STORE)
	_mel(MusicVoices.KALIMBA, 0, ST_A1, 0.85)
	_mel(MusicVoices.MARIMBA, 4, ST_A2, 0.8)
	_mel(MusicVoices.KALIMBA, 4, ST_A2, 0.5)
	_mel(MusicVoices.MARIMBA, 8, ST_A1P, 0.75)
	_mel(MusicVoices.KALIMBA, 8, ST_A1P, 0.5, 12)
	_mel(MusicVoices.KALIMBA, 12, ST_A2P, 0.8)
	_mel(MusicVoices.BELL, 12, ST_A2P, 0.3, 12)
	_mel(MusicVoices.KALIMBA, 16, ST_B, 0.8)
	_mel(MusicVoices.BANDURRIA, 16, ST_B, 0.35)
	_mel(MusicVoices.BELL, 16, ST_B, 0.25, 12)
	_mel(MusicVoices.KALIMBA, 24, ST_A1, 0.85)
	_mel(MusicVoices.PIZZ, 24, ST_A1, 0.35, 12)
	_mel(MusicVoices.KALIMBA, 28, ST_BR, 0.8)
	_mel(MusicVoices.BELL, 28, ST_BR, 0.3, 12)
	_strum(MusicVoices.PIZZ, ch, 0, 32, [[0.5, 1], [1.5, 1], [2.5, 1], [3.5, 1]], 0.4, 58)
	_walk(MusicVoices.BASS, ch, 0, 32, 0.8, 0)
	_pad(ch, 16, 32, 0.35, 52)
	_hits(MusicVoices.WOOD, 79.0, 0, 32, [[1.0, 0.4], [3.0, 0.4]])
	_hits(MusicVoices.SHAKER, 0.0, 0, 32, SH_BEATS)
	_add(MusicVoices.GONG, 64.0, 4.0, 58.0, 0.4)
	_dyn([[0, 8, 0.92, 0.95], [8, 16, 0.98, 1.0], [16, 24, 1.12, 1.2], [24, 28, 0.95, 0.95], [28, 32, 0.9, 1.0]])


# ================================================================ minigame (G major)
const MG_A1: String = "B5.1 r.1 D6.1 B5.1 G5.2 r.2 | E6.1 r.1 G6.1 E6.1 B5.2 r.2 | C6.1 r.1 E6.1 C6.1 G5.2 E5.2 | F#5.1 A5.1 D6.1 A5.1 F#5.2 A5.2"
const MG_A2: String = "B5.1 r.1 D6.1 B5.1 G5.2 B5.2 | D#6.1 r.1 F#6.1 D#6.1 B5.2 r.2 | C6.2 E6.2 D6.1 C6.1 B5.1 A5.1 | G5.4 r.2 D6.1 G6.1"
const MG_A1P: String = "D6.1 B5.1 G5.1 B5.1 D6.2 G6.2 | E6.1 G6.1 B5.1 E6.1 G6.2 B5.2 | E6.1 G5.1 C6.1 E6.1 G6.2 E6.2 | D6.1 A5.1 F#5.1 A5.1 D6.2 r.2"
const MG_A2P: String = "B5.1 D6.1 G6.1 D6.1 B5.2 G5.2 | F#6.1 D#6.1 B5.1 D#6.1 F#6.2 D#6.2 | E6.2 C6.2 B5.1 A5.1 B5.1 D6.1 | G5.2 B5.1 D6.1 G6.4"
const MG_B: String = "E6.2 E6.1 G6.1 E6.2 C6.2 | F#6.2 F#6.1 A6.1 F#6.2 D6.2 | D6.2 F#6.2 B5.2 D6.2 | E6.2 G6.2 B6.2 G6.2 | " \
	+ "C6.1 E6.1 G6.1 E6.1 C6.2 E6.2 | D6.1 F#6.1 A6.1 F#6.1 D6.2 A5.2 | B5.2 D6.2 G6.4 | A5.1 C6.1 A5.1 F#5.1 D5.2 r.2"
const MG_BR: String = "E6.2 G6.2 C6.2 E6.2 | Eb6.2 G6.2 C6.2 Eb6.2 | D6.2 B5.2 G#5.2 B5.2 | A5.1 C6.1 D6.1 F#6.1 A6.2 r.2"
const CH_MINI: String = "G Em C D G B7 C,D G | G Em C D G B7 C,D G | C D Bm Em C D G D7 | G Em C D | C Cm G,E7 D7"


# bgm_minigame. G major, 128 bpm, straight and cheeky (staccato notes, chromatic slips, a minor-C joke in the bridge).
#  1-4 A marimba | 5-8 A bandurria answers | 9-12 A' (running notes) | 13-16 A' | 17-24 B (pump bass, gong at 17, bell)
#  25-28 A | 29-32 bridge (Cm borrowed, E7 -> D7 turnaround)
static func _minigame() -> void:
	var ch: Array = _chart(CH_MINI)
	_mel(MusicVoices.MARIMBA, 0, MG_A1, 0.9, 0, false, 0.7)
	_mel(MusicVoices.BANDURRIA, 0, MG_A1, 0.3, 0, false, 0.7)
	_mel(MusicVoices.BANDURRIA, 4, MG_A2, 0.85, 0, false, 0.7)
	_mel(MusicVoices.MARIMBA, 4, MG_A2, 0.4, 0, false, 0.7)
	_mel(MusicVoices.MARIMBA, 8, MG_A1P, 0.9, 0, false, 0.75)
	_mel(MusicVoices.KALIMBA, 8, MG_A1P, 0.3, 12, false, 0.75)
	_mel(MusicVoices.BANDURRIA, 12, MG_A2P, 0.85, 0, false, 0.75)
	_mel(MusicVoices.MARIMBA, 12, MG_A2P, 0.5, 0, false, 0.75)
	_mel(MusicVoices.MARIMBA, 16, MG_B, 0.9, 0, false, 0.8)
	_mel(MusicVoices.BANDURRIA, 16, MG_B, 0.5, 0, false, 0.8)
	_mel(MusicVoices.BELL, 16, MG_B, 0.22, 12, false, 0.8)
	_mel(MusicVoices.MARIMBA, 24, MG_A1, 0.9, 0, false, 0.7)
	_mel(MusicVoices.BANDURRIA, 28, MG_BR, 0.85, 0, false, 0.8)
	_mel(MusicVoices.BELL, 28, MG_BR, 0.3, 12, false, 0.8)
	_strum(MusicVoices.UKE, ch, 0, 32, [[0.5, -1], [1.0, 1], [1.5, -1], [2.5, -1], [3.0, 1], [3.5, -1]], 0.55, 55)
	_walk(MusicVoices.BASS, ch, 0, 16, 0.8, 0)
	_walk(MusicVoices.BASS, ch, 16, 24, 0.8, 2)
	_walk(MusicVoices.BASS, ch, 24, 32, 0.8, 0)
	_pad(ch, 16, 24, 0.3, 52)
	_hits(MusicVoices.KICK, 0.0, 0, 32, [[0.0, 0.7], [2.0, 0.6], [2.5, 0.35]])
	_hits(MusicVoices.RIM, 0.0, 0, 32, [[1.0, 0.6], [3.0, 0.6]])
	_hits(MusicVoices.WOOD, 84.0, 0, 32, [[0.5, 0.3], [1.5, 0.3], [2.5, 0.3], [3.5, 0.3]])
	_hits(MusicVoices.SHAKER, 0.0, 0, 32, [[0.0, 0.4], [0.25, 0.2], [0.5, 0.35], [0.75, 0.2], [1.0, 0.4], [1.25, 0.2], [1.5, 0.35], [1.75, 0.2],
		[2.0, 0.4], [2.25, 0.2], [2.5, 0.35], [2.75, 0.2], [3.0, 0.4], [3.25, 0.2], [3.5, 0.35], [3.75, 0.2]])
	_add(MusicVoices.GONG, 64.0, 4.0, 62.0, 0.45)
	_dyn([[0, 8, 0.95, 0.97], [8, 16, 1.0, 1.05], [16, 24, 1.15, 1.2], [24, 28, 0.95, 0.95], [28, 32, 1.0, 1.3]])


# ================================================================ pogs (A minor)
const PG_A1: String = "A5.1 r.1 A5.1 C6.1 E6.2 D6.1 C6.1 | B5.1 r.1 B5.1 D6.1 C6.2 A5.2 | A5.1 r.1 A5.1 C6.1 F6.2 E6.1 C6.1 | D6.1 r.1 D6.1 B5.1 G#5.2 B5.2"
const PG_A2: String = "A5.1 r.1 A5.1 C6.1 E6.2 D6.1 C6.1 | D6.1 r.1 D6.1 F6.1 E6.2 D6.2 | C6.1 r.1 C6.1 A5.1 F5.2 A5.2 | G#5.1 B5.1 E6.1 G#6.1 E6.2 B5.2"
const PG_B: String = "C6.2 C6.1 A5.1 C6.2 F6.2 | D6.2 D6.1 B5.1 D6.2 G6.2 | E6.2 E6.1 C6.1 E6.2 A6.2 | G#6.2 E6.2 B5.2 G#5.2 | " \
	+ "F6.1 E6.1 F6.1 A5.1 C6.4 | G6.1 F#6.1 G6.1 B5.1 D6.4 | E6.1 D6.1 C6.1 B5.1 A5.1 G#5.1 A5.1 B5.1 | E6.6 r.2"
const PG_BR: String = "D6.1 r.1 D6.1 r.1 D6.1 F6.1 A6.2 | E6.1 r.1 E6.1 r.1 E6.1 G6.1 B6.2 | G#5.1 A5.1 Bb5.1 B5.1 C6.1 C#6.1 D6.1 D#6.1 | E6.4 r.4"
const CH_POGS: String = "Am Am F E7 Am Dm F E7 | Am Am F E7 Am Dm F E7 | F G Am E7 F G E7 E7 | Am Am F E7 | Dm Dm E7 E7"


# bgm_pogs. A minor, 128 bpm. Tense but fun: staccato riff, ticking woodblock that gets faster section by section.
#  1-8 A  quarter-note ticks, soft heartbeat kick | 9-16 A' eighth ticks, marimba joins, kick on every beat
#  17-24 B  climbing chords (F-G-Am-E7), sixteenth shaker, rim, pad, gong at 17 | 25-28 A back down (eighth ticks)
#  29-32 bridge  sixteenth ticks with a crescendo and a chromatic climb, then the loop drops back to bar 1
static func _pogs() -> void:
	var ch: Array = _chart(CH_POGS)
	_mel(MusicVoices.BANDURRIA, 0, PG_A1, 0.85, 0, false, 0.55)
	_mel(MusicVoices.BANDURRIA, 4, PG_A2, 0.85, 0, false, 0.55)
	_mel(MusicVoices.BANDURRIA, 8, PG_A1, 0.85, 0, false, 0.55)
	_mel(MusicVoices.MARIMBA, 8, PG_A1, 0.55, 0, false, 0.55)
	_mel(MusicVoices.BANDURRIA, 12, PG_A2, 0.85, 0, false, 0.55)
	_mel(MusicVoices.MARIMBA, 12, PG_A2, 0.55, 0, false, 0.55)
	_mel(MusicVoices.BANDURRIA, 16, PG_B, 0.85, 0, false, 0.7)
	_mel(MusicVoices.MARIMBA, 16, PG_B, 0.5, 0, false, 0.7)
	_mel(MusicVoices.BELL, 16, PG_B, 0.22, 12, false, 0.7)
	_mel(MusicVoices.BANDURRIA, 24, PG_A1, 0.85, 0, false, 0.55)
	_mel(MusicVoices.MARIMBA, 24, PG_A1, 0.5, 0, false, 0.55)
	_mel(MusicVoices.BANDURRIA, 28, PG_BR, 0.9, 0, false, 0.5)
	_mel(MusicVoices.MARIMBA, 28, PG_BR, 0.6, 0, false, 0.5)
	_strum(MusicVoices.PIZZ, ch, 0, 32, [[0.5, 1], [1.5, 1], [2.5, 1], [3.5, 1]], 0.4, 57)
	_walk(MusicVoices.BASS, ch, 0, 32, 0.85, 2)
	_pad(ch, 16, 24, 0.4, 52)
	_pad(ch, 28, 32, 0.45, 52)
	# the ticking: gets faster and louder through the form
	_hits(MusicVoices.WOOD, 86.0, 0, 8, [[0.0, 0.3], [1.0, 0.3], [2.0, 0.3], [3.0, 0.3]], 0.7, 1.0)
	_hits(MusicVoices.WOOD, 86.0, 8, 16, [[0.0, 0.35], [0.5, 0.25], [1.0, 0.35], [1.5, 0.25], [2.0, 0.35], [2.5, 0.25], [3.0, 0.35], [3.5, 0.25]], 0.8, 1.1)
	_hits(MusicVoices.WOOD, 86.0, 16, 24, [[0.0, 0.35], [0.5, 0.25], [1.0, 0.35], [1.5, 0.25], [2.0, 0.35], [2.5, 0.25], [3.0, 0.35], [3.5, 0.25]], 1.0, 1.2)
	_hits(MusicVoices.WOOD, 86.0, 24, 28, [[0.0, 0.35], [0.5, 0.25], [1.0, 0.35], [1.5, 0.25], [2.0, 0.35], [2.5, 0.25], [3.0, 0.35], [3.5, 0.25]], 0.9, 0.9)
	var tick16: Array = []
	for k: int in range(16):
		tick16.append([k * 0.25, 0.3 if k % 2 == 1 else 0.4])
	_hits(MusicVoices.WOOD, 86.0, 28, 32, tick16, 0.6, 1.5)
	_hits(MusicVoices.KICK, 0.0, 0, 8, [[0.0, 0.5], [2.5, 0.35]])
	_hits(MusicVoices.KICK, 0.0, 8, 24, [[0.0, 0.6], [1.0, 0.5], [2.0, 0.6], [3.0, 0.5]])
	_hits(MusicVoices.KICK, 0.0, 24, 32, [[0.0, 0.55], [2.0, 0.55]])
	_hits(MusicVoices.SHAKER, 0.0, 8, 16, SH_BEATS)
	_hits(MusicVoices.SHAKER, 0.0, 16, 28, tick16)
	_hits(MusicVoices.SHAKER, 0.0, 28, 32, tick16, 0.6, 1.4)
	_hits(MusicVoices.RIM, 0.0, 16, 24, [[1.0, 0.6], [3.0, 0.6]])
	_hits(MusicVoices.RIM, 0.0, 28, 32, [[1.0, 0.5], [2.0, 0.5], [3.0, 0.6], [3.5, 0.6]], 0.7, 1.2)
	_add(MusicVoices.GONG, 64.0, 4.0, 57.0, 0.5)
	_dyn([[0, 8, 0.8, 0.95], [8, 16, 0.95, 1.05], [16, 24, 1.05, 1.2], [24, 28, 0.95, 0.95], [28, 32, 1.0, 1.9]])


# ================================================================ story stingers
# bgm_story_intro. C major, 112 bpm, 5 bars + a ringing tail. A rising motif that resolves home.
#  1 C (G-C-E climb) | 2 Am | 3 F (reaching up to C6) | 4 G (the question, D6) | 5 C (resolution, held)
static func _intro() -> void:
	var ch: Array = _chart("C Am F G C")
	_mel(MusicVoices.KALIMBA, 0, "G4.2 C5.2 E5.4 | A4.2 C5.2 E5.2 A5.2 | C5.2 F5.2 A5.2 C6.2 | D6.4 B5.2 D6.2 | C6.8", 0.8)
	_mel(MusicVoices.BELL, 0, "r.8 | r.8 | A5.2 C6.2 F6.4 | G6.4 D6.4 | E6.8", 0.35)
	_arp(MusicVoices.GUITAR, ch, 0, 4, [0, 2, 1, 2, 3, 2, 1, 2], 0.5, 0.5, 48)
	_pad(ch, 0, 5, 0.7, 52)
	_walk(MusicVoices.BASS, ch, 0, 5, 0.7, 1)
	_hits(MusicVoices.SHAKER, 0.0, 2, 4, [[0.0, 0.3], [0.5, 0.2], [1.0, 0.3], [1.5, 0.2], [2.0, 0.3], [2.5, 0.2], [3.0, 0.3], [3.5, 0.2]], 0.5, 1.0)
	_strum(MusicVoices.UKE, ch, 4, 5, [[0.0, 1]], 0.6, 55)
	_add(MusicVoices.GONG, 16.0, 4.0, 60.0, 0.25)
	_dyn([[0, 5, 0.7, 1.1]])


# bgm_story_ending. C major, 120 bpm, 6 bars. Fiesta: the band comes in layer by layer, a big final chord with a gong, then fireworks.
#  1-2 F G (bandurria + strum + shaker) | 3-4 Am F (marimba, woodblock, kick, pad) | 5-6 G C (bells, gong, kicks) | tail: bell sparkles + crackle
static func _ending(rng: RandomNumberGenerator) -> void:
	var ch: Array = _chart("F G Am F G C")
	_mel(MusicVoices.BANDURRIA, 0, "A5.2 C6.2 F6.2 C6.2 | B5.2 D6.2 G6.2 D6.2 | C6.2 E6.2 A6.2 E6.2 | A5.2 C6.2 F6.4 | D6.1 G6.1 B5.1 D6.1 G6.2 B6.2 | E6.2 G6.2 C7.4", 0.85)
	_mel(MusicVoices.MARIMBA, 8, "C6.2 E6.2 A6.2 E6.2 | A5.2 C6.2 F6.4 | D6.1 G6.1 B5.1 D6.1 G6.2 B6.2 | E6.2 G6.2 C7.4", 0.6)
	_mel(MusicVoices.BELL, 16, "D6.1 G6.1 B5.1 D6.1 G6.2 B6.2 | E6.2 G6.2 C7.4", 0.4)
	_strum(MusicVoices.UKE, ch, 0, 6, [[0.0, 1], [0.5, -1], [1.0, 1], [1.5, -1], [2.0, 1], [2.5, -1], [3.0, 1], [3.5, -1]], 0.6, 55)
	_walk(MusicVoices.BASS, ch, 0, 5, 0.8, 0)
	_add(MusicVoices.BASS, 20.0, 3.5, 36.0, 0.9)
	_pad(ch, 2, 6, 0.6, 52)
	_hits(MusicVoices.SHAKER, 0.0, 0, 6, [[0.0, 0.5], [0.25, 0.2], [0.5, 0.4], [0.75, 0.2], [1.0, 0.5], [1.25, 0.2], [1.5, 0.4], [1.75, 0.2],
		[2.0, 0.5], [2.25, 0.2], [2.5, 0.4], [2.75, 0.2], [3.0, 0.5], [3.25, 0.2], [3.5, 0.4], [3.75, 0.2]], 0.6, 1.2)
	_hits(MusicVoices.WOOD, 79.0, 2, 5, [[1.0, 0.45], [3.0, 0.45]])
	_hits(MusicVoices.KICK, 0.0, 2, 4, [[0.0, 0.6], [2.0, 0.6]])
	_hits(MusicVoices.KICK, 0.0, 4, 5, [[0.0, 0.7], [1.0, 0.6], [2.0, 0.7], [3.0, 0.7]])
	_add(MusicVoices.KICK, 20.0, 0.5, 40.0, 0.9)
	_add(MusicVoices.GONG, 20.0, 4.0, 48.0, 0.8)
	_add(MusicVoices.GONG, 20.0, 4.0, 60.0, 0.5)
	# fireworks: a cascade of high bells and a few crackles, hand-placed notes, seeded crackle times
	var sparks: Array = [84, 88, 91, 96, 93, 89, 86, 95, 98, 91, 88, 96]
	for k: int in range(sparks.size()):
		_add(MusicVoices.BELL, 21.0 + k * 0.22, 0.4, float(sparks[k]), 0.3 - k * 0.012)
	for k: int in range(14):
		_add(MusicVoices.SHAKER, 21.5 + rng.randf() * 4.0, 0.1, 0.0, 0.25 + rng.randf() * 0.2)
	_dyn([[0, 4, 0.65, 1.0], [4, 6, 1.1, 1.3]])


# ================================================================ Christmas layers
# Added on top of the finished scores, after their dynamics. All original (no tune is quoted): bells and a
# glockenspiel, sleigh-bell jingles, a music-box arpeggio at night. Each piece gets its own pattern so they stay
# different from each other: the hub is sparkly and calm, the store dings, Patintero pings on the offbeat,
# Pogs ticks in the minor key and rises in the bridge.
static func _festive(id: StringName) -> void:
	match id:
		&"bgm_hub_day":
			var ch: Array = _chart(CH_DAY)
			_jingle(0, 32, [1.0, 3.0], 0.9, 1)
			_sparkle(ch, 1, 16, 2, 79, 0.6, [[2.5, 0, 0], [3.0, 2, 0], [3.5, 3, 0]])
			_sparkle(ch, 17, 24, 4, 79, 0.5, [[3.0, 1, 12], [3.5, 3, 0]])
			_sparkle(ch, 25, 32, 2, 79, 0.6, [[2.5, 0, 0], [3.0, 2, 0], [3.5, 3, 12]])
		&"bgm_hub_night":
			_music_box(_chart(CH_NIGHT), 0, 32, 0.45)
			_jingle(0, 32, [0.0], 0.5, 8)
		&"bgm_title":
			var ch: Array = _chart("C Am F G7 C Em Dm7,G7 C | C Am7 Fmaj7 G7 C Em7 Dm7,G7 C")
			_jingle(0, 16, [1.0, 3.0], 0.9, 1)
			_sparkle(ch, 1, 16, 2, 79, 0.6, [[2.5, 0, 0], [3.0, 2, 0], [3.5, 3, 0]])
		&"bgm_store":
			var ch: Array = _chart(CH_STORE)
			_sparkle(ch, 0, 32, 1, 72, 0.55, [[1.0, 2, 12], [3.0, 1, 12]])
			_jingle(16, 24, [0.5, 1.5, 2.5, 3.5], 0.7, 1)
		&"bgm_minigame":
			var ch: Array = _chart(CH_MINI)
			_sparkle(ch, 0, 32, 2, 79, 0.55, [[1.5, 1, 0], [3.5, 3, 12]])
		&"bgm_pogs":
			var ch: Array = _chart(CH_POGS)
			_sparkle(ch, 0, 28, 2, 76, 0.5, [[0.0, 0, 12], [2.0, 2, 12]])
			_sparkle(ch, 28, 32, 1, 72, 0.65, [[1.0, 0, 12], [2.0, 1, 12], [3.0, 2, 12], [3.5, 3, 12]])


## Sleigh-bell jingles on the given beats of every `every`-th bar.
static func _jingle(from: int, to: int, beats: Array, vel: float, every: int) -> void:
	for b: int in range(from, to, every):
		for beat: float in beats:
			_add(MusicVoices.SLEIGH, b * 4.0 + beat, 0.2, 0.0, vel)


## Glockenspiel sparkles on chord tones: pattern = [beat in the bar, chord tone 0..3, octaves up in semitones].
static func _sparkle(chart: Array, from: int, to: int, every: int, lo: int, vel: float, pattern: Array) -> void:
	for b: int in range(from, mini(to, chart.size()), every):
		var tones: Array = _voice(chart[b][0], lo)
		for p: Array in pattern:
			_add(MusicVoices.BELL, b * 4.0 + float(p[0]), 0.5, float(int(tones[int(p[1])]) + int(p[2])), vel)


## A music box: quiet high plinks through the chord, one per beat, a bar of rest after every three.
static func _music_box(chart: Array, from: int, to: int, vel: float) -> void:
	for b: int in range(from, mini(to, chart.size())):
		if b % 4 == 3:
			continue
		var tones: Array = _voice(chart[b][0], 76)
		var order: Array = [1, 2, 3, 2]
		for k: int in range(4):
			_add(MusicVoices.BELL, b * 4.0 + k, 0.5, float(tones[int(order[k])]), vel * (1.0 if k == 0 else 0.75))


# ================================================================ builders

## Dynamics: [[from bar, to bar, gain at start, gain at end], ...] scales the velocity of every note in those bars.
static func _dyn(ramps: Array) -> void:
	for r: Array in ramps:
		var b0: float = float(r[0]) * 4.0
		var b1: float = float(r[1]) * 4.0
		for e: Array in _ev:
			var b: float = float(e[1])
			if b >= b0 and b < b1:
				e[4] = float(e[4]) * lerpf(float(r[2]), float(r[3]), (b - b0) / (b1 - b0))


static func _add(inst: int, beat: float, len_b: float, midi: float, vel: float) -> void:
	_ev.append([inst, beat, len_b, midi, vel])


static func _midi(name: String) -> int:
	var i: int = 1
	var semi: int = int(PC[name.substr(0, 1)])
	if name.length() > 2 and name[1] == "#":
		semi += 1
		i = 2
	elif name.length() > 2 and name[1] == "b":
		semi -= 1
		i = 2
	return 12 * (int(name.substr(i)) + 1) + semi


## Melody text -> events. shift = semitones, thin = merge the 1-eighth notes into the note before, legato = note length factor.
static func _mel(inst: int, bar0: int, text: String, vel: float, shift: int = 0, thin: bool = false, legato: float = 1.0) -> void:
	var e: int = 0
	var notes: Array = []
	for tok: String in text.split(" ", false):
		if tok == "|":
			if e % 8 != 0:
				push_warning("MusicScore: bar line off the grid (eighth %d) in '%s'" % [e, text.substr(0, 20)])
			continue
		var dot: int = tok.rfind(".")
		var ln: int = int(tok.substr(dot + 1))
		var nm: String = tok.substr(0, dot)
		var midi: int = -1 if nm == "r" else _midi(nm) + shift
		if thin and ln == 1 and notes.size() > 0 and int(notes[-1][0]) + int(notes[-1][1]) == e:
			notes[-1][1] = int(notes[-1][1]) + 1
		else:
			notes.append([e, ln, midi])
		e += ln
	if e % 8 != 0:
		push_warning("MusicScore: melody is not whole bars (%d eighths) in '%s'" % [e, text.substr(0, 20)])
	for n: Array in notes:
		if int(n[2]) >= 0:
			_add(inst, bar0 * 4.0 + int(n[0]) * 0.5, int(n[1]) * 0.5 * legato, float(int(n[2])), vel)


## "C Am7 F,G7 | ..." -> one entry per bar, each an Array of chord dictionaries.
static func _chart(text: String) -> Array:
	var bars: Array = []
	for tok: String in text.split(" ", false):
		if tok == "|":
			continue
		var chords: Array = []
		for part: String in tok.split(","):
			chords.append(_chord(part))
		bars.append(chords)
	return bars


static func _chord(tok: String) -> Dictionary:
	var s: String = tok
	var slash: String = ""
	if "/" in s:
		slash = s.split("/")[1]
		s = s.split("/")[0]
	var root: int = int(PC[s.substr(0, 1)])
	var i: int = 1
	if s.length() > 1 and s[1] == "#":
		root += 1
		i = 2
	elif s.length() > 1 and s[1] == "b":
		root -= 1
		i = 2
	var iv: Array = QUAL[s.substr(i)]
	var bass: int = root
	if slash != "":
		bass = int(PC[slash.substr(0, 1)])
	return {"root": posmod(root, 12), "iv": iv, "bass": posmod(bass, 12)}


## Four chord tones in close position starting at or above `lo`.
static func _voice(c: Dictionary, lo: int) -> Array:
	var iv: Array = c["iv"]
	var out: Array = []
	for k: int in range(4):
		var pc: int = int(c["root"]) + (int(iv[k]) if k < iv.size() else 12)
		out.append(lo + posmod(pc - lo, 12))
	out.sort()
	return out


static func _bassnote(c: Dictionary) -> int:
	return 38 + posmod(int(c["bass"]) - 38, 12)


## Strum or chop the bar's chord(s). pat = [beat, direction (1 down, -1 up)].
static func _strum(inst: int, chart: Array, from: int, to: int, pat: Array, vel: float, lo: int) -> void:
	var gap: float = 0.012 * _bpm / 60.0
	for b: int in range(from, mini(to, chart.size())):
		var chords: Array = chart[b]
		for p: Array in pat:
			var c: Dictionary = chords[0] if (chords.size() == 1 or float(p[0]) < 2.0) else chords[1]
			var v: Array = _voice(c, lo)
			var down: bool = int(p[1]) > 0
			for k: int in range(4):
				var idx: int = k if down else 3 - k
				if not down and idx == 0:
					continue  # an up-strum only catches the top strings
				_add(inst, b * 4.0 + float(p[0]) + k * gap, 0.9, float(v[idx]), vel * (1.0 if down else 0.7) * (1.0 - 0.06 * k))


## Arpeggio through the chord tones (two octaves, index 0-7), one note per `step` beats. -1 = rest.
static func _arp(inst: int, chart: Array, from: int, to: int, pat: Array, step: float, vel: float, lo: int) -> void:
	for b: int in range(from, mini(to, chart.size())):
		var chords: Array = chart[b]
		var span: float = 4.0 / chords.size()
		var k: int = 0
		for j: int in range(chords.size()):
			var v: Array = _voice(chords[j], lo)
			var tones: Array = v + v.map(func(m: int) -> int: return m + 12)
			var t: float = 0.0
			while t < span - 0.001:
				var idx: int = int(pat[k % pat.size()])
				if idx >= 0:
					_add(inst, b * 4.0 + j * span + t, step * 1.8, float(tones[idx]), vel * (1.0 if k % 4 == 0 else 0.8))
				t += step
				k += 1


## Sustained chord tones (first three of the voicing), as long as the chord lasts.
static func _pad(chart: Array, from: int, to: int, vel: float, lo: int) -> void:
	for b: int in range(from, mini(to, chart.size())):
		var chords: Array = chart[b]
		var span: float = 4.0 / chords.size()
		for j: int in range(chords.size()):
			var v: Array = _voice(chords[j], lo)
			for k: int in range(3):
				_add(MusicVoices.PAD, b * 4.0 + j * span, span, float(v[k]), vel * 0.55)


## Bass line. mode 0 = walking quarter notes (root, 3rd/5th, 5th/3rd, approach note into the next chord);
## 1 = slow (root and fifth in long notes); 2 = eighth-note pump with octave jumps.
static func _walk(inst: int, chart: Array, from: int, to: int, vel: float, mode: int) -> void:
	for b: int in range(from, mini(to, chart.size())):
		var chords: Array = chart[b]
		var span: float = 4.0 / chords.size()
		var target: int = _bassnote(chart[(b + 1) % chart.size()][0])
		var appr: int = target - 1 if b % 2 == 0 else target + 1
		for j: int in range(chords.size()):
			var c: Dictionary = chords[j]
			var r: int = _bassnote(c)
			var third: int = r + int(c["iv"][1])
			var fifth: int = r + 7
			var t0: float = b * 4.0 + j * span
			if mode == 1:
				_add(inst, t0, span * 0.6, float(r), vel)
				if span > 2.0:
					_add(inst, t0 + 2.0, 1.8, float(fifth), vel * 0.8)
			elif mode == 2:
				var steps: int = int(span * 2.0)
				for k: int in range(steps):
					var m: int = r + 12 if k % 4 == 2 else r
					_add(inst, t0 + k * 0.5, 0.45, float(m), vel * (1.0 if k % 2 == 0 else 0.7))
			elif chords.size() == 1:
				var seq: Array = [r, third, fifth, appr] if b % 2 == 0 else [r, fifth, third, appr]
				for k: int in range(4):
					_add(inst, t0 + k, 0.92, float(seq[k]), vel * (1.0 if k == 0 else 0.85))
			else:
				var last: int = appr if j == 1 else fifth
				_add(inst, t0, 0.92, float(r), vel)
				_add(inst, t0 + 1.0, 0.92, float(last if j == 1 else fifth), vel * 0.85)


## Repeat a rhythm pattern [[beat, velocity], ...] on bars from..to-1. The velocity slides from v0 to v1 across the range.
static func _hits(inst: int, midi: float, from: int, to: int, hits: Array, v0: float = 1.0, v1: float = 1.0) -> void:
	var total: int = maxi(to - from, 1)
	for b: int in range(from, to):
		var scale: float = lerpf(v0, v1, float(b - from) / total)
		for h: Array in hits:
			_add(inst, b * 4.0 + float(h[0]), 0.2, midi, float(h[1]) * scale)
