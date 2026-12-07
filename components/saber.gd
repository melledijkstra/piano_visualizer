extends ColorRect

@export var decay_speed: float = 4.5

var current_intensity: float = 0.0


func _ready() -> void:
	if material:
		material = material.duplicate()
	visible = false


func _process(delta: float) -> void:
	if current_intensity > 0.0:
		current_intensity = maxf(current_intensity - decay_speed * delta, 0.0)

		var shader_mat := self.material as ShaderMaterial
		if shader_mat:
			shader_mat.set_shader_parameter("intensity", current_intensity)
	else:
		visible = false


func hit(p_color: Color = Color.WHITE, p_intensity: float = 1.2) -> void:
	visible = true
	current_intensity = maxf(current_intensity, p_intensity)

	var shader_mat := self.material as ShaderMaterial
	if shader_mat:
		shader_mat.set_shader_parameter("base_color", p_color)
		shader_mat.set_shader_parameter("intensity", current_intensity)


func _on_note_hit_target(_note_data: NoteData) -> void:
	hit()
