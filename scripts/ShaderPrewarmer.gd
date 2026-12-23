class_name ShaderPrewarmer
extends Node3D

var _frames_left := 0
var _holder: Node3D

func start_prewarm(cam: Camera3D) -> void:
	_holder = Node3D.new()
	_holder.name = "ShaderPrewarmHolder"
	cam.add_child(_holder)

	var shader_paths := [
		"res://assets/shaders/sky_dome.gdshader",
		"res://assets/shaders/water_shimmer.gdshader",
		"res://assets/shaders/world_lit.gdshader",
		"res://assets/shaders/city_windows.gdshader",
		"res://assets/shaders/urban_ground.gdshader",
		"res://assets/shaders/traffic_stream.gdshader",
		"res://assets/shaders/cloud_puff.gdshader",
		"res://assets/shaders/dragon_scale.gdshader",
		"res://assets/shaders/dragon_wing.gdshader",
		"res://assets/shaders/fire_breath.gdshader",
		"res://assets/shaders/billboard_fire.gdshader",
		"res://assets/shaders/billboard_smoke.gdshader",
		"res://assets/shaders/roar_shockwave.gdshader",
		"res://assets/shaders/pedestrian.gdshader",
		"res://assets/shaders/neon_sign.gdshader",
		"res://assets/shaders/weather_particle.gdshader",
	]
	var quad := QuadMesh.new()
	quad.size = Vector2(0.02, 0.02)
	for i in shader_paths.size():
		var sh := load(shader_paths[i])
		if sh == null:
			continue
		var mat := ShaderMaterial.new()
		mat.shader = sh
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		mi.material_override = mat
		mi.position = Vector3(-0.3 + float(i) * 0.05, -0.3, -1.2)
		_holder.add_child(mi)
	_frames_left = 3

func _process(_delta: float) -> void:
	if _frames_left > 0:
		_frames_left -= 1
		if _frames_left == 0 and is_instance_valid(_holder):
			_holder.queue_free()
