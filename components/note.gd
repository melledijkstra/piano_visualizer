class_name NoteNode extends ColorRect

var speed: float = 0.0
var data: NoteData
var has_hit_target: bool = false


func setup(note_data: NoteData, lane_width: float, fall_speed: float) -> void:
	self.data = note_data
	self.speed = fall_speed

	# Width is slightly smaller than the lane to leave a crisp visual gap
	var w := lane_width * 0.88
	self.size.x = w
	calculate_height()

	# Layer black-key notes slightly above white-key notes to match keyboard depth
	z_index = 1 if Globals.is_black_key(note_data.pitch) else 0

	# Duplicate material to allow unique shader parameters per note
	if material:
		self.material = material.duplicate()
		_apply_shader_style()


func calculate_height() -> float:
	self.size.y = maxf(data.duration * speed, 10.0)
	_update_shader_size()
	return self.size.y


func _apply_shader_style() -> void:
	if not (material is ShaderMaterial):
		return
	var shader_mat := material as ShaderMaterial
	var vel := clampf(data.velocity, 0.15, 1.0)
	shader_mat.set_shader_parameter("node_size", self.size)
	shader_mat.set_shader_parameter("base_color", Globals.get_note_color(data.pitch, vel))
	shader_mat.set_shader_parameter("tip_color", Globals.get_note_tip_color(data.pitch, vel))
	shader_mat.set_shader_parameter("glow_strength", lerpf(0.95, 1.55, vel))
	shader_mat.set_shader_parameter("opacity", lerpf(0.76, 0.96, vel))
	shader_mat.set_shader_parameter("corner_radius", minf(6.0, self.size.x * 0.35))


func _update_shader_size() -> void:
	if material is ShaderMaterial:
		(material as ShaderMaterial).set_shader_parameter("node_size", self.size)


func bottom_y() -> float:
	# anchor is at the top left of the note rectangle (position.y)
	# so bottom y is position.y + height of the note
	return self.position.y + self.size.y
