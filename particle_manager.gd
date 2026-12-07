extends Node

# -- Configuration --
@export var particle_scene: PackedScene = preload("res://components/fire_particles.tscn")
@export var saber_scene: PackedScene = preload("res://components/Saber.tscn")

# -- State --
var keyboard_y: float = 0.0
var _key_flares: Dictionary[int, ColorRect] = {}

# -- References --
@onready var keyboard: Keyboard = %VisualKeyboard


func _ready() -> void:
	if not keyboard.is_node_ready():
		await keyboard.ready
	keyboard_y = keyboard.position.y


func _on_note_hit_target(note_data: NoteData) -> void:
	var x := keyboard.get_key_x(note_data.pitch)
	var key_size := keyboard.get_key_width(note_data.pitch)
	var vel := clampf(note_data.velocity, 0.15, 1.0)
	var note_color := Globals.get_note_color(note_data.pitch, vel)

	_spawn_particles(x, key_size, vel, note_color)
	_trigger_key_flare(note_data.pitch, x, key_size, vel, note_color)


func _spawn_particles(x: float, key_size: float, vel: float, note_color: Color) -> void:
	if particle_scene == null:
		return

	var particles := particle_scene.instantiate() as GPUParticles2D
	particles.position = Vector2(x, keyboard_y)
	particles.z_index = 12
	particles.amount_ratio = lerpf(0.45, 1.0, vel)

	# HDR-boosted moonlight tint so sparks pick up subtle WorldEnvironment bloom
	var boost := lerpf(0.95, 1.5, vel)
	var spark_tint := note_color.lerp(Globals.MOONLIGHT_HIGHLIGHT, 0.35)
	particles.modulate = Color(
		spark_tint.r * boost, spark_tint.g * boost, spark_tint.b * boost, 1.0
	)

	var mat := particles.process_material as ParticleProcessMaterial
	if mat:
		mat.emission_box_extents.x = key_size * 0.45
		mat.initial_velocity_min = lerpf(110.0, 175.0, vel)
		mat.initial_velocity_max = lerpf(240.0, 380.0, vel)

	particles.finished.connect(particles.queue_free)
	particles.emitting = true
	add_child(particles)


func _trigger_key_flare(
	pitch: int,
	x: float,
	key_size: float,
	vel: float,
	note_color: Color,
) -> void:
	if saber_scene == null:
		return

	var flare: ColorRect = _key_flares.get(pitch)
	if flare == null or not is_instance_valid(flare):
		flare = saber_scene.instantiate() as ColorRect
		flare.z_index = 9
		add_child(flare)
		_key_flares[pitch] = flare

	var flare_width := key_size * 2.8
	var flare_height := lerpf(115.0, 220.0, vel)
	flare.size = Vector2(flare_width, flare_height)
	flare.position = Vector2(x - flare_width * 0.5, keyboard_y - flare_height)

	var flare_color := note_color.lerp(Globals.MOONLIGHT_HIGHLIGHT, 0.35)
	flare.call("hit", flare_color, lerpf(0.85, 1.6, vel))
