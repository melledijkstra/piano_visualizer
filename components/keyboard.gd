@tool

class_name Keyboard extends Control

# 88 keys: A0 (21) to C8 (108)
const MIN_PITCH = 21
const MAX_PITCH = 108
const WHITE_KEY_COUNT = 52  # Number of white keys in 88-key range
const KEY_DECAY_SPEED = 5.5
const WHITE_BOTTOM_LIP = 5
const BLACK_BOTTOM_LIP = 6

# -- Configuration --
@export var white_key_color: Color = Color(0.88, 0.91, 0.96, 1.0)
@export var white_key_shadow_color: Color = Color(0.66, 0.72, 0.82, 1.0)
@export var black_key_color: Color = Color(0.06, 0.08, 0.14, 1.0)
@export var black_key_bevel_color: Color = Color(0.16, 0.21, 0.34, 1.0)
@export var hit_line_color: Color = Color(0.55, 0.95, 1.35, 0.9)
@export var show_labels: bool = true

# -- State --
## pitch -> key node
var key_nodes: Dictionary[int, Control] = {}
var _key_styles: Dictionary[int, StyleBoxFlat] = {}
var _key_hold_timers: Dictionary[int, float] = {}
var _key_glow: Dictionary[int, float] = {}
var _key_active_colors: Dictionary[int, Color] = {}
var _active_pitches: Array[int] = []


func _ready() -> void:
	print("[keyboard] self.size: ", self.size)
	setup(self.size.x)


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or _active_pitches.is_empty():
		return

	for i in range(_active_pitches.size() - 1, -1, -1):
		var pitch := _active_pitches[i]
		var remaining: float = _key_hold_timers.get(pitch, 0.0)
		var glow: float = _key_glow.get(pitch, 0.0)

		if remaining > 0.0:
			remaining = maxf(remaining - delta, 0.0)
			_key_hold_timers[pitch] = remaining
		else:
			glow = move_toward(glow, 0.0, delta * KEY_DECAY_SPEED)
			_key_glow[pitch] = glow

		_apply_key_visual(pitch, glow)

		if remaining <= 0.0 and glow <= 0.001:
			_key_hold_timers.erase(pitch)
			_key_glow.erase(pitch)
			_key_active_colors.erase(pitch)
			_active_pitches.remove_at(i)


func _reset() -> void:
	for child in get_children():
		child.queue_free()
	key_nodes.clear()
	_key_styles.clear()
	_key_hold_timers.clear()
	_key_glow.clear()
	_key_active_colors.clear()
	_active_pitches.clear()


func setup(available_width: float) -> void:
	self._reset()

	# Solid dark backing prevents falling notes from peeking through 1px key gaps
	var backing := ColorRect.new()
	backing.color = Color(0.025, 0.035, 0.075, 1.0)
	backing.size = Vector2(available_width, self.size.y)
	backing.z_index = -1
	add_child(backing)

	var white_key_width := available_width / float(WHITE_KEY_COUNT)
	var black_key_width := white_key_width * 0.62
	var black_key_height := self.size.y * 0.63

	var white_key_index := 0

	for pitch in range(MIN_PITCH, MAX_PITCH + 1):
		var is_black := _is_black(pitch)
		var key := Panel.new()
		var style := _create_key_style(is_black)
		key.add_theme_stylebox_override("panel", style)

		key_nodes[pitch] = key
		_key_styles[pitch] = style

		if is_black:
			key.size = Vector2(black_key_width, black_key_height)
			key.z_index = 1
			var center_x := white_key_index * white_key_width
			key.position = Vector2(center_x - black_key_width / 2.0, 2.0)
		else:
			# Round to nearest pixel to avoid jagged sub-pixel rendering artifacts
			var pos_x := roundf(white_key_index * white_key_width)
			var next_pos_x := roundf((white_key_index + 1) * white_key_width)
			key.size = Vector2(next_pos_x - pos_x - 1.0, self.size.y - 2.0)
			key.position = Vector2(pos_x, 2.0)
			key.z_index = 0
			if show_labels:
				add_note_label(pitch, key)
			white_key_index += 1

		add_child(key)

	_add_top_rail(available_width)


func _create_key_style(is_black: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	if is_black:
		style.bg_color = black_key_color
		style.border_color = black_key_bevel_color
		style.border_width_left = 1
		style.border_width_right = 1
		style.border_width_bottom = BLACK_BOTTOM_LIP
		style.corner_radius_bottom_left = 3
		style.corner_radius_bottom_right = 3
	else:
		style.bg_color = white_key_color
		style.border_color = white_key_shadow_color
		style.border_width_bottom = WHITE_BOTTOM_LIP
		style.corner_radius_bottom_left = 4
		style.corner_radius_bottom_right = 4
	return style


func _add_top_rail(available_width: float) -> void:
	# Subtle dark velvet fallboard rail along the top of the keys
	var rail := ColorRect.new()
	rail.color = Color(0.05, 0.08, 0.16, 1.0)
	rail.size = Vector2(available_width, 4.0)
	rail.position = Vector2(0.0, 0.0)
	rail.z_index = 2
	add_child(rail)

	# Luminous moonlight contact line right where falling notes hit the keys
	var hit_line := ColorRect.new()
	hit_line.color = hit_line_color
	hit_line.size = Vector2(available_width, 2.0)
	hit_line.position = Vector2(0.0, 0.0)
	hit_line.z_index = 3
	add_child(hit_line)


func _on_note_hit_target(note_data: NoteData) -> void:
	var pitch := note_data.pitch
	if not _key_styles.has(pitch):
		return

	var hold_duration := maxf(note_data.duration, 0.09)
	_key_hold_timers[pitch] = maxf(_key_hold_timers.get(pitch, 0.0), hold_duration)
	_key_glow[pitch] = clampf(0.75 + note_data.velocity * 0.45, 0.75, 1.2)
	_key_active_colors[pitch] = Globals.get_note_color(pitch, note_data.velocity)

	if not _active_pitches.has(pitch):
		_active_pitches.append(pitch)

	_apply_key_visual(pitch, _key_glow[pitch])


func _apply_key_visual(pitch: int, glow: float) -> void:
	var style: StyleBoxFlat = _key_styles.get(pitch)
	if style == null:
		return

	var is_black := _is_black(pitch)
	var blend := clampf(glow, 0.0, 1.0)
	var active_color: Color = _key_active_colors.get(pitch, Globals.WHITE_KEY_MID_COLOR)

	if is_black:
		var lit_color := active_color.lerp(Globals.MOONLIGHT_HIGHLIGHT, 0.25)
		style.bg_color = black_key_color.lerp(lit_color, blend * 0.92)
		style.border_color = black_key_bevel_color.lerp(Globals.MOONLIGHT_HIGHLIGHT, blend * 0.65)
		style.border_width_bottom = int(roundf(lerpf(float(BLACK_BOTTOM_LIP), 2.0, blend)))
	else:
		var lit_color := active_color.lerp(Globals.MOONLIGHT_HIGHLIGHT, 0.35)
		style.bg_color = white_key_color.lerp(lit_color, blend * 0.85)
		style.border_color = white_key_shadow_color.lerp(active_color, blend * 0.85)
		style.border_width_bottom = int(roundf(lerpf(float(WHITE_BOTTOM_LIP), 2.0, blend)))


func add_note_label(pitch: int, parent: Control) -> void:
	var key_name: String = pitch_to_key_name(pitch)
	# Only label natural C keys (avoid the sharps)
	if not key_name.contains("C") or key_name.contains("#"):
		return

	var label := Label.new()
	label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	label.offset_top = -26.0
	label.offset_bottom = -6.0
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 13)
	label.modulate = Color(0.28, 0.35, 0.48, 0.85)
	label.text = key_name
	parent.add_child(label)


func pitch_octave(pitch: int) -> int:
	return floori(float(pitch - Globals.NOTES_IN_OCTAVE) / float(Globals.NOTES_IN_OCTAVE))


func _is_black(pitch: int) -> bool:
	var p := pitch % 12
	return p in [1, 3, 6, 8, 10]


## Returns the name of the key for this pitch
func pitch_to_key_name(pitch: int, with_octave: bool = true) -> String:
	var key_index := pitch % Globals.NOTES_IN_OCTAVE

	if not with_octave:
		return Globals.NOTE_NAMES[key_index]

	var octave: int = pitch_octave(pitch)
	# 88 keys: A0 (21) to C8 (108)
	return "%s%d" % [Globals.NOTE_NAMES[key_index], octave]


func get_key_x(pitch: int) -> float:
	if key_nodes.has(pitch):
		var key := key_nodes[pitch]
		return key.position.x + key.size.x / 2.0
	return 0.0


func get_key_width(pitch: int) -> float:
	if key_nodes.has(pitch):
		return key_nodes[pitch].size.x
	return 0.0


## Returns X positions of C and F white-key boundaries for subtle vertical lane guides
func get_lane_guide_positions() -> Array[Dictionary]:
	var guides: Array[Dictionary] = []
	for pitch in range(MIN_PITCH, MAX_PITCH + 1):
		var note_in_octave := posmod(pitch, Globals.NOTES_IN_OCTAVE)
		if note_in_octave == 0 or note_in_octave == 5:
			if key_nodes.has(pitch):
				(
					guides
					. append(
						{
							"x": key_nodes[pitch].position.x,
							"is_octave": note_in_octave == 0,
						}
					)
				)
	return guides
