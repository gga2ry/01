shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene : hint_screen_texture, repeat_disable, filter_nearest;
uniform float strength : hint_range(0.0, 1.0) = 0.0;

// Centers of the existing lamps on the illustrated parapet and back wall.
const vec2 bulbs[25] = {
	vec2(621,267),vec2(615,296),vec2(600,326),vec2(585,356),vec2(582,397),
	vec2(615,412),vec2(656,426),vec2(705,435),vec2(832,454),vec2(886,462),
	vec2(953,470),vec2(1012,477),vec2(1065,474),vec2(1114,469),vec2(1167,462),
	vec2(1219,455),vec2(1265,450),vec2(1316,443),vec2(1364,435),vec2(1410,426),
	vec2(1444,420),vec2(1477,417),vec2(1522,410),vec2(1143,211),vec2(1174,219)
};

float pool(vec2 p,vec2 center,vec2 radius) {
	vec2 d=(p-center)/radius;
	float w=max(0.,1.-dot(d,d));
	return w*w;
}

float pane(vec2 p,vec2 center,vec2 size,float slope) {
	vec2 d=p-center;
	d.y+=slope*d.x;
	d=abs(d)-size;
	return 1.-smoothstep(-1.,3.,max(d.x,d.y));
}

float lamps(vec2 p) {
	float radius2=3600.;
	// Only the nearest short section contributes. The sections overlap
	// where the lit pools at the center of the parapet touch each other.
	int first=p.x<769. ? 0 : (p.y<300. ? 23 : (p.x<1190. ? 8 : 14));
	int last=first==0 ? 8 : (first==8 ? 17 : (first==14 ? 23 : 25));
	for (int i=first;i<last;i++) {
		vec2 d=p-bulbs[i];
		radius2=min(radius2,dot(d,d));
	}
	return radius2;
}

void fragment() {
	if (strength<=0.) discard;
	vec2 p=UV*vec2(1672.,941.);
	vec3 art=textureLod(scene,SCREEN_UV,0.).rgb;
	float y=dot(art,vec3(.299,.587,.114));
	float ink=smoothstep(.06,.56,y);
	float warm=0.;
	float bloom=0.;
	float white=0.;
	float window=0.;
	float beam=0.;
	float shimmer=1.+.018*sin(TIME*15.)+.012*sin(TIME*9.7);

	// Use the screen's skewed hem and retain the movie's own colors.
	float end=mix(248.,233.,clamp((p.x-688.)/312.,0.,1.));
	vec2 edge=vec2(abs(p.x-844.)-157.,max(57.-p.y,p.y-end));
	float screen=1.-smoothstep(-1.,6.,max(edge.x,edge.y));

	if (p.y<540. && p.x>520.) {
		float d=lamps(p);
		if (d<3600.) {
			float pulse=pow(max(0.,sin(p.x*.052+TIME*1.35)),12.);
			float core=1.-smoothstep(36.,90.,d);
			float halo=exp(-.00155*d)*(p.y<300. && p.x>769. ? .60 : 1.);
			warm+=(.92+.16*pulse)*halo;
			bloom+=halo*(.52+.19*pulse);
			white+=core*(.49+.18*pulse);
		}

		warm+=.72*pool(p,vec2(1468,302),vec2(191,166));
		warm+=.40*pool(p,vec2(1284,240),vec2(217,172));
		bloom+=.19*pool(p,vec2(1474,277),vec2(86,80));
		window+=pane(p,vec2(1584,221),vec2(17,35),-.085);
		window+=pane(p,vec2(1423,33),vec2(25,15),-.06);
		bloom+=.19*pool(p,vec2(1425,48),vec2(62,77));
		warm+=.39*pool(p,vec2(1420,49),vec2(95,87));
		// Light reflected off the sheet onto the terrace and the audience.
		warm+=.66*pool(p,vec2(916,291),vec2(501,234));
		bloom+=.10*pool(p,vec2(845,171),vec2(299,221));

		// Trace the lens fan to the screen. The top edge flares out,
		// and the lower edge clears the seats and the audience.
		float t=clamp((1204.-p.x)/207.,0.,1.);
		float s=(p.y-234.+87.*t)/(7.+82.*t);
		float opening=smoothstep(992.,1008.,p.x)*(1.-smoothstep(1202.,1208.,p.x));
		beam=opening*(1.-smoothstep(.96,1.13,abs(s)))*shimmer;
		beam*=.37+.043*sin(11.*s+TIME*.52)+.029*sin(27.*s-TIME*.21);
		white+=.84*pool(p,vec2(1207,235),vec2(12,16));
		bloom+=.42*pool(p,vec2(1205,235),vec2(57,56));
	}
	if (p.x<700.) {
		// Clock tower and the shop over the bicycle workshop.
		warm+=.75*pool(p,vec2(511,155),vec2(110,110));
		bloom+=.27*pool(p,vec2(511,155),vec2(53,53));
		window+=pane(p,vec2(354,214),vec2(12,24),-.06);
		window+=pane(p,vec2(612,173),vec2(9,17),.1);
		float arch=p.y-281.-.004*(p.x-392.)*(p.x-392.);
		window+=pane(p,vec2(392,342),vec2(49,59),0.)*smoothstep(0.,7.,arch);
		window+=pane(p,vec2(312,529),vec2(23,47),.10);
		warm+=.56*pool(p,vec2(389,383),vec2(145,106));
		warm+=.87*pool(p,vec2(379,598),vec2(173,177));
		bloom+=.44*pool(p,vec2(376,502),vec2(45,43));
		// The seafront and the reading bench share the same lamppost design.
		warm+=.86*pool(p,vec2(91,147),vec2(93,124));
		bloom+=.60*pool(p,vec2(89,116),vec2(23,31));
		white+=.60*pool(p,vec2(89,117),vec2(7,12));
		warm+=.95*pool(p,vec2(195,560),vec2(146,147));
		bloom+=.56*pool(p,vec2(197,553),vec2(84,86));
		white+=.63*pool(p,vec2(197,553),vec2(23,33));
		warm+=.96*pool(p,vec2(141,704),vec2(279,212));
		warm+=.44*pool(p,vec2(186,822),vec2(211,70));
		// Moonlight glances off the painted ripples on the water.
		float water=pool(p,vec2(188,50),vec2(115,118))+pool(p,vec2(470,854),vec2(119,62));
		white+=water*smoothstep(.73,.93,y)*(.31+.17*sin(p.y*.62+TIME*1.8));
	}
	if (p.x>413. && p.y>390.) {
		// Shutter openings, including the neighbor who shines on the flowers.
		window+=pane(p,vec2(915,564),vec2(48,55),-.117);
		window+=pane(p,vec2(1152,557),vec2(44,46),.102);
		window+=pane(p,vec2(1386,520),vec2(42,42),.117);
		warm+=.85*pool(p,vec2(923,574),vec2(119,132));
		// Keep the glow around the glass. The eyes and smile are dark ink.
		float glass=pool(p,vec2(923,558),vec2(55,60));
		bloom+=.42*glass*(1.-pool(p,vec2(923,565),vec2(32,30)));
		white+=.16*pool(p,vec2(923,542),vec2(18,10));
		warm+=.42*pool(p,vec2(1150,586),vec2(102,115));
		warm+=.49*pool(p,vec2(1384,535),vec2(118,97));

		// Café, the painter's arcade and light on the paving stones.
		warm+=.92*pool(p,vec2(676,680),vec2(221,181));
		bloom+=.18*pool(p,vec2(677,651),vec2(137,104));
		warm+=.81*pool(p,vec2(926,714),vec2(128,146));
		warm+=.92*pool(p,vec2(1167,714),vec2(177,165));
		warm+=.44*pool(p,vec2(855,819),vec2(354,124));
		bloom+=.49*pool(p,vec2(926,683),vec2(47,55));
		bloom+=.53*pool(p,vec2(1168,675),vec2(52,64));
	}
	// Tone the painted light instead of replacing outlines or surface texture.
	vec3 dusk=art*vec3(.26,.34,.59)+y*vec3(.03,.07,.15)+vec3(.012,.015,.053);
	vec3 tungsten=art*vec3(1.15,.81,.46)+y*vec3(.03,.038,.055);
	vec3 lit=mix(dusk,tungsten,clamp(warm+.8*window,0.,1.));
	lit+=vec3(1.,.54,.12)*(bloom+.26*window)*(.21+.79*ink);
	lit+=vec3(1.,.92,.68)*white*ink;
	lit+=vec3(1.,.95,.78)*beam*(1.-.61*lit);
	lit=mix(lit,art*vec3(1.03,1.,.96)*shimmer,screen);
	COLOR=vec4(mix(art,lit,strength),COLOR.a);
}
