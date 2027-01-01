// Copyright (c) 2027 Hronrad
// SPDX-License-Identifier: MPL-2.0

shader_type canvas_item;
render_mode unshaded, blend_disabled;

// The source viewports contain the display-referred output of Camera3D.
uniform sampler2D plate : filter_linear, repeat_disable;
uniform sampler2D face_f : filter_linear, repeat_disable;
uniform sampler2D face_r : filter_linear, repeat_disable;
uniform sampler2D face_b : filter_linear, repeat_disable;
uniform sampler2D face_l : filter_linear, repeat_disable;
uniform sampler2D face_u : filter_linear, repeat_disable;
uniform sampler2D face_d : filter_linear, repeat_disable;
uniform sampler2D response : filter_nearest, repeat_disable;
uniform vec2 aperture;
uniform vec3 axis;
uniform float beta;
uniform bool panorama;
uniform bool aberration;
uniform float hue_amount;
uniform float gain_amount;
uniform bool fixed_exposure;
uniform mat3 to_plate;
uniform vec2 plate_scale;
uniform float face_scale;
uniform float detail;
uniform bool linear_output;
uniform float split;

// Bases match optics.gd. Each face overscans the 90 degree region by a few texels.
vec3 sky(vec3 d) {
	vec3 a = abs(d);
	vec2 sc = vec2(face_scale, -face_scale);
	if (a.z >= max(a.x, a.y)) {
		if (d.z < 0.0) { return textureLod(face_f, 0.5 + sc*d.xy/a.z, 0.0).rgb; }
		return textureLod(face_b, 0.5 + sc*vec2(-d.x,d.y)/a.z, 0.0).rgb;
	}
	if (a.x >= a.y) {
		if (d.x > 0.0) { return textureLod(face_r, 0.5 + sc*d.zy/a.x, 0.0).rgb; }
		return textureLod(face_l, 0.5 + sc*vec2(-d.z,d.y)/a.x, 0.0).rgb;
	}
	if (d.y > 0.0) { return textureLod(face_u, 0.5 + sc*d.xz/a.y, 0.0).rgb; }
	return textureLod(face_d, 0.5 + sc*vec2(d.x,-d.z)/a.y, 0.0).rgb;
}

vec3 flat_view(vec3 d) {
	vec3 q = to_plate*d;
	return textureLod(plate, 0.5 + plate_scale*q.xy/max(-q.z, 0.0000001), 0.0).rgb;
}

// Interpolate explicitly, since float filtering is not universal on mobile GPUs.
vec4 row_at(int i, int row, float t) {
	return mix(texelFetch(response,ivec2(i,row),0),texelFetch(response,ivec2(i+1,row),0),t);
}
vec3 shift(vec3 source, float ratio) {
	if (abs(ratio-1.0)<0.000002 || hue_amount+gain_amount<=0.0) { return source; }
	float f = clamp(log2(ratio), -6.0, 9.0);
	// Invert log2(D) = u + 8u^3. Table contains three signed spectral columns.
	float u = 0.40824829*sinh(asinh(7.34846923*abs(f))/3.0);
	float x = clamp(384.0*(1.0+sign(f)*u), 0.0, 768.0);
	int i = min(int(x),767);
	float t = x-float(i);
	vec4 r = row_at(i,0,t);
	vec3 g = row_at(i,1,t).rgb;
	vec3 b = row_at(i,2,t).rgb;
	vec3 rgb = source*source;
	vec3 lit = mat3(r.rgb,g,b)*rgb;
	vec3 weights = vec3(0.2126,0.7152,0.0722);
	float y = max(dot(lit,weights),1e-9);
	float y0 = max(dot(rgb,weights),1e-9);
	float low = min(0.0,min(lit.x,min(lit.y,lit.z)));
	lit = max(mix(lit,vec3(y),-low/(y-low)),vec3(0.0));
	float stops = r.w+log2(y/y0);
	float adapt = 1.0;
	if (!fixed_exposure) {
		stops = (stops>0.0 ? 1.02 : 1.54)*tanh(0.39*stops)+0.8*tanh(0.037*stops);
		adapt = 0.701-0.132*smoothstep(0.84,3.6,abs(f));
	}
	vec3 out_rgb = sqrt(max(vec3(0.0),mix(rgb,lit*(y0/y),adapt*hue_amount)*exp2(clamp(stops*gain_amount,-90.0,19.0))));
	if (!fixed_exposure) {
		float peak = max(out_rgb.r,max(out_rgb.g,out_rgb.b));
		float over = max(peak-0.69,0.0);
		float shoulder = 0.69 + over*0.296/(0.296+over);
		out_rgb *= mix(1.0,shoulder/max(peak,0.69),smoothstep(0.0,0.17,abs(f))*gain_amount);
	}
	return out_rgb;
}
void fragment(){
	if (UV.x < split) { discard; }
	vec3 ray = normalize(vec3((UV-0.5)*vec2(2.0,-2.0)*aperture,-1.0));
	vec3 delta = ray-axis;
	float k = 0.5*dot(delta,delta);
	float ig = sqrt((1.0-beta)*(1.0+beta));
	float D = ig / ((1.0-beta)+beta*k);
	vec3 dir = aberration ? normalize((ray-axis*(1.0-k))*ig + axis*((1.0-beta)-k)) : ray;
	vec3 rgb;
	if (panorama) {
		// Prefilter the compressed forward region where adjacent pixels see different faces.
		vec3 dx = dFdx(dir), dy = dFdy(dir);
		float footprint = max(dot(dx,dx),dot(dy,dy));
		if (footprint > 0.000060) {
			vec3 p = 0.31*dx+0.14*dy;
			vec3 q = 0.14*dx-0.31*dy;
			rgb = 0.25*(sky(dir+p)+sky(dir-p)+sky(dir+q)+sky(dir-q));
		} else {
			rgb = sky(dir);
		}
		float w = detail*(1.0-smoothstep(0.789,0.903,dot(ray,axis)));
		if (w>0.0) { rgb = mix(rgb,flat_view(dir),w); }
	} else {
		rgb = flat_view(dir);
	}
	rgb = shift(rgb,D);
	if (linear_output) {
		rgb = mix(rgb/12.92,pow((rgb+0.055)/1.055,vec3(2.4)),step(vec3(0.04045),rgb));
	}
	COLOR = vec4(rgb,1.0);
}
