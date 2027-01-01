# Copyright (c) 2027 Hronrad
# SPDX-License-Identifier: MPL-2.0

# Fixed-time capture for the optional silent comparison clip.
extends SceneTree

func _initialize() -> void:
	call_deferred("go")

func go() -> void:
	var scene = load("res://demo/coast.tscn").instantiate()
	root.add_child(scene)
	scene.external_control = true
	scene.lens.face_resolution = 880
	var z := 0.0
	for frame in 600:
		var t := frame/30.0
		var rise := smoothstep(0.9,4.0,t)
		var pan := smoothstep(6.5,8.8,t)-smoothstep(9.1,11.25,t)
		var boost := smoothstep(11.6,15.9,t)
		var end := smoothstep(17.,19.6,t)
		var b := (atanh(0.8)*rise+(atanh(0.9999)-atanh(0.8))*boost)*(1.0-end)
		scene.lens.manual_beta = tanh(b)
		scene.lens.world_direction = Vector3.FORWARD
		scene.eye.rotation = Vector3(pan*0.13,pan*1.68,0)
		scene.compare = t>=4.25 and t<6.4
		scene.lens.split = 0.5 if scene.compare else 0.
		scene.preset = 0 if b<0.001 else (2 if t<11.6 else 5)
		z -= (5.0*smoothstep(6.35,7.4,t)+5.0*boost)*(1.0-end)/30.0
		scene.eye.position.z = z
		scene.frozen = t<=6.4 or t>=19.6
		await RenderingServer.frame_post_draw
	quit()
