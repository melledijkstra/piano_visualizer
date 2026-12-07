extends RefCounted

const FIRE_PARTICLES_PATH := "res://components/fire_particles.tscn"
const NOTE_HIT_PARTICLES_PATH := "res://components/note_hit_particles.tscn"
const PARTICLE_MANAGER_SCRIPT := "res://particle_manager.gd"

var failures: Array[String] = []


func reset_failures() -> void:
	failures.clear()


func _expect_true(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _expect_eq(actual: Variant, expected: Variant, message: String) -> void:
	if actual != expected:
		failures.append("%s (expected %s, got %s)" % [message, str(expected), str(actual)])


func test_fire_particles_scene_configuration() -> void:
	var scene := load(FIRE_PARTICLES_PATH) as PackedScene
	_expect_true(scene != null, "Fire particles scene should load")
	if scene == null:
		return

	var particles := scene.instantiate() as GPUParticles2D
	_expect_true(particles != null, "Fire particles root should be a GPUParticles2D")
	if particles == null:
		return

	_expect_true(particles.texture != null, "Fire particles should have a ribbon texture")
	_expect_true(particles.trail_enabled, "Fire particles should enable ribbon trails")
	var shader_mat := particles.material as ShaderMaterial
	_expect_true(
		shader_mat != null and shader_mat.shader != null,
		"Fire particles should use an additive fire trail ShaderMaterial"
	)

	var proc_mat := particles.process_material as ParticleProcessMaterial
	_expect_true(proc_mat != null, "Fire particles should have a ParticleProcessMaterial")
	if proc_mat != null:
		_expect_true(
			proc_mat.resource_local_to_scene,
			"Fire ParticleProcessMaterial should be local_to_scene"
		)
		_expect_true(proc_mat.spread > 0.0, "Fire particles should have non-zero spread")
		_expect_true(
			proc_mat.turbulence_noise_strength > 0.0,
			"Fire particles should have positive turbulence strength"
		)
		_expect_true(proc_mat.scale_curve != null, "Fire particles should have a scale_curve")
		_expect_true(proc_mat.color_ramp != null, "Fire particles should have a color_ramp")
		_expect_true(proc_mat.alpha_curve != null, "Fire particles should have an alpha_curve")
		_expect_true(proc_mat.turbulence_enabled, "Fire particles should enable turbulence")
		_expect_true(
			proc_mat.turbulence_influence_over_life != null,
			"Fire particles should modulate turbulence influence over life"
		)

	particles.free()


func test_particle_instances_are_unique_and_non_deterministic() -> void:
	var scene := load(FIRE_PARTICLES_PATH) as PackedScene
	var manager_script := load(PARTICLE_MANAGER_SCRIPT) as Script
	var manager: Node = manager_script.new()
	manager._rng.randomize()

	var instances: Array[GPUParticles2D] = []
	var seeds: Dictionary = {}
	var noise_speeds: Dictionary = {}
	var material_ids: Dictionary = {}

	for i in range(6):
		var particles := scene.instantiate() as GPUParticles2D
		var key_width := 20.0 + float(i) * 4.0
		manager.configure_particle_instance(particles, key_width)
		instances.append(particles)

		seeds[particles.seed] = true
		var mat := particles.process_material as ParticleProcessMaterial
		material_ids[mat.get_instance_id()] = true
		noise_speeds[mat.turbulence_noise_speed] = true
		_expect_true(
			is_equal_approx(mat.emission_box_extents.x, key_width / 2.0),
			"Emission box extent should match half of key width"
		)

	_expect_eq(
		material_ids.size(),
		instances.size(),
		"Each particle instance should own a distinct ParticleProcessMaterial"
	)
	_expect_true(
		seeds.size() > 1, "Spawned particle instances should receive different random seeds"
	)
	_expect_true(
		noise_speeds.size() > 1,
		"Spawned particle instances should receive different turbulence noise speeds"
	)

	for particles in instances:
		particles.free()
	manager.free()


func test_shared_material_is_duplicated_per_instance() -> void:
	var scene := load(NOTE_HIT_PARTICLES_PATH) as PackedScene
	var manager_script := load(PARTICLE_MANAGER_SCRIPT) as Script
	var manager: Node = manager_script.new()
	manager._rng.randomize()

	var p1 := scene.instantiate() as GPUParticles2D
	var p2 := scene.instantiate() as GPUParticles2D
	manager.configure_particle_instance(p1, 20.0)
	manager.configure_particle_instance(p2, 40.0)

	var m1 := p1.process_material as ParticleProcessMaterial
	var m2 := p2.process_material as ParticleProcessMaterial
	_expect_true(
		m1.get_instance_id() != m2.get_instance_id(),
		"Shared process_material should be duplicated per instance"
	)
	_expect_true(
		is_equal_approx(m1.emission_box_extents.x, 10.0),
		"First instance emission extent should remain 10.0"
	)
	_expect_true(
		is_equal_approx(m2.emission_box_extents.x, 20.0),
		"Second instance emission extent should be 20.0"
	)

	p1.free()
	p2.free()
	manager.free()
