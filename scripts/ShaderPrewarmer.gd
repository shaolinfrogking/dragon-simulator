class_name ShaderPrewarmer
extends Node3D
## Compiles all 13 custom unshaded GLSL shaders during startup so there is zero mid-flight stutter.

const SHADER_PATHS := [
	"res://assets/shaders/sky_dome.gdshader",
	"res://assets/shaders/world_lit.gdshader",
	"res://assets/shaders/city_windows.gdshader",
	"res://assets/shaders/water_shimmer.gdshader",
	"res://assets/shaders/urban_ground.gdshader",
	"res://assets/shaders/traffic_stream.gdshader",
	"res://assets/shaders/dragon_orb.gdshader",
	"res://assets/shaders/fire_breath.gdshader",
	"res://assets/shaders/cloud_puff.gdshader",
	"res://assets/shaders/sky_ring.gdshader",
	"res://assets/shaders/thermal_updraft.gdshader",
	"res://assets/shaders/neon_sign.gdshader",
	"res://assets/shaders/dragon_scale.gdshader",
]

var _frames_left := 3
var _done := false

func start_prewarm(cam: Camera3D) -> void:
	if _done or cam == null:
		return
	var quad := QuadMesh.new()
	quad.size = Vector2(0.02, 0.02)
	for i in SHADER_PATHS.size():
		var sh := load(SHADER_PATHS[i]) as Shader
		if sh == null:
			continue
		var mat := ShaderMaterial.new()
		mat.shader = sh
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		mi.material_override = mat
		mi.position = Vector3(-0.48 + float(i) * 0.08, -0.45, -1.5)
		cam.add_child(mi)
		mi.add_to_group("_prewarm_quad")
	_frames_left = 3

func _process(_delta: float) -> void:
	if _done:
		return
	_frames_left -= 1
	if _frames_left <= 0:
		_done = true
		for n in get_tree().get_nodes_in_group("_prewarm_quad"):
			if is_instance_valid(n):
				n.queue_free()
		set_process(false)
