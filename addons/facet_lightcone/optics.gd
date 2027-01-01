# Copyright (c) 2027 Hronrad
# SPDX-License-Identifier: MPL-2.0

## Source and eye rays point outwards. Godot camera coordinates use forward = -Z.
## The direction argument is a unit vector in the same frame as the rays.
extends RefCounted

const LIMIT := 0.9999
const NORMALS := [Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT, Vector3.UP, Vector3.DOWN]
const UPS := [Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP, Vector3.BACK, Vector3.FORWARD]

static func boost(ray: Vector3, axis: Vector3, beta: float) -> Vector3:
	# Use |s-a|² / 2 in place of 1-dot(s,a) near the forward pole.
	var a := axis if beta >= 0.0 else -axis
	var b := minf(absf(beta), LIMIT)
	var k := 0.5 * ray.distance_squared_to(a)
	var ig := sqrt((1.0-b)*(1.0+b))
	return ((ray - a*(1.0-k))*ig + a*((1.0-b)-k)).normalized()

static func doppler(ray: Vector3, axis: Vector3, beta: float) -> float:
	var b := clampf(beta, -LIMIT, LIMIT)
	return sqrt((1.0-b)*(1.0+b)) / ((1.0-b)+0.5*b*ray.distance_squared_to(axis))

static func half_tangent(camera: Camera3D, aspect: float) -> Vector2:
	var t := tan(deg_to_rad(camera.fov)*0.5)
	if camera.keep_aspect == Camera3D.KEEP_WIDTH:
		return Vector2(t, t/aspect)
	return Vector2(t*aspect, t)

# The transformed corner cap is still a spherical cap. Store (unit pole, cutoff).
static func cap(t: Vector2, a: Vector3, b: float) -> Vector4:
	var ig := sqrt((1.0-b)*(1.0+b))
	var cut := 1.0/sqrt(1.0+t.length_squared())
	var pole := Vector3.FORWARD*ig + a*(-a.z*(1.0-ig)-cut*b)
	var length := pole.length()
	return Vector4(pole.x,pole.y,pole.z,cut+b*a.z)/length

# Conservative culling. Each face is contained in a cap of radius acos(1/sqrt(3)).
static func face_required(face: int, sky: Vector4) -> bool:
	if sky.w <= -0.57735:
		return true
	var pole := Vector3(sky.x,sky.y,sky.z)
	var bound := sky.w*0.577350269 - 0.816496581*sqrt(maxf(0.0,1.0-sky.w*sky.w))
	return pole.dot(NORMALS[face]) >= bound - 0.012

# Tight symmetric perspective fit. Along any edge the projected coordinate is
# (A t + B + C sqrt(L+t²)) / (E t + F + G sqrt(L+t²)).
# Its absolute maximum occurs at a corner or at a root of a quadratic.
static func _edge(u: Vector3, v: Vector3, c: Vector3, i: int, l: float, r: float) -> float:
	var h := u[i]*v.z-v[i]*u.z
	var j := (u[i]*c.z-c[i]*u.z)*l
	var k := c[i]*v.z-v[i]*c.z
	var aa := h*h-k*k
	var bb := -j*k
	var cc := h*h*l-j*j
	var disc := bb*bb-aa*cc
	var ts := [-r,r]
	if disc >= 0.0:
		var q := -bb - (sqrt(disc) if bb >= 0.0 else -sqrt(disc))
		if aa != 0.0:
			ts.append(q/aa)
		if q != 0.0:
			ts.append(cc/q)
	var best := 0.0
	for t: float in ts:
		if absf(t) <= r:
			var p := u*t + v + c*sqrt(l+t*t)
			best = maxf(best,absf(p[i]/p.z))
	return best

static func fit(t: Vector2, a: Vector3, b: float, inv: Basis) -> Vector2:
	var ig := sqrt((1.0-b)*(1.0+b))
	var x := inv*(Vector3.RIGHT*ig + a*(a.x*(1.0-ig)))
	var y := inv*(Vector3.UP*ig + a*(a.y*(1.0-ig)))
	var f := inv*(Vector3.FORWARD*ig - a*(a.z*(1.0-ig)))
	var c := inv*(-a*b)
	var extent := Vector2.ZERO
	for i in 2:
		for side: float in [-1.0,1.0]:
			extent[i] = maxf(extent[i],_edge(y,f+x*(t.x*side),c,i,1.0+t.x*t.x,t.y))
			extent[i] = maxf(extent[i],_edge(x,f+y*(t.y*side),c,i,1.0+t.y*t.y,t.x))
	return extent*1.004
