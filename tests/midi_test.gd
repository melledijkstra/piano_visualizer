extends RefCounted

const CHROMATIC_MIDI_NOTES := 131

var failures: Array[String] = []


func reset_failures() -> void:
	failures.clear()


func _expect_true(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _expect_eq(actual: Variant, expected: Variant, message: String) -> void:
	if actual != expected:
		failures.append("%s (expected %s, got %s)" % [message, str(expected), str(actual)])


func test_chromatic_scales_midi() -> void:
	var parser := MidiFileParser.load_file("res://input/chromatic_scales_test.mid")
	var notes := MidiPreprocessor.preprocess(parser)

	_expect_eq(notes.size(), CHROMATIC_MIDI_NOTES, "Chromatic scales MIDI note count")

	for note in notes:
		_expect_true(note is NoteData, "Each item should be a NoteData object")
		_expect_true(note.start_time >= 0.0, "Note start time should be non-negative")
		_expect_true(note.duration > 0.0, "Note duration should be positive")
		_expect_true(note.pitch >= 0 and note.pitch <= 127, "Note pitch should be in 0..127")
		_expect_true(
			note.velocity > 0.78 and note.velocity < 0.79,
			"Chromatic scale note velocity should be ~0.787"
		)
		_expect_true(
			note.duration >= 0.21 and note.duration <= 0.90,
			"Chromatic scale note duration should be within 0.21s..0.90s"
		)


func test_cider_house_midi() -> void:
	var parser := MidiFileParser.load_file("res://input/cider_house_rules.mid")
	var notes := MidiPreprocessor.preprocess(parser)

	_expect_true(notes.size() > 0, "Cider House Rules MIDI should contain notes")
	if notes.size() > 0:
		_expect_eq(notes[0].key_name(), "G4", "First note should be G4")


func test_moonlight_sonata_midi() -> void:
	var parser := MidiFileParser.load_file("res://input/Moonlight Sonata 3rd Movement.mid")
	var notes := MidiPreprocessor.preprocess(parser)

	_expect_true(notes.size() > 0, "Moonlight Sonata MIDI should contain notes")


func test_preprocess_is_stateless() -> void:
	var parser := MidiFileParser.load_file("res://input/chromatic_scales_test.mid")
	var first_run := MidiPreprocessor.preprocess(parser)
	var second_run := MidiPreprocessor.preprocess(parser)

	_expect_eq(
		first_run.size(),
		CHROMATIC_MIDI_NOTES,
		"First preprocess call should return exact note count"
	)
	_expect_eq(
		second_run.size(),
		CHROMATIC_MIDI_NOTES,
		"Second preprocess call should not accumulate notes from previous run"
	)


func test_note_data_key_name_and_octave() -> void:
	var a0 := NoteData.new().setup(21, 0.0, 1.0, 0.8)
	var c4 := NoteData.new().setup(60, 0.0, 1.0, 0.8)
	var f_sharp4 := NoteData.new().setup(66, 0.0, 1.0, 0.8)
	var c8 := NoteData.new().setup(108, 0.0, 1.0, 0.8)

	_expect_eq(a0.key_name(), "A0", "Pitch 21 should be A0")
	_expect_eq(c4.key_name(), "C4", "Pitch 60 should be C4")
	_expect_eq(f_sharp4.key_name(), "F#4", "Pitch 66 should be F#4")
	_expect_eq(c8.key_name(), "C8", "Pitch 108 should be C8")


func test_song_duration_and_formatting() -> void:
	var empty_song := Song.new([])
	_expect_eq(empty_song.duration(), 0.0, "Empty song duration should be 0.0")
	_expect_eq(empty_song.duration_formatted(), "0:00", "Empty song formatted duration")

	var notes: Array[NoteData] = [
		NoteData.new().setup(60, 0.0, 1.5, 0.8),
		NoteData.new().setup(64, 1.5, 125.0, 0.8),
	]
	var song := Song.new(notes)
	_expect_eq(song.duration(), 125.0, "Song duration should match last note end_time")
	_expect_eq(song.duration_formatted(), "2:05", "125s should format as 2:05")


func test_time_utils_format_seconds() -> void:
	_expect_eq(TimeUtils.format_seconds(0.0), "00:00:00", "Zero seconds format")
	_expect_eq(TimeUtils.format_seconds(65.5), "01:05:50", "Positive seconds format")
	_expect_eq(TimeUtils.format_seconds(-2.0), "-00:02:00", "Negative lead-in format")
