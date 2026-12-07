extends Node

# -- Configuration --
@export var particle_scene: PackedScene = preload("res://components/note_hit_particles.tscn")
@export var lateral_draft_range: float = 120.0
@export var buoyancy_variation: float = 0.15
@export var turbulence_lateral_speed_range: float = 1.2
@export var turbulence_upward_speed_min: float = 1.2
@export var turbulence_upward_speed_max: float = 2.8
@export var turbulence_depth_speed_range: float = 2.5
@export var turbulence_scale_variation: float = 0.25
@export var turbulence_strength_variation: float = 0.2

# -- State --
var keyboard_y: float
var _rng := RandomNumberGenerator.new()

# -- References --
@onready var keyboard: Keyboard = %VisualKeyboard


func _ready() -> void:
	_rng.randomize()
	await keyboard.ready
	keyboard_y = keyboard.position.y


func configure_particle_instance(particles: GPUParticles2D, key_size: float) -> void:
	particles.use_fixed_seed = true
	particles.seed = _rng.randi()

	var base_material := particles.process_material as ParticleProcessMaterial
	if base_material == null:
		return

	var material := base_material
	if not material.resource_local_to_scene:
		material = base_material.duplicate() as ParticleProcessMaterial
		particles.process_material = material

	material.emission_box_extents.x = key_size / 2.0
	material.gravity.x += _rng.randf_range(-lateral_draft_range, lateral_draft_range)
	material.gravity.y *= _rng.randf_range(1.0 - buoyancy_variation, 1.0 + buoyancy_variation)

	if material.turbulence_enabled:
		material.turbulence_noise_speed = Vector3(
			_rng.randf_range(-turbulence_lateral_speed_range, turbulence_lateral_speed_range),
			_rng.randf_range(turbulence_upward_speed_min, turbulence_upward_speed_max),
			_rng.randf_range(-turbulence_depth_speed_range, turbulence_depth_speed_range)
		)
		material.turbulence_noise_scale *= _rng.randf_range(
			1.0 - turbulence_scale_variation, 1.0 + turbulence_scale_variation
		)
		material.turbulence_noise_strength *= _rng.randf_range(
			1.0 - turbulence_strength_variation, 1.0 + turbulence_strength_variation
		)


func _on_note_hit_target(note_data: NoteData) -> void:
	var x := keyboard.get_key_x(note_data.pitch)
	var key_size := keyboard.get_key_width(note_data.pitch)
	var particles := particle_scene.instantiate() as GPUParticles2D
	particles.position = Vector2(x, keyboard_y)
	configure_particle_instance(particles, key_size)
	particles.finished.connect(particles.queue_free)
	particles.emitting = true
	add_child(particles)
