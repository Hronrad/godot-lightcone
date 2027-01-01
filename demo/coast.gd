# Copyright (c) 2027 Hronrad
# SPDX-License-Identifier: MPL-2.0

extends Node3D

const STOPS := [0.0,0.35,0.8,0.95,0.995,0.9999]
@onready var eye: Camera3D = $Eye
@onready var lens := $Eye/RelativisticLens
@onready var hud := $Panel/Instruments
var preset := 2
var elapsed := 0.0
var target_beta := 0.8
var rapidity := 0.0
var frozen := true
var travel := Vector3.ZERO
var axis := Vector3.FORWARD
var on := true
var chroma := true
var compare := false
var external_control := false
var look := Vector2.ZERO

func _ready() -> void:
	DisplayServer.window_set_min_size(Vector2i(740,420))
	lens.process_priority = 500
	hud.process_priority = 600
	get_window().focus_exited.connect(_release)
	if "--atlas" in OS.get_cmdline_user_args():
		external_control = true
		call_deferred("_atlas")

func _release() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func tune(index: int) -> void:
	elapsed = 10.0
	if not frozen:
		axis = -eye.global_basis.z
	travel = Vector3.ZERO
	frozen = true
	preset = clampi(index,0,STOPS.size()-1)
	target_beta = STOPS[preset]
	on = true

func reset() -> void:
	eye.position = Vector3(0,1.7,0)
	look = Vector2.ZERO
	eye.rotation = Vector3.ZERO
	axis = Vector3.FORWARD
	tune(2)
	elapsed = 0.0
	rapidity = 0.0
	compare = false
	chroma = true
	lens.exposure = 0
	lens.manual_beta = 0.0

func _unhandled_input(event: InputEvent) -> void:
	if external_control:
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			tune(preset+1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			tune(preset-1)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			var hit: int = hud.stop_at(event.position) if hud.visible and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED else -1
			if hit >= 0:
				tune(hit)
			else:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		look -= event.screen_relative*0.0025
		look.y = clampf(look.y,-1.54,1.54)
		eye.rotation = Vector3(look.y,look.x,0)
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode >= KEY_1 and event.keycode <= KEY_6:
			tune(event.keycode-KEY_1)
		match event.keycode:
			KEY_ESCAPE: _release()
			KEY_N: on = not on
			KEY_H: hud.visible = not hud.visible
			KEY_TAB: compare = not compare
			KEY_R: reset()
			KEY_F: lens.exposure = 1-lens.exposure
			KEY_C: chroma = not chroma
			KEY_Q: axis = -eye.global_basis.z
			KEY_B: axis = -axis

func _process(delta: float) -> void:
	if external_control:
		return
	var dt := minf(delta,0.05)
	elapsed += dt
	var wish := Vector3.ZERO
	if DisplayServer.window_is_focused():
		wish = eye.basis * Vector3(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),0,
			float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
		wish.y += float(Input.is_key_pressed(KEY_SPACE))-float(Input.is_key_pressed(KEY_CTRL))
	if not wish.is_zero_approx():
		frozen = false
		elapsed = 10.0
	if frozen:
		if elapsed<4.5:
			rapidity = atanh(target_beta)*smoothstep(1.0,4.5,elapsed)
		else:
			rapidity = lerpf(rapidity,atanh(target_beta),1-exp(-dt*5.5))
	else:
		var speed := 25.0 if Input.is_key_pressed(KEY_SHIFT) else 6.0
		travel = travel.lerp(wish.normalized()*speed,1-exp(-dt*6.5))
		eye.position += travel*dt
		eye.position.y = maxf(0.8,eye.position.y)
		if eye.position.y<=0.8:
			travel.y = maxf(travel.y,0.0)
		if travel.length()>0.01:
			axis = travel.normalized()
		# Travel measured in distance per unit proper time, c = 3.0 here.
		rapidity = asinh(travel.length()/3.0)
	lens.manual_beta = tanh(rapidity)
	lens.world_direction = axis
	lens.enabled = on and not Input.is_key_pressed(KEY_T)
	lens.split = 0.5 if compare else 0.0
	lens.doppler_strength = 1.0 if chroma else 0.0
	lens.beaming_strength = lens.doppler_strength

func _atlas() -> void:
	var dest := "res://.work" if OS.has_feature("editor") else "user://atlas"
	var directory := ProjectSettings.globalize_path(dest)
	if DirAccess.make_dir_recursive_absolute(directory) != OK:
		push_error("Cannot create atlas output directory")
		get_tree().quit(1)
		return
	for item in [["rest",0.,0.,false],["front",.8,0.,false],["half",.8,0.,true],["near",.995,0.,false],["side",.8,1.44,false],["back",.8,PI,false]]:
		target_beta = item[1]
		preset = STOPS.find(target_beta)
		lens.manual_beta = target_beta
		lens.split = 0.5 if item[3] else 0.
		compare = item[3]
		eye.rotation.y = item[2]
		for frame in 6:
			await RenderingServer.frame_post_draw
		var out := directory.path_join("%s.png"%item[0])
		if get_viewport().get_texture().get_image().save_png(out) != OK:
			get_tree().quit(1)
			return
		print(item[0]," • ",lens.projection_mode," • ",lens.captures)
	get_tree().quit()
