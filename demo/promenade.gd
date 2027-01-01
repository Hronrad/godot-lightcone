# Copyright (c) 2027 Hronrad
# SPDX-License-Identifier: MPL-2.0

extends Node3D
## The station has no dependency on the lens. Every camera sees ordinary geometry.
## Bake the details into one mesh and shade the fixed architecture analytically.

const TEAL = Color("235366")
const INK = Color("153244")
const DARK = Color("11232e")
const TILE = Color("85c8c4")
const IVORY = Color("fff2d4")
const GOLD = Color("d18742")
const LIGHT = Color("ffdf9b")
const SILVER = Color("bac6c5")
const FACETS = 10

var _xyz := PackedVector3Array()
var _norm := PackedVector3Array()
var _tint := PackedColorArray()
var _kind := PackedVector2Array()
var _idx := PackedInt32Array()

func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color, tag: float, normal: Vector3) -> void:
	var first := _xyz.size()
	_xyz.append(a)
	_xyz.append(b)
	_xyz.append(c)
	_xyz.append(d)
	for i in 4:
		_norm.append(normal)
		_tint.append(color)
		_kind.append(Vector2(tag,0))
	for k in [0,1,2,2,3,0]:
		_idx.append(first+k)

func _box(p: Vector3, size: Vector3, color: Color, family: float=0., basis: Basis=Basis.IDENTITY) -> void:
	var a := basis.x*size.x*.5
	var b := basis.y*size.y*.5
	var c := basis.z*size.z*.5
	for i in 3:
		var normal := c.normalized()
		_quad(p-a-b+c,p+a-b+c,p+a+b+c,p-a+b+c,color,family,normal)
		_quad(p-a-b-c,p+a-b-c,p+a+b-c,p-a+b-c,color,family,-normal)
		var t := a
		a=b
		b=c
		c=t

func _tube(a: Vector3, b: Vector3, r: float, color: Color, family: float=0., steps: int=FACETS, taper: float=1.) -> void:
	var axis := (b-a).normalized()
	var u := axis.cross(Vector3.RIGHT if absf(axis.x)<.85 else Vector3.UP).normalized()
	var v := axis.cross(u)
	var prev := u
	for i in range(1,steps+1):
		var ang := TAU*i/steps
		var k := u*cos(ang)+v*sin(ang)
		_quad(a+prev*r,a+k*r,b+k*(taper*r),b+prev*(taper*r),color,family,(prev+k).normalized())
		prev=k

func _orb(p: Vector3, r: float, color: Color) -> void:
	for j in range(0,6):
		var angle := (float(j)/6.-.5)*PI
		var rad := r*cos(angle)
		var next := angle+PI/6.
		_tube(p+Vector3.UP*r*sin(angle),p+Vector3.UP*r*sin(next),maxf(rad,.001),color,2.,12,r*cos(next)/maxf(rad,.001))

func _arch(z: float, center: float, radius: float, depth: float, thickness: float, color: Color, family: float=0.,sweep: float=PI) -> void:
	var count := ceili(32*sweep/PI)
	for side in [-1.,1.]:
		for i in count:
			var a := sweep*.5*(i+.5)/count
			var x: float = radius*cos(a)*side
			var y := radius*sin(a)
			_box(Vector3(x,center+y,z),Vector3(thickness,2.*(radius+thickness*.5)*tan(sweep*.25/count),depth),color,family,Basis(Vector3.BACK,a*side))

func _column(x: float,z: float,west: float,major: bool) -> void:
	var top := 3.65 if major else 3.36
	_box(Vector3(x,.32,z),Vector3(.72,.64,.72),INK)
	_box(Vector3(x,.11,z),Vector3(.84,.22,.85),DARK)
	_box(Vector3(x,.31,z),Vector3(.74,.052,.74),GOLD,1.)
	_box(Vector3(x,.64,z),Vector3(.75,.085,.76),GOLD,1.)
	_box(Vector3(x,top*.5+.33,z),Vector3(.45,top-.65,.45),TEAL)
	for f in [-1.,1.]:
		_box(Vector3(x,top*.5+.28,z+.235*f),Vector3(.28,top-1.14,.022),INK)
		_box(Vector3(x,top*.5+.29,z+.251*f),Vector3(.031,top-1.27,.016),GOLD,1.)
		_box(Vector3(x-.233*west,top*.5+.32,z+.137*f),Vector3(.028,top-.71,.04),TILE)
	_box(Vector3(x-.234*west,top*.5+.32,z),Vector3(.024,top-.8,.156),DARK)
	_box(Vector3(x-.25*west,top*.5+.32,z),Vector3(.015,top-.99,.036),LIGHT,2.)
	for j in 3:
		var size := .51+.133*j
		_box(Vector3(x,top-.17+.108*j,z),Vector3(size,.105,size),GOLD if j==1 else IVORY)
	_box(Vector3(x-.32*west,top+.05,z),Vector3(.98,.101,.22),INK)
	_tube(Vector3(x-.64*west,top+.03,z),Vector3(x-.64*west,top-.23,z),.051,GOLD,1.,8)
	_tube(Vector3(x-.64*west,top-.28,z),Vector3(x-.64*west,top-.21,z),.172,INK,0.,10,.72)
	_orb(Vector3(x-.64*west,top-.426,z),.186,LIGHT)
	# Fluted copper brackets and handpainted relief of a red sun.
	if fmod(absf(z-6.),20.)==10.:
		for face in [-1.,1.]:
			var center := Vector3(x,1.74,z+.267*face)
			_box(center, Vector3(.343,.343,.02),GOLD,1.,Basis(Vector3.BACK,PI/4.))
			_box(center+Vector3.BACK*face*.019, Vector3(.273,.273,.023),IVORY,0.,Basis(Vector3.BACK,PI/4.))
			var red := Color("de5439")
			_tube(center+Vector3.BACK*face*.04,center+Vector3.BACK*face*.044,.114,red,2.,14,.001)
	if not major:
		_box(Vector3(x,top+.15,z),Vector3(.49,.13,.51),TEAL)
		_box(Vector3(x,top+.237,z),Vector3(.35,.056,.34),GOLD,1.)
		_box(Vector3(x,top+.38,z),Vector3(.21,.24,.21),INK)

# The clock behind the spawn gives a recognisable rear reference for aberration.
func _dial(z: float) -> void:
	var p := Vector3(0,5.07,z)
	_tube(p-Vector3.BACK*.14,p+Vector3.BACK*.14,1.08,INK,0.,48)
	for sign_z in [-1.,1.]:
		var out: Vector3 = Vector3.BACK*sign_z
		_tube(p+out*.135,p+out*.182,1.06,GOLD,1.,48,.98)
		_tube(p+out*.175,p+out*.202,1.,Color("b84e36"),0.,48,.88)
		_tube(p+out*.202,p+out*.211,.9,LIGHT,2.,48,.001)
		var face := p+out*.214
		for i in 24:
			var t := i*PI/12.
			var r := Basis(Vector3.BACK,t)
			_box(face+r.y*.79,Vector3(.037,.13 if i%2==0 else .055,.018),DARK,0.,r)
		for t in [-PI*.33,PI*.41]:
			var r := Basis(Vector3.BACK,t)
			var l := .72 if t<0. else .58
			_box(face+r.y*l*.45,Vector3(.047,l,.026),INK,0.,r)
		_box(face,Vector3(.14,.14,.068),Color("d95334"),0.,Basis(Vector3.BACK,PI/4.))
	for side in [-1.,1.]:
		_tube(p+Vector3(side*.28,.96,0),Vector3(side*.41,6.96,z),.056,GOLD,1.)
		_box(p+Vector3(side*1.52,0,0),Vector3(1.,.12,.092),GOLD,1.)
		_box(p+Vector3(side*1.25,-.17,0),Vector3(.67,.088,.091),GOLD,1.)

func _portal(z: float) -> void:
	if z>0. or z< -100.:
		_dial(z)
	_arch(z,3.65,3.57,.53,.43,TILE)
	_arch(z,3.65,3.81,.62,.102,TEAL)
	_arch(z,3.65,3.329,.603,.085,DARK)
	_arch(z,3.65,3.275,.11,.03,LIGHT,2.)
	for k in [-1.,1.]:
		_arch(z+.29*k,3.65,3.56,.055,.226,IVORY)
		_arch(z+.32*k,3.65,3.46,.045,.045,GOLD,1.)
		_box(Vector3(0,7.17,z+.34*k),Vector3(.48,.68,.15),TEAL)
		_box(Vector3(0,7.2,z+.426*k),Vector3(.26,.26,.052),GOLD,1.,Basis(Vector3.BACK,PI/4.))
		_box(Vector3(0,7.2,z+.463*k),Vector3(.16,.16,.031),LIGHT,2.,Basis(Vector3.BACK,PI/4.))

func _railway() -> void:
	_box(Vector3(0,-.38,-48),Vector3(9,.746,223),TEAL)
	_quad(Vector3(-4.49,0,-159),Vector3(4.49,0,-159),Vector3(4.49,0,63),Vector3(-4.49,0,63),Color.WHITE,3.,Vector3.UP)
	for side in [-1.,1.]:
		for x in [1.19,1.41]:
			_box(Vector3(x*side,.001,-48),Vector3(.121,.009,222.),DARK)
			_box(Vector3(x*side,.008,-48),Vector3(.042,.012,222.),SILVER,1.)
		for y in [.43,.74,1.03]:
			_box(Vector3(4.21*side,y,-48),Vector3(.051,.06,222.),GOLD if y>1. else TEAL,1. if y>1. else 0.)
		_box(Vector3(4.21*side,.067,-48),Vector3(.23,.12,222.),TEAL)
		_box(Vector3(4.21*side,.13,-48),Vector3(.18,.045,222.),IVORY)
		for j in range(-30,77):
			var z := j*2.
			_box(Vector3(4.21*side,.554,-z),Vector3(.079,.9,.079),INK)
			_box(Vector3(4.21*side,1.019,-z),Vector3(.146,.112,.135),GOLD,1.)
	for j in range(-5,16):
		var z := -4.-j*10
		var major := (j+3)%4==0
		if major:
			_portal(z)
		for side in [-1.,1.]:
			_column(3.55*side,z,side,major)
			for b in [-3.1,3.1]:
				_box(Vector3(side*3.98,.17,z+b),Vector3(.18,.04,.39),LIGHT,2.)

func _tower(p: Vector3, h: float, r: float, seed_value: float) -> void:
	var q := Vector3.UP*h
	_tube(p,p+q*.8,r*.56,INK,0.,12,.69)
	_tube(p+q*.79,p+q*.83,r*.38,TEAL,0.,12,1.84)
	_tube(p+q*.83,p+q*.881,r*.72,IVORY)
	_tube(p+q*.881,p+q*.905,r*.69,LIGHT,2.)
	_tube(p+q*.905,p+q*.92,r*.95,INK)
	_tube(p+q*.92,p+q*.94,r*.63,TEAL,0.,12,.59)
	_tube(p+q*.94,p+q,r*.235,IVORY,0.,8,.12)
	_tube(p+q,p+q*1.1,.067,TEAL)
	_orb(p+q*1.1,.16,LIGHT)
	for j in 4:
		var d := Vector3(sin(j*PI*.5+seed_value),0,cos(j*PI*.5+seed_value))
		_tube(p+d*r*.6,p+q*.91+d*r*.46,r*.072,IVORY,0.,6)

func _islands() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed=47611
	_quad(Vector3(-560,-3.48,-560),Vector3(560,-3.48,-560),Vector3(560,-3.48,560),Vector3(-560,-3.48,560),Color.WHITE,4.,Vector3.UP)
	for s in [-1.,1.]:
		# Mountain silhouettes cast around the bay, stitched radial wedges.
		for j in 3:
			var radius := 217.+j*36.
			var last := Vector3.ZERO
			for k in 81:
				var angle := k*PI/80.
				var ht := (6.+j*5.)*(.88+.37*sin(8.*angle+j)+.17*cos(27.*angle)+.2*rng.randf())
				var crest := Vector3(radius*sin(angle)*s,ht*.77,radius*cos(angle))
				if k>0:
					_quad(last,crest,Vector3(crest.x,-4.,crest.z),Vector3(last.x,-4.,last.z),TEAL if j>0 else INK,0.,Vector3.UP)
				last=crest
		for j in 17:
			var p := Vector3(s*rng.randf_range(66,188),-4,j*19-218+rng.randf_range(-5.,5.))
			var h := rng.randf_range(8,69)
			if j%3==0:
				_tower(p,h,rng.randf_range(2.3,8.),rng.randf())
			else:
				for k in 3:
					var pos := p+Vector3(rng.randf_range(-7.,7.),0,rng.randf_range(-7.,7.))
					var high := h*rng.randf_range(.2,.54)
					var w := rng.randf_range(1.4,6.)
					_box(pos+Vector3.UP*high*.5,Vector3(w,high,w),TEAL)
					_box(pos+Vector3.UP*high,Vector3(w+.13,.37,w+.13),IVORY)
					for floor_id in int(high*.4):
						_box(pos+Vector3.UP*(high-.71-floor_id*2.31),Vector3(w+.04,.24,w+.04),LIGHT if floor_id%3==1 else INK,2. if floor_id%3==1 else 0.)
		for j in 4:
			var p := Vector3(s*rng.randf_range(25,56),-4,j*40-134+rng.randf_range(-9.,9.))
			_tower(p,rng.randf_range(6.,20.),rng.randf_range(1.2,2.9),rng.randf())
	# The far platform repeats the arc of the rings.
	for k in [-1.,1.]:
		var z: float = 118. if k>0 else -183.
		_arch(z,-3.,27.,5.4,2.8,IVORY)
		_arch(z,-3.,24.9,4.,1.95,TEAL)
		_arch(z,-3.,23.93,4.,.34,LIGHT,2.)
		_tube(Vector3(0,22,z),Vector3(0,14,z),.07,INK)
		_orb(Vector3(0,13,z),1.84,LIGHT)
		for j in range(-9,10):
			var y := 5.4+sin(j*.38)*2.4
			var x := j*14.
			_box(Vector3(x,(y-4.)*.5,z),Vector3(2.,y+4.,3.),TEAL)
			_box(Vector3(x,y,z),Vector3(14.,1.8,5.),INK,0.,Basis(Vector3.BACK,cos(j*.38)*.064))
			_box(Vector3(x,y+.5,z),Vector3(14.,.17,5.3),IVORY,0.,Basis(Vector3.BACK,cos(j*.38)*.064))

func _ready() -> void:
	var env := Environment.new()
	env.background_mode=Environment.BG_SKY
	var sk := Sky.new()
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader=preload("res://demo/lagoon.gdshader")
	sk.sky_material=sky_mat
	sk.radiance_size=Sky.RADIANCE_SIZE_64
	env.sky=sk
	env.ambient_light_source=Environment.AMBIENT_SOURCE_DISABLED
	env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	var world := WorldEnvironment.new()
	world.environment=env
	add_child(world)
	_railway()
	_islands()
	var mesh := ArrayMesh.new()
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=_xyz
	data[Mesh.ARRAY_NORMAL]=_norm
	data[Mesh.ARRAY_COLOR]=_tint
	data[Mesh.ARRAY_TEX_UV]=_kind
	data[Mesh.ARRAY_INDEX]=_idx
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	var material := ShaderMaterial.new()
	material.shader=preload("res://demo/station.gdshader")
	mesh.surface_set_material(0,material)
	var promenade := MeshInstance3D.new()
	promenade.mesh=mesh
	promenade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(promenade)
	_xyz.clear()
	_norm.clear()
	_tint.clear()
	_kind.clear()
	_idx.clear()
