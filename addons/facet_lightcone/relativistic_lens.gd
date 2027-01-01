# Copyright (c) 2027 Hronrad
# SPDX-License-Identifier: MPL-2.0

@tool
@icon("lens.svg")
class_name RelativisticLens
extends Node
## Special-relativistic observer optics for a perspective Camera3D.
## Attach as a child. Only the current camera draws an overlay. World-space units.
## Native 3D remains untouched, including collision, motion and game clocks.

const Optics = preload("optics.gd")
const Resolve = preload("projection.gdshader")
const Spectrum = preload("spectrum.tres")
const FACE_UNIFORMS := [&"face_f",&"face_r",&"face_b",&"face_l",&"face_u",&"face_d"]
enum Motion { TRACK, VELOCITY, MANUAL }
enum Exposure { ADAPTED, FIXED }

@export var enabled := true
## TRACK follows world displacement. VELOCITY accepts a game velocity. MANUAL sets v/c directly.
@export var motion := Motion.TRACK
## An optional player/vehicle, to exclude camera bob or third-person orbit from speed.
@export var motion_source: Node3D
## World units per second.
@export_range(0.001, 1000.0, 0.01, "or_greater") var light_speed := 12.0
## Map proper velocity u to v/c = u/sqrt(c^2+u^2). Disable for ordinary coordinate velocity v.
@export var proper_velocity := true
@export var world_velocity := Vector3.ZERO
@export_range(0.0, 0.9999, 0.0001) var manual_beta := 0.8
@export var world_direction := Vector3.FORWARD
## Filter time in seconds. Zero means instantaneous. Manual mode ignores smoothing.
@export_range(0, 1, 0.01) var smoothing := 0.07
## Displacements larger than this many world units in one frame reset tracking. Zero disables.
@export_range(0, 500, 0.1, "or_greater") var teleport_distance := 30.0

@export_group("Optics")
@export var aberration := true
@export_range(0.0, 1.0) var doppler_strength := 1.0
@export_range(0.0, 1.0) var beaming_strength := 1.0
@export var exposure := Exposure.ADAPTED
## Fraction of native view retained on the left. Uses no extra capture.
@export_range(0.0, 1.0) var split := 0.0
## Additional filter on the parent camera's cull mask.
@export_flags_3d_render var capture_mask := 0xfffff

@export_group("Sampling")
@export_range(0.25, 1.5, 0.05) var resolution_scale := 1.0
@export_range(128, 2048, 32) var face_resolution := 608
@export var rear_detail := true
## Reference mode for checking the automatic projection switch.
@export var force_panorama := false
## Prefer a negative layer so standard HUD elements remain above the effect.
@export_range(-128, 128) var output_layer := -1

## Filtered beta, heading and active capture count for instrumentation.
var beta := 0.0
var heading := Vector3.FORWARD
var projection_mode := "native"
var captures := 0
var _camera: Camera3D
var _layer: CanvasLayer
var _material: ShaderMaterial
var _views: Array[SubViewport] = []
var _lenses: Array[Camera3D] = []
var _last := Vector3.ZERO
var _was_tracking := false
var _filtered := Vector3.ZERO
var _size := Vector2.ZERO
var _tan := Vector2.ONE
var _pose := Transform3D.IDENTITY

func _get_configuration_warnings() -> PackedStringArray:
	if not get_parent() is Camera3D:
		return ["Place RelativisticLens directly under a Camera3D."]
	if get_parent().projection != Camera3D.PROJECTION_PERSPECTIVE:
		return ["Lightcone requires perspective projection."]
	return []

func _ready() -> void:
	if Engine.is_editor_hint() or not get_parent() is Camera3D:
		set_process(false)
		return
	_camera = get_parent()
	process_priority = 500
	_material = ShaderMaterial.new()
	_material.shader = Resolve
	_set_param(&"response", Spectrum)
	# Source viewports inherit the current World3D. No scene duplication.
	for i in 7:
		var v := SubViewport.new()
		v.name = "LightconePass%d" % i
		v.size = Vector2i(4,4)
		v.render_target_update_mode = SubViewport.UPDATE_DISABLED
		v.gui_disable_input = true
		v.handle_input_locally = false
		v.physics_object_picking = false
		v.audio_listener_enable_3d = false
		v.positional_shadow_atlas_size = 1024
		add_child(v, false, Node.INTERNAL_MODE_BACK)
		var cam := Camera3D.new()
		cam.keep_aspect = Camera3D.KEEP_HEIGHT
		v.add_child(cam)
		cam.current = true
		_views.append(v)
		_lenses.append(cam)
		_set_param(&"plate" if i == 6 else FACE_UNIFORMS[i],v.get_texture())
	_layer = CanvasLayer.new()
	_layer.layer = output_layer
	add_child(_layer, false, Node.INTERNAL_MODE_BACK)
	var quad := ColorRect.new()
	quad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	quad.material = _material
	_layer.add_child(quad)
	quad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_layer.visible = false

func _set_param(id: StringName, value: Variant) -> void:
	_material.set_shader_parameter(id,value)

## Call when changing levels, wrapping space, or teleporting.
func reset_motion() -> void:
	_was_tracking = false
	_filtered = Vector3.ZERO
	beta = 0.0

func _sample_motion(delta: float) -> void:
	var source := motion_source if is_instance_valid(motion_source) else _camera
	var position := source.global_position
	var step := position-_last
	_last = position
	if motion == Motion.MANUAL:
		_was_tracking = false
		beta = clampf(manual_beta,0,Optics.LIMIT) if not world_direction.is_zero_approx() else 0.0
		if beta > 0.0:
			heading = world_direction.normalized()
		return
	if motion == Motion.TRACK:
		if not _was_tracking or delta <= 0.0 or (teleport_distance>0 and step.length()>teleport_distance):
			reset_motion()
			_was_tracking = true
			return
	else:
		_was_tracking = false
	var velocity := world_velocity if motion == Motion.VELOCITY else step/delta
	_filtered = _filtered.lerp(velocity,1.0-exp(-delta/smoothing)) if smoothing>0.0 else velocity
	var u := _filtered.length()/maxf(light_speed,0.000001)
	beta = minf(Optics.LIMIT, u/sqrt(1.0+u*u) if proper_velocity else u)
	if beta > 0.00001:
		heading = _filtered.normalized()

func _capture(i: int, rotation: Basis, pixels: Vector2i, tangent: float) -> void:
	var vp := _views[i]
	var cam := _lenses[i]
	if vp.size != pixels:
		vp.size = pixels
	var parent_view := get_viewport()
	vp.msaa_3d = parent_view.msaa_3d
	vp.screen_space_aa = parent_view.screen_space_aa
	cam.environment = _camera.environment
	cam.attributes = _camera.attributes
	cam.cull_mask = _camera.cull_mask & capture_mask
	cam.set_perspective(rad_to_deg(2.0*atan(tangent)),_camera.near,_camera.far)
	cam.global_transform = Transform3D(_pose.basis*rotation,_pose.origin)
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	captures += 1

func _plate(rotation: Basis, pixels: Vector2i, tangent: float) -> void:
	_capture(6,rotation,pixels,tangent)
	_set_param(&"to_plate",rotation.transposed())
	_set_param(&"plate_scale",Vector2(float(pixels.y)/pixels.x,-1.0)*(0.5/tangent))

func _process(delta: float) -> void:
	captures = 0
	projection_mode = "native"
	if not is_instance_valid(_camera) or not _camera.is_current() or _camera.projection != Camera3D.PROJECTION_PERSPECTIVE:
		_layer.visible = false
		reset_motion()
		return
	_pose = _camera.get_camera_transform().orthonormalized()
	_size = get_viewport().get_visible_rect().size
	_tan = Optics.half_tangent(_camera,_size.aspect())
	_sample_motion(delta)
	_layer.visible = enabled and beta>0.00001 and split<1.0 and (aberration or doppler_strength+beaming_strength>0.0)
	if not _layer.visible:
		return
	_layer.layer = output_layer
	var a := (_pose.basis.transposed()*heading).normalized()
	var b := beta if aberration else 0.0
	var sky := Optics.cap(_tan,a,b)
	var wide := force_panorama or sky.w<0.36
	var detail := 0.0
	if not wide:
		projection_mode = "single"
		var pole := Vector3(sky.x,sky.y,sky.z)
		var rotation := Basis(Quaternion(Vector3.FORWARD,pole))
		var extent := Optics.fit(_tan,a,b,rotation.transposed())
		var pixels := Vector2i((_size*resolution_scale).round()).maxi(16).mini(4096)
		var tangent := maxf(extent.y,extent.x/float(pixels.x)*pixels.y)
		_plate(rotation,pixels,tangent)
	else:
		projection_mode = "panorama"
		var n := clampi(roundi(face_resolution*resolution_scale),64,3072)
		var guard := 1.0+4.0/n
		_set_param(&"face_scale",0.5/guard)
		for i in 6:
			if Optics.face_required(i,sky):
				_capture(i,Basis.looking_at(Optics.NORMALS[i],Optics.UPS[i]),Vector2i(n,n),guard)
		if rear_detail and b>0.991:
			detail = smoothstep(0.991,0.996,b)
			var radius := 2.0*atan(4.61*sqrt((1.0-b)/(1.0+b)))
			var rot := Basis(Quaternion(Vector3.FORWARD,a))*Basis(Vector3.UP,PI)
			_plate(rot,Vector2i(n,n),tan(radius))
			projection_mode = "panorama+rear"
	_set_param(&"aperture",_tan)
	_set_param(&"axis",a)
	_set_param(&"beta",beta)
	_set_param(&"panorama",wide)
	_set_param(&"aberration",aberration)
	_set_param(&"detail",detail)
	_set_param(&"hue_amount",doppler_strength)
	_set_param(&"gain_amount",beaming_strength)
	_set_param(&"fixed_exposure",exposure == Exposure.FIXED)
	_set_param(&"split",split)
	_set_param(&"linear_output",get_viewport().use_hdr_2d)

## Get the stationary-world ray for a cursor or crosshair, including split-screen comparison.
func project_observed_ray(pixel: Vector2) -> Vector3:
	var s := _camera.project_ray_normal(pixel)
	if not aberration or not _layer.visible or pixel.x<_size.x*split:
		return s
	return Optics.boost(s,heading,beta)

## Return screen coordinates of a stationary world point in the boosted view.
## INFINITE components mean behind the observer. Split-screen clipping is caller-controlled.
func observed_pixel(point: Vector3) -> Vector2:
	var d := (point-_pose.origin).normalized()
	if aberration and _layer.visible:
		d = Optics.boost(d,heading,-beta)
	var v := _pose.basis.transposed()*d
	if v.z >= -0.000001:
		return Vector2.INF
	return (Vector2(v.x,-v.y)/(-v.z)/_tan+Vector2.ONE)*0.5*_size

func doppler_at(pixel: Vector2) -> float:
	if not _layer.visible or pixel.x<_size.x*split:
		return 1.0
	return Optics.doppler(_camera.project_ray_normal(pixel),heading,beta)
