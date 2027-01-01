# Copyright (c) 2027 Hronrad
# SPDX-License-Identifier: MPL-2.0

# Run headless. Sweep the principal boost, arbitrary roll-relative velocities,
# keep-aspect results, ultra-wide and portrait formats. No GPU or scene assets.
extends SceneTree
const O = preload("res://addons/facet_lightcone/optics.gd")

func _initialize() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 91801
	var directions := [Vector3.FORWARD,Vector3.RIGHT,Vector3.BACK,Vector3.UP,Vector3.LEFT,Vector3.DOWN]
	var misses := 0
	var count := 0
	var worst := 0.0
	var edge_margin := 1.0
	for b: float in [0.,0.01,0.25,0.59,0.8,0.95,0.995,0.9999]:
		for j in 100:
			var a := Vector3(rng.randf_range(-1,1),rng.randf_range(-1,1),rng.randf_range(-1,1)).normalized()
			if j<6:
				a = directions[j]
			var sy := tan(deg_to_rad(rng.randf_range(27.,105.))/2.)
			var t := Vector2(sy*rng.randf_range(0.52,2.7),sy)
			var cap := O.cap(t,a,b)
			var pole := Vector3(cap.x,cap.y,cap.z)
			var inv := Basis(Quaternion(Vector3.FORWARD,pole)).transposed()
			var extent := O.fit(t,a,b,inv) if cap.w>=0.36 else Vector2.ZERO
			for y in range(-4,5):
				for x in range(-7,8):
					var s := Vector3(x*t.x/7.,y*t.y/4.,-1.).normalized()
					var d := O.boost(s,a,b)
					worst = maxf(worst,O.boost(d,a,-b).distance_to(s))
					var face := 0
					for i in range(1,6):
						if d.dot(O.NORMALS[i])>d.dot(O.NORMALS[face]):
							face = i
					if cap.w>=0.36:
						var p := inv*d
						var ratio := Vector2(p.x,p.y).abs()/(-p.z)/extent
						edge_margin = minf(edge_margin,1.-maxf(ratio.x,ratio.y))
						if ratio.x>1 or ratio.y>1 or p.z>=0:
							misses+=1
					elif not O.face_required(face,cap):
						misses+=1
					count+=1
	var f := Vector3.FORWARD
	var pass_d := is_equal_approx(O.doppler(f,f,.8),3.0) and is_equal_approx(O.doppler(-f,f,.8),1./3.) and is_equal_approx(O.doppler(Vector3.RIGHT,f,.8),.6)
	var pass_p := absf(rad_to_deg(O.boost(Vector3.RIGHT,f,-.8).angle_to(f))-36.869898)<.001
	print("Rays ",count,"  projection misses ",misses,"  reverse error (chord) ",worst,"  minimum fit margin ",edge_margin,"  Doppler ",pass_d,"  side angle ",pass_p)
	quit(0 if misses==0 and worst<0.001 and pass_d and pass_p else 1)
