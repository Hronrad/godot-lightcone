// Copyright (c) 2027 Hronrad
// SPDX-License-Identifier: MPL-2.0

shader_type sky;
// Unlit diorama. Colours authored as display values to stay close across backends.
float hash21(vec2 p) {
	vec3 v=fract(p.xyx*vec3(.1031,.11369,.13787));
	v+=dot(v,v.yzx+19.19);
	return fract((v.x+v.y)*v.z);
}
float grain(vec2 p) {
	vec2 a=floor(p),f=fract(p); f=f*f*(3.-2.*f);
	return mix(mix(hash21(a),hash21(a+vec2(1,0)),f.x),mix(hash21(a+vec2(0,1)),hash21(a+1.),f.x),f.y);
}
float vapour(vec2 p) {
	mat2 m=mat2(vec2(1.79,-1.05),vec2(1.05,1.79));
	float f=grain(p);p=m*p+7.;
	f+=.53*grain(p);p=m*p+9.;f+=.27*grain(p);p=m*p-3.;f+=.14*grain(p);
	return f*.516;
}
void sky(){
	vec3 d=EYEDIR;
	vec3 sun=normalize(vec3(-.471,.154,-1.));
	float y=max(d.y,0.);
	vec3 haze=vec3(1.,.787,.658);
	vec3 c=mix(haze,vec3(.145,.527,.654),smoothstep(.0,.75,pow(y,.65)));
	c=mix(c,vec3(.06,.17,.32),smoothstep(.57,1.,d.y));
	vec3 axis=normalize(vec3(.396,.283,-1.));
	vec3 normal=normalize(vec3(-.316,.948,-.15));
	vec3 center=axis*2.9;
	float h=dot(d,center);
	float delta=h*h-dot(center,center)+1.;
	float edge=sqrt(max(0.,delta));
	vec3 n=d*(h-edge)-center;
	float lit=smoothstep(-.42,.87,dot(n,normalize(sun+.06*d)));
	float v=dot(n,normal);
	float bands=vapour(vec2(v*20.,n.x*.4))*.96+.19*sin(11.*v)+.05*sin(100.*v);
	vec3 planet=mix(vec3(.21,.32,.5),vec3(1.13,.825,.63),lit);
	planet+=vec3(.19,.15,.18)*(bands-.33);
	planet+=vec3(.52,.36,.24)*pow(1.-min(edge,1.),2.)*(lit+.16);
	float disk=smoothstep(-.006,.006,delta)*step(0.,h);
	c=mix(c,planet,disk*.94);
	c+=vec3(.24,.155,.135)*exp(-9.*abs(delta))*step(0.,h)*(.4+.6*lit);
	float t=dot(center,normal)/max(.0001,dot(d,normal));
	float r=length(t*d-center);
	float ring=smoothstep(1.065,1.13,r)*(1.-smoothstep(1.6,1.62,r));
	ring*=1.-.79*smoothstep(1.35,1.36,r)*(1.-smoothstep(1.38,1.393,r));
	ring*=.72+.22*grain(vec2(r*90.,74.))+.07*cos(r*230.);
	ring*=1.-disk*step(h-edge,t);
	c=mix(c,vec3(1.07,.887,.704),ring);
	c=mix(haze,c,smoothstep(.005,.25,y));
	// On return, the inner moon rises above the opposite terminus.
	vec3 moon=normalize(vec3(-.22,.334,1.));
	float m=length(d-moon);
	float ground=vapour(d.xy*42.);
	vec3 lunar=mix(vec3(.975,.856,.702),vec3(.951,.667,.636),ground);
	c=mix(c,lunar,.92*(1.-smoothstep(.136,.138,m)));
	c+=vec3(.18,.106,.046)*exp(-8.*abs(m-.135));
	float far_m=length(d-normalize(vec3(.34,.212,1.)));
	c=mix(c,vec3(1.,.87,.734),.87*(1.-smoothstep(.039,.041,far_m)));

	// Cloud lanes at the horizon and above the ring plane.
	vec2 uv=d.xz/(y+.06);
	float f=.75*vapour(uv*1.15+7.)+.205*vapour(uv*5.15+7.)+.045*grain(uv*34.);
	float mask=smoothstep(.55,.72,f+.09*(1.-smoothstep(.0,.37,y)));
	vec3 cloud=mix(vec3(1.09,.894,.778),vec3(.77,.552,.61),smoothstep(.61,.83,f));
	c=mix(c,cloud,mask*.79*smoothstep(.02,.16,y));
	float a=length(d-sun);
	c+=vec3(.575,.243,.092)*exp(-3.7*a)+vec3(.355,.381,.225)*exp(-10.*a);
	c=mix(c,vec3(1.3,1.2,.97),1.-smoothstep(.045,.047,a));
	vec3 tex=d*229.;
	vec3 seed=floor(tex+.5);
	float star=smoothstep(.994,1.,hash21(seed.xy+77.*seed.z));
	c+=star*vec3(1.,.925,.76)*(1.-smoothstep(.0,.45,length(tex-seed)))*smoothstep(.36,.72,y)*(1.-disk);
	c+=vec3(.022)*(hash21(floor(d.xy*1100.))-.5);
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	COLOR=c;
	#else
	COLOR=pow(max(c,vec3(0.)),vec3(2.2));
	#endif
}
