extends Node

const MIN_PITCH = 21  # A0
const MAX_PITCH = 108  # C8
const KEY_COUNT = 88

const NOTES_IN_OCTAVE = 12

const NOTE_NAMES: Array[String] = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]

# Moonlight Cyan & Royal Blue palette stops across the 88-key register
const WHITE_KEY_BASS_COLOR := Color(0.15, 0.42, 0.96, 1.0)
const WHITE_KEY_MID_COLOR := Color(0.14, 0.74, 0.98, 1.0)
const WHITE_KEY_TREBLE_COLOR := Color(0.46, 0.93, 1.0, 1.0)

const BLACK_KEY_BASS_COLOR := Color(0.22, 0.22, 0.86, 1.0)
const BLACK_KEY_MID_COLOR := Color(0.24, 0.42, 0.96, 1.0)
const BLACK_KEY_TREBLE_COLOR := Color(0.36, 0.68, 1.0, 1.0)

const MOONLIGHT_HIGHLIGHT := Color(0.84, 0.97, 1.0, 1.0)


static func is_black_key(pitch: int) -> bool:
	var note_in_octave := posmod(pitch, NOTES_IN_OCTAVE)
	return note_in_octave in [1, 3, 6, 8, 10]


static func pitch_ratio(pitch: int) -> float:
	return clampf(float(pitch - MIN_PITCH) / float(MAX_PITCH - MIN_PITCH), 0.0, 1.0)


static func get_note_color(pitch: int, velocity: float = 0.8) -> Color:
	var t := pitch_ratio(pitch)
	var base: Color
	if is_black_key(pitch):
		if t < 0.5:
			base = BLACK_KEY_BASS_COLOR.lerp(BLACK_KEY_MID_COLOR, t * 2.0)
		else:
			base = BLACK_KEY_MID_COLOR.lerp(BLACK_KEY_TREBLE_COLOR, (t - 0.5) * 2.0)
	else:
		if t < 0.5:
			base = WHITE_KEY_BASS_COLOR.lerp(WHITE_KEY_MID_COLOR, t * 2.0)
		else:
			base = WHITE_KEY_MID_COLOR.lerp(WHITE_KEY_TREBLE_COLOR, (t - 0.5) * 2.0)

	# Gently brighten/enrich color with note velocity
	var vel := clampf(velocity, 0.15, 1.0)
	var energy := lerpf(0.76, 1.12, vel)
	return Color(base.r * energy, base.g * energy, base.b * energy, 1.0)


static func get_note_tip_color(pitch: int, velocity: float = 0.8) -> Color:
	var base := get_note_color(pitch, velocity)
	return base.lerp(MOONLIGHT_HIGHLIGHT, 0.62)
