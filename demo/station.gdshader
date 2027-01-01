// Copyright (c) 2027 Hronrad
// SPDX-License-Identifier: MPL-2.0

shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
varying vec3 pos;
varying vec3 norm;
varying flat float family;

void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	norm=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	family=UV.x;
}
float hash21(vec2 p){
	vec3 v=fract(p.xyx*vec3(.1031,.11369,.13787));
	v+=dot(v,v.yzx+19.19);
	return fract((v.x+v.y)*v.z);
}
float grain(vec2 p){
	vec2 a=floor(p),f=fract(p); f=f*f*(3.-2.*f);
	return mix(mix(hash21(a),hash21(a+vec2(1,0)),f.x),mix(hash21(a+vec2(0,1)),hash21(a+1.),f.x),f.y);
}
float line_at(float x, float w){
	float a=max(fwidth(x),.0001);
	return 1.-smoothstep(w-a,w+a,abs(x));
}
float aa_grid(vec2 x){
	vec2 a=clamp(fwidth(x),.00001,.5);
	vec2 m=abs(fract(x+.5)-.5);
	vec2 v=(1.-smoothstep(.006-a,.006+a,m))*clamp(.018/a,0.,1.);
	return max(v.x,v.y);
}
void fragment() {
	vec3 eye=CAMERA_POSITION_WORLD;
	vec3 d=normalize(pos-eye);
	vec3 n=normalize(norm);
	vec3 sun=normalize(vec3(-.471,.154,-1.));
	float dist=length(pos-eye), side=abs(pos.x);
	vec3 c=COLOR.rgb;
	vec3 haze=vec3(1.,.782,.675);
	float a=length(d-sun);
	float horiz=max(0.,dot(d.xz,normalize(sun.xz)));
	float sun_glow=exp(-4.1*a);
	float lit=max(0.,dot(n,sun));
	float foam=hash21(floor((pos.xz+pos.y)*99.));
	if(family>3.5) {
		// Fine, grazing-angle highlights between the piers.
		vec2 wave=pos.xz*vec2(.57,2.2);
		float w=grain(wave)*.62+grain(wave*2.75)*.28+grain(wave*7.9)*.1;
		float glint=pow(horiz,47.);

		c=mix(vec3(.059,.345,.406),vec3(.533,.795,.787),smoothstep(.21,.8,w));
		c=mix(c,vec3(.91,.763,.678),exp(4.2*d.y)*.77);
		c+=vec3(1.,.548,.255)*glint*(.28+smoothstep(.49,.72,w)*1.36);
		c+=vec3(.32,.31,.26)*smoothstep(.72,.82,w);
	} else {
		float shade=.67+.15*n.y+.33*lit;
		c*=mix(vec3(.83,.922,1.)*shade,vec3(1.12,.988,.81),lit);
		float spec=max(dot(reflect(d,n),sun),0.);
		c+=vec3(1.,.69,.295)*.48*pow(spec,37.);
		if(family>2.5) {
			// Wet tiles. The lamp reflections and soft cross shadows follow each bay.
			vec2 p=pos.xz;
			float wh=grain(p*vec2(1.,7.));
			float s=mod(p.y+4.-(p.x+3.55)/.471+5.,10.)-5.;
			float shadow=(1.-smoothstep(.15,.52,abs(s)))*smoothstep(-3.9,-3.3,p.x);
			float q=mod(p.y+4.+5.,10.)-5.;
			float ao=exp(-1.2*length(vec2(side-3.52,q)));
			c=mix(vec3(.118,.237,.29),vec3(.27,.395,.433),.35*wh+.39*grain(p*.45));
			c*=1.+.13*(hash21(floor(p*vec2(1.,.5)))-.5);
			c+=.11*step(2.9,side);
			c=mix(c,vec3(.695,.737,.728),smoothstep(.15,.895,1.+d.y)*.61);
			c+=vec3(.666,.297,.105)*pow(horiz,23.)*(.42+.58*wh);
			c*=1.-.48*shadow-.42*ao;
			c*=1.-.32*exp(-3.*abs(side-4.17));
			// Broad, rough reflections of the piers in wet stone.
			float w=clamp(3.55/max(.1,side),1.,3.2);
			float column=abs(mod(eye.z+(p.y-eye.z)*w+9.,10.)-5.);
			c*=1.-.182*(1.-smoothstep(.2,1.78,column+.49*wh))*smoothstep(.3,1.4,side)*(1.-smoothstep(3.3,3.8,side));
			c*=1.-.22*exp(-18.*abs(side-1.31));
			c*=1.-.53*aa_grid(p*vec2(1.,.50));
			float band=line_at(side-2.48,.028)+line_at(side-2.35,.012);
			float dash=line_at(side-.052,.011)*smoothstep(.25,.29,fract(p.y*.4));
			c=mix(c,vec3(.976,.749,.397),clamp(band+dash,0.,1.)*exp(-.014*dist));

			vec2 virtual_lamp=eye.xz+(1.+3.28/max(eye.y,.12))*(p-eye.xz);
			vec2 delta=vec2(abs(virtual_lamp.x)-2.91,mod(virtual_lamp.y+9.,10.)-5.);
			c+=vec3(1.,.596,.251)*.76*exp(-length(delta*vec2(3.6,.65)))*(.47+.85*wh);
			c+=(foam-.5)*.038;
		} else if(family>1.5) {
			c=COLOR.rgb*(1.19+.196*n.y);
			if (length(pos.xz-vec2(0.,26.))>1.25 && pos.y>2.73) {
				c+=vec3(.08,.036,-.04)*smoothstep(.02,.5,abs(dot(n,d)));
			}
		} else if(family>.5) {
			c+=vec3(1.0,.73,.40)*(.1+.48*pow(1.-abs(dot(n,d)),2.0));
			c*=.98+.02*sin(pos.y*51.);
		} else {
			vec3 loc=vec3(side-2.91,pos.y-3.,mod(pos.z+9.,10.)-5.);
			float hot=exp(-1.66*length(loc))*(1.-smoothstep(.6,1.7,abs(loc.x)));
			c+=vec3(.98,.59,.195)*hot;
			c*=.83+.13*smoothstep(0.,1.5,pos.y)+.09*grain(pos.xy*9.+pos.z*.3);
			c+=vec3(.043,.036,.033)*grain(pos.yz*22.+pos.x);
			c+=vec3(1.0,.53,.21)*pow(clamp(1.-abs(dot(n,d)),0.,1.),5.)*.29;
		}
	}
	// Local veiling flare of the old suspended lamps, clipped by the nearest object.
	if (abs(pos.y-3.)<.7 && side>1.95 && side<4.35) {
		vec3 delta=vec3(side-2.91,pos.y-3.,mod(pos.z+9.,10.)-5.);
		c+=vec3(.23,.172,.092)*exp(-4.*length(delta));
	}
	c=mix(c,haze,1.-exp(-.0071*dist));
	c+=vec3(.38,.179,.068)*sun_glow*(.26+.74*smoothstep(0.,25.,dist));
	c+=.024*(foam-.5);
	ALBEDO=OUTPUT_IS_SRGB?c:pow(max(c,vec3(.0)),vec3(2.2));
}
