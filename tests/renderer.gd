# Copyright (c) 2027 Hronrad
# SPDX-License-Identifier: MPL-2.0

# Run with a real renderer, not --headless. Compare actual framebuffer against
# analytic reference directions via a sky encoding the absolute world ray.
extends SceneTree

const Lens = preload("res://addons/facet_lightcone/relativistic_lens.gd")
var bad := 0
var camera := Camera3D.new()
var effect := Lens.new()
var size := Vector2i(640,360)

func _initialize() -> void:
	call_deferred("go")

func frame() -> Image:
	for n in 3:
		await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func check(ok: bool, label: String) -> void:
	if not ok:
		bad += 1
		printerr("FAIL ",label)

func go() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = size
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Sky.new()
	var mat := ShaderMaterial.new()
	mat.shader = Shader.new()
	mat.shader.code = "shader_type sky; void sky(){ COLOR=vec3(0.5)+EYEDIR*0.45; }"
	env.sky.sky_material = mat
	camera.environment = env
	camera.fov = 68.0
	root.add_child(camera)
	camera.current = true
	effect.motion = Lens.Motion.MANUAL
	effect.face_resolution = 256
	effect.doppler_strength = 0
	effect.beaming_strength = 0
	camera.add_child(effect)
	camera.rotation = Vector3(0.1,-0.5,0.03)
	var axis := -camera.global_basis.z
	var uses_srgb_output := RenderingServer.get_current_rendering_method() == "gl_compatibility"
	var captures := []
	for spec in [[0.,axis],[0.17,axis],[0.8,axis],[0.997,axis],[0.8,camera.global_basis.x],[0.75,camera.global_basis.y],[0.995,-axis],[0.9999,Vector3.FORWARD]]:
		effect.manual_beta = spec[0]
		effect.world_direction = spec[1]
		var image := await frame()
		var peak := 0.0
		var mean := 0.0
		var count := 0
		var pick := 0.0
		for y in range(3,image.get_height(),9):
			for x in range(6,image.get_width(),9):
				var pix := Vector2(x+0.5,y+0.5)
				var eye := camera.project_ray_normal(pix)
				var b: float = spec[0]
				var a: Vector3 = spec[1]
				var mu := a.dot(eye)
				var ray := ((eye-mu*a)*sqrt(1-b*b)+(mu-b)*a).normalized()
				var point := effect.project_observed_ray(pix)*20.0
				pick = maxf(pick,pix.distance_to(effect.observed_pixel(point)))
				var expected := Color(0.5+0.45*ray.x,0.5+0.45*ray.y,0.5+0.45*ray.z)
				if not uses_srgb_output:
					expected = expected.linear_to_srgb()
				var actual := image.get_pixel(x,y)
				var err := maxf(absf(actual.r-expected.r),maxf(absf(actual.g-expected.g),absf(actual.b-expected.b)))
				peak = maxf(peak,err)
				mean += err
				count += 1
		mean /= count
		print("beta=%.4f %s passes=%d mean=%.5f peak=%.5f pick=%.4f center=" % [spec[0],effect.projection_mode,effect.captures,mean,peak,pick],image.get_pixel(image.get_width()/2,image.get_height()/2))
		captures.append(effect.captures)
		check(mean < 0.012 and peak < 0.08,"direction map")
		check(pick<1.5,"round trip cursor")
	check(captures[0]==0 and captures[1]==1 and captures[3]==7,"adaptive passes")
	camera.rotation = Vector3.ZERO
	effect.world_direction = Vector3.FORWARD
	effect.manual_beta = 0.8
	effect.aberration = false
	mat.shader.code = "shader_type sky; void sky(){ COLOR=vec3(0.17); }"
	var base := (await frame()).get_pixel(320,180)
	effect.doppler_strength = 1
	effect.beaming_strength = 1
	var blue := (await frame()).get_pixel(320,180)
	effect.world_direction = Vector3.BACK
	var red := (await frame()).get_pixel(320,180)
	print("grey ",base," approaching ",blue," receding ",red)
	check(blue.b>blue.r and blue.b>base.b and red.r>red.b and red.b<base.b,"spectral shift")
	effect.split = 0.5
	var split := await frame()
	check(absf(split.get_pixel(100,180).g-base.g)<0.01 and split.get_pixel(540,180).b<base.b,"split")
	effect.enabled = false
	check(absf((await frame()).get_pixel(320,180).g-base.g)<0.01 and effect.captures==0,"restore")
	effect.enabled = true
	effect.aberration = true
	effect.split = 0.0
	effect.motion = Lens.Motion.VELOCITY
	effect.world_velocity = Vector3.RIGHT * 4.0
	effect.light_speed = 3.0
	effect.smoothing = 0.0
	await frame()
	check(absf(effect.beta-0.8)<0.00001 and effect.heading == Vector3.RIGHT, "proper velocity")
	effect.proper_velocity = false
	await frame()
	check(absf(effect.beta-0.9999)<0.00001, "coordinate speed clamp")
	effect.motion = Lens.Motion.TRACK
	effect.teleport_distance = 4
	camera.position = Vector3(20,0,0)
	await frame()
	camera.rotate_y(0.8)
	await frame()
	check(effect.captures==0 and effect.beta==0, "no speed from turning")
	camera.position.x += 10
	await RenderingServer.frame_post_draw
	check(effect.captures==0, "teleport")
	await process_frame
	camera.position.z -= 0.01
	await RenderingServer.frame_post_draw
	check(effect.beta>0 and effect.heading.is_equal_approx(Vector3.FORWARD), "automatic direction")
	effect.motion = Lens.Motion.MANUAL
	var alt := Camera3D.new()
	root.add_child(alt)
	alt.current = true
	await frame()
	check(not effect._layer.visible and effect.captures==0,"inactive camera releases view")
	camera.current = true
	await frame()
	check(effect._layer.visible and effect.captures>0,"camera restored")
	effect.queue_free()
	await frame()
	check(root.get_camera_3d()==camera and camera.cull_mask==1048575 and camera.fov==68.0,"cleanup")
	print("GPU FAILURES: ",bad)
	quit(1 if bad else 0)
