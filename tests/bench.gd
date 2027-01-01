# Copyright (c) 2027 Hronrad
# SPDX-License-Identifier: MPL-2.0

extends SceneTree
func _initialize() -> void:
	call_deferred("bench")

func bench() -> void:
	var coast = load("res://demo/coast.tscn").instantiate()
	root.add_child(coast)
	coast.external_control = true
	var effect = coast.lens
	print("output ",root.size," • face ",effect.face_resolution," • camera ",coast.eye.fov)
	for b in [0.,0.17,0.8,0.995]:
		effect.manual_beta=b
		for i in 18:
			await RenderingServer.frame_post_draw
		var times := PackedFloat64Array()
		for i in 100:
			var start := Time.get_ticks_usec()
			coast.eye.position.z -= .07
			await RenderingServer.frame_post_draw
			times.append(float(Time.get_ticks_usec()-start)*.001)
		times.sort()
		print("%.3fc   extra %d   median %.2f ms   p95 %.2f ms" % [b,effect.captures,times[50],times[94]])
	quit()
