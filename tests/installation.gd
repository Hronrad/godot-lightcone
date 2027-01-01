# Copyright (c) 2027 Hronrad
# SPDX-License-Identifier: MPL-2.0

# Standalone integration test. Run in a new project containing only the addon and this script.
extends SceneTree
const Lens = preload("res://addons/facet_lightcone/relativistic_lens.gd")

func _initialize() -> void:
	call_deferred("probe")

func snapshot() -> Image:
	for i in 4:
		await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func probe() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(800,450)
	var eye := Camera3D.new()
	root.add_child(eye)
	eye.current = true
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	eye.environment = env
	var target := MeshInstance3D.new()
	target.mesh = SphereMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color.RED
	target.material_override = mat
	root.add_child(target)
	# This sphere is behind the camera, 135 degrees from forward.
	target.position = Vector3(6,0,6)
	var lens := Lens.new()
	lens.enabled = false
	lens.motion = Lens.Motion.MANUAL
	lens.manual_beta = 0.98
	lens.doppler_strength = 0
	lens.beaming_strength = 0
	eye.add_child(lens)
	var native := await snapshot()
	lens.enabled = true
	var active := await snapshot()
	var observed := lens.observed_pixel(target.position)
	var err := lens.project_observed_ray(observed).distance_to(target.position.normalized())
	var p := Vector2i(observed)
	if not Rect2i(Vector2i.ZERO,active.get_size()).has_point(p):
		printerr("Expected the rear object to appear in the image")
		quit(1)
		return
	var color := active.get_pixelv(p)
	lens.capture_mask = 0
	var hidden := (await snapshot()).get_pixelv(p)
	var passed := color.r>0.9 and color.g<0.1 and hidden.r<0.1 and native.get_pixelv(p).r<0.1 and err<0.0001 and target.material_override==mat
	print("Rear sphere 135 deg at 0.98c -> ",observed," native ",native.get_pixelv(p)," sampled ",color," masked ",hidden," pick error ",err," PASS ",passed)
	quit(0 if passed else 1)
