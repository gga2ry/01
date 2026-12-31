shader_type canvas_item;
render_mode unshaded;
uniform bool rolling=false;
uniform bool lamp=false;
uniform float ripple=1.;

// The printed spokes rotate in the perspective of their own axle.
// The rim and the mounting hardware are part of the original still.
vec2 rotor(vec2 pixel, vec2 center, vec2 radii, float tilt, float angle) {
	vec2 p=pixel-center;
	p.x-=p.y*tilt;
	p/=radii;
	float r=length(p);
	if (r<.20 || r>=1.) return pixel;
	float c=cos(angle);
	float s=sin(angle);
	vec2 q=mat2(vec2(c,-s),vec2(s,c))*p*radii;
	q.x+=tilt*q.y;
	float rim=smoothstep(.20,.26,r)*(1.-smoothstep(.95,1.,r));
	return mix(pixel,center+q,rim);
}

void fragment() {
	vec2 p=UV*vec2(1672.,941.);
	if (rolling && p.x>1211. && p.x<1348. && p.y>123. && p.y<226.) {
		vec2 q=p.x<1276. ? rotor(p,vec2(1243.,165.),vec2(23.8,35.6),.06,TIME*1.05)
			: rotor(p,vec2(1309.,175.),vec2(24.8,35.5),.09,TIME*1.31);
		COLOR.rgb=textureLod(TEXTURE,q/vec2(1672.,941.),0.).rgb;
	}
	// Bounce against the gas lamp's original glass and the printed bulbs.
	if (lamp && p.x<320. && p.y>422.) {
		vec2 d=(p-vec2(195.,558.))/vec2(85.,101.);
		float light=max(0.,1.-dot(d,d));
		COLOR.rgb+=vec3(.64,.36,.04)*light*light*(.94+.06*sin(TIME*5.));
	}
	if (ripple<1. && p.x>547. && p.x<1500. && p.y>350. && p.y<506.) {
		float dx=(p.x-mix(1560.,503.,ripple))/96.;
		float dy=(p.y-(474.-.00035*(p.x-1015.)*(p.x-1015.)))/22.;
		COLOR.rgb+=vec3(.92,.59,.18)*exp(-dx*dx-dy*dy);
	}
	// Brighten the inked highlights only, without displacing the shore or figures.
	bool basin=length((p-vec2(463.,862.))/vec2(116.,33.))<1.;
	bool fountain=length((p-vec2(522.,789.))/vec2(39.,57.))<1.;
	bool sea=(p.x<290. && p.y<149.) || (p.x<392. && p.y>59. && p.y<108.);
	if (basin || fountain || sea) {
		float shine=smoothstep(.025,.19,COLOR.b-COLOR.r)*smoothstep(.4,.9,COLOR.g);
		float waves=sin(p.x*.084+TIME*2.55+sin(p.y*2.15))*sin(p.y*.56-TIME*3.6);
		if (fountain) waves=sin(length(p-vec2(481.,767.))*.45-TIME*7.);
		COLOR.rgb+=shine*vec3(.68,.37,.17)*(.75*pow(max(waves,0.),3.)+.18*waves);
	}
}
