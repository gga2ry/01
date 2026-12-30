extends Node2D
## Inextensible spine. The rest path goes from the shirt up to the skull.
## Texture vertices are attached in the moving frame of each vertebra.
const H := Vector2(669,376)
const NOSE := Vector2(607,413)
const REST := [Vector2(944,749),Vector2(938,719),Vector2(930,681),Vector2(921,648),Vector2(910,613),Vector2(899,579),Vector2(889,549),Vector2(878,519),Vector2(867,491),Vector2(854,462),Vector2(841,439),Vector2(829,422),Vector2(816,407),Vector2(801,394),Vector2(784,383),Vector2(767,376),Vector2(750,371),Vector2(731,369),Vector2(712,370),Vector2(691,373),H]
const INK := Color("512222")
const WHEAT := Color("ffe082")
const SPOTS := preload("res://game/postcards/bakery/art/Spots.png")
const BUN := preload("res://game/postcards/bakery/art/Roll.png")
const TICKET := preload("res://game/postcards/bakery/art/Ticket.png")
const FACE := preload("res://game/postcards/bakery/art/Face.png")
const EAR := preload("res://game/postcards/bakery/art/EarNear.png")
const FAR := preload("res://game/postcards/bakery/art/EarRear.png")
const JAW := preload("res://game/postcards/bakery/art/Jaw.png")
const EYES := preload("res://game/postcards/bakery/art/Eyes.png")
var ribbon:=ArrayMesh.new()
var caught_age := -1.0
const RELEASE := .36
const IMPACT := 1.01

static func rise(t:float,a:float,b:float)->float:
	return smoothstep(a,b,t)

static func hold(t:float,a:float,b:float,c:float,d:float)->float:
	return smoothstep(a,b,t)-smoothstep(c,d,t)

static func bump(t:float,mid:float,d:float)->float:
	return exp(-pow((t-mid)/d,2.0))

static func acting(t:float, age:float=-1.) -> Vector3:
	var cycle:=t*TAU/15.0
	var eat:=hold(t,4.86,5.16,7.31,7.65)
	var chewing:=eat*sin(TAU*(t-4.86)*1.78)
	var amount:=.152+.008*sin(3*cycle)+.053*hold(t,.85,1.58,2.29,2.95)
	amount+=.008*hold(t,1.97,2.40,2.54,3.25)
	amount*=1.-rise(t,2.65,4.27)
	amount+=.033*bump(t,3.67,.18)-.007*bump(t,4.30,.10)
	amount+=.235*rise(t,4.39,5.34)-.044*rise(t,5.34,5.73)
	amount+=.009*chewing+.067*bump(t,7.52,.24)
	amount+=.086*hold(t,7.85,8.19,9.86,10.58)
	amount-=.078*hold(t,10.86,11.47,12.6,13.46)
	amount+=.011*bump(t,13.9,.16)
	amount-=rise(t,12.80,14.75)*(.039-.008*sin(3*cycle))
	var nod:=.10*sin(cycle*2.)+.018*cos(cycle*5.)
	nod*=1.-hold(t,2.6,4.05,4.59,5.11)
	nod+=.115*hold(t,1.15,1.55,2.11,2.58)-.13*bump(t,3.49,.28)
	nod+=.040*chewing+.145*bump(t,7.46,.21)-.275*hold(t,8.15,8.56,9.92,10.46)
	nod-=.14*hold(t,11.01,11.45,11.81,12.22)
	var tip:=amount*.97+nod
	if age>0. and age<1.8:
		# A short recoil, then a slower return to the uninterrupted idle clock.
		var lift:=hold(age,0.,.18,.195,.43)
		var stiff:=hold(age,0.,.17,.74,1.72)
		amount+=.066*lift+.058*stiff
		tip+=.33*lift-.099*stiff+.048*stiff*sin(age*20.)
	return Vector3(amount,tip,chewing)

static func joints(t:float, age:float=-1.)->PackedVector2Array:
	var a:=acting(t,age)
	var path:=PackedVector2Array([REST[0]])
	for j in range(1,REST.size()):
		var v:Vector2=REST[j]-REST[j-1]
		var q:=float(j)/20.
		# Weight near zero at the collar, lag behind the lifting muzzle.
		var phi:=a.x*1.31*smoothstep(.08,.32,q)
		phi+=sin(PI*q)*.041*(bump(t,4.98+.48*q,.22)-bump(t,3.39+.48*q,.22))
		phi=lerpf(phi,a.y,smoothstep(.74,1.,q))
		path.append(path[-1]+v.rotated(phi))
	return path

static func site(t:float, age:float=-1.)->Transform2D:
	return Transform2D(acting(t,age).y,joints(t,age)[-1])

static func bite_position(t:float)->Vector2:
	return site(t)*(NOSE-H)

func spine(t:float, path:PackedVector2Array)->void:
	var dots:=PackedVector2Array()
	var uv:=PackedVector2Array()
	var idx:=PackedInt32Array()
	for i in REST.size():
		var j:=mini(REST.size()-1,i+1)
		var k:=maxi(0,i-1)
		var right0:Vector2=(REST[j]-REST[k]).normalized().orthogonal()
		var right1:Vector2=(path[j]-path[k]).normalized().orthogonal()
		var bolus:=bump(t,7.58+.93*(1.-i/20.),.092)*smoothstep(1.,4.,i)
		for dx in [-31.,31.]:
			var p0:Vector2=REST[i]+right0*dx
			var p:Vector2=path[i]+right1*dx*(1.+bolus*.25)
			uv.append((p0-Vector2(660,340))/SPOTS.get_size())
			dots.append(p)
		if i>0:
			var m:=2*i
			idx.append_array([m-2,m-1,m,m,m-1,m+1])
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=dots
	a[Mesh.ARRAY_INDEX]=idx
	a[Mesh.ARRAY_TEX_UV]=uv
	ribbon.clear_surfaces()
	ribbon.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	draw_mesh(ribbon,SPOTS)

func express(center:Vector2,rx:float,opening:float,look:Vector2)->void:
	# Closed lids follow the same arc as the lower eyelid.
	var lower:=PackedVector2Array()
	var upper:=PackedVector2Array()
	for i in 17:
		var u:=i/16.
		var span:=4.*u*(1.-u)
		var pt:=center+Vector2((u*2.-1.)*rx,span*6.0-u*1.0)
		lower.append(pt)
		upper.append(pt-Vector2(0,span*opening*7.0))
	if opening>.05:
		var rim:=upper.duplicate()
		var back:=lower.duplicate()
		back.reverse()
		rim.append_array(back.slice(1,back.size()-1))
		draw_colored_polygon(rim,Color("fff8ef"))
		var pupil:=center+Vector2(look.x*rx*.57,4.7-opening*(3.85-1.95*look.y))
		draw_circle(pupil,minf(2.25,opening*2.52),INK,true,-1,true)
		draw_polyline(lower,INK,1.33,true)
	draw_polyline(upper,INK,1.91,true)

func bun(p:Vector2,rotation:float,dim:Vector2)->void:
	draw_set_transform(p,rotation,dim)
	draw_texture(BUN,Vector2(-25,-17))

# Flex a continuous inked contour. The cheek joins the face beneath the eye
# and stays pinned to the upper jaw at the ear, including during a swallow.
var mandible:=ArrayMesh.new()
const ROOT_JAW:=Vector2(595,380)
const HINGE:=Vector2(623.,402.)
const CORNER:=Vector2(621.,404.7)
func bend(p:Vector2, gape:float, pouch:float)->Vector2:
	var front:=1.0-smoothstep(613.,626.,p.x)
	var q:=p.lerp(HINGE+(p-HINGE).rotated(-gape),front)
	# Cheek expands down and out, leaving its top edge under the face.
	var cheek:=smoothstep(619.,644.,p.x)*(1.-smoothstep(644.,665.,p.x))
	var depth:=smoothstep(395.-.35*(p.x-637.),401.-.22*(p.x-637.),p.y)
	q+=Vector2(1.55,6.2)*pouch*cheek*depth
	return q

func _chin(gape:float,pouch:float)->void:
	# A dark oral cavity bridges the lips only while they part.
	if gape>.015:
		var f:=Vector2(603,413.2)
		var bottom:=bend(f,gape,pouch)
		var interior:=PackedVector2Array()
		for j in 11:
			var u:=j*.1
			interior.append(f.lerp(Vector2(620,402.25),u)-H)
		for j in range(10,-1,-1):
			var u:=j*.1
			var b:=f.lerp(CORNER,u)+Vector2(0,1.0+sin(u*PI))
			interior.append(bend(b,gape,pouch)-H)
		draw_colored_polygon(interior,Color("6a2923"))
		if gape>.21:
			var tongue:=bottom.lerp(CORNER,.35)
			draw_line(tongue-Vector2(1,0)-H,tongue+Vector2(4,-2.0)-H,Color("c67052"),1.8,true)
	# Mesh texels and the animated outline share exactly the same skin.
	var coords:=PackedVector2Array()
	var uv:=PackedVector2Array()
	var triangles:=PackedInt32Array()
	for y in 24:
		for x in 39:
			var v:=Vector2(2*x,2*y)
			coords.append(bend(v+ROOT_JAW,gape,pouch)-H)
			uv.append(v/JAW.get_size())
			if y>0 and x>0:
				var k:=y*39+x
				triangles.append_array([k-40,k-39,k,k,k-1,k-40])
	var payload:=[]
	payload.resize(Mesh.ARRAY_MAX)
	payload[Mesh.ARRAY_VERTEX]=coords
	payload[Mesh.ARRAY_TEX_UV]=uv
	payload[Mesh.ARRAY_INDEX]=triangles
	mandible.clear_surfaces()
	mandible.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,payload)
	draw_mesh(mandible,JAW)

func paint(t:float)->void:
	var age := caught_age
	var surprise := hold(age,.0,.13,.86,1.65)
	var path := joints(t,age)
	var a := acting(t,age)
	var cycle:=TAU*t/15.
	var bite:=Transform2D(a.y,path[-1])
	var idle:=.014*sin(3.*cycle)
	var hand:=.245*hold(t,.82,1.19,2.08,2.63)+.255*hold(t,8.08,8.34,10.63,11.41)
	var pivot:=Vector2(906,802)
	draw_set_transform(pivot,idle+hand)
	draw_texture(TICKET,Vector2(876,740)-pivot)
	draw_set_transform(Vector2.ZERO)
	spine(t,path)
	_warm_loaf(t)
	var ear_flick:=.38*(bump(t,1.92,.09)+bump(t,8.1,.075)+bump(t,11.8,.12))-.29*bump(t,8.3,.10)
	var ear_yaw:=ear_flick+.048*sin(cycle*6.)-.30*hold(t,3.69,4.27,4.69,5.32)
	ear_yaw += surprise*(.24+.23*sin(age*21.0))
	var root:=Vector2(630,364)
	draw_set_transform(bite*(root-H),a.y-ear_yaw*.79)
	draw_texture(FAR,Vector2(600,351)-root)
	var eat:=hold(t,4.92,5.20,7.26,7.57)
	var filled:=hold(t,5.0,5.85,7.23,7.61)
	var teeth:=hold(t,3.50,4.05,4.29,4.52)
	var gape:=.48*hold(t,3.48,4.06,4.25,4.51)+.125*hold(t,4.20,4.51,5.31,5.74)
	gape+=eat*(.114+.108*a.z)
	var pouch:=filled*(1.0-.19*a.z)+.08*eat
	gape = lerpf(gape,.46+.065*cos(age*15.),surprise)
	pouch = lerpf(pouch,.58*hold(age,.0,.14,.23,RELEASE),surprise)
	draw_set_transform_matrix(bite)
	_chin(gape,pouch)
	var loafpos:=Vector2(594,422)
	var initial := fposmod(t-age,15.)
	var take_from_rack := age>=0. and age<1.8 and initial>=3.6 and initial<=4.33
	if t<4.33 and not take_from_rack:
		bun(loafpos,-.03,Vector2(1.10,1.15))
	elif t>=4.33 and t<6.84 and not (age>=0. and age<=1.24):
		# Three bites. Tuck the cut edge behind the moving upper lip.
		var gulp:=.31*rise(t,5.02,5.32)+.29*rise(t,5.62,5.89)+.4*rise(t,6.16,6.49)
		var center:=loafpos+Vector2(27*gulp,-21*gulp+1.5*a.z)
		var size:=1.-.86*gulp
		var sc:=Vector2(1.10*size,1.15*size*(1.-.18*bump(t,4.43,.16)+.085*a.z))
		bun(bite*(center-H),a.y-.03+.05*a.z,sc*rise(age,1.24,1.78) if age>0. else sc)
	elif t>=13.46:
		bun(loafpos-Vector2(0,2.8*bump(t,13.56,.08)),-.03,Vector2(1.10,1.15))
	if age>=0. and age<RELEASE:
		# Partly swallowed rolls slide back out as the mouth opens.
		var gulp:=.31*rise(t,5.02,5.32)+.29*rise(t,5.62,5.89)+.4*rise(t,6.16,6.49)
		var present:=initial>4.33 and initial<6.84
		var start:=loafpos+Vector2(27*gulp,-21*gulp+1.5*a.z) if present else NOSE+Vector2(10,-8)
		var free:=rise(age,.0,.29)
		var scale_bun:=lerpf((1.-.86*gulp) if present else .0,1.,free)
		if take_from_rack:
			var grab:=rise(age,.0,.13)
			bun(loafpos.lerp(bite*(loafpos-H),grab),a.y*grab-.03,Vector2(1.1,1.15))
		elif scale_bun>.01:
			bun(bite*(start.lerp(loafpos,free)-H),a.y-.03,Vector2(1.1,1.15)*scale_bun)
	draw_set_transform_matrix(bite)
	draw_texture(FACE,Vector2(590,320)-H)
	# A tapered pen stroke ends in the cheek without exposing the hinge.
	draw_circle(CORNER-H,.9,INK,true,-1,true)
	if filled>.01:
		var ch:=Vector2(645.,396.0+2.1*pouch)-H
		for k in 3:
			draw_line(ch+Vector2(k*3-3.,1),ch+Vector2(k*3-5.,3.5),Color("bd653d",filled*.89),1.1,true)
	var blink:=0.
	for moment in [.6,2.24,4.32,5.41,6.71,7.5,9.69,11.73,13.68]:
		blink=maxf(blink,bump(t,moment,.064))
	var glance:=hold(t,1.02,1.26,2.27,2.55)+hold(t,8.,8.23,10.04,10.21)
	var watch:=hold(t,2.37,2.58,4.28,4.51)+hold(t,11.33,11.96,13.91,14.43)
	var content:=hold(t,5.35,5.55,6.24,6.45)
	var openness:=(.86+.53*glance+.27*watch)*(1.-blink)*(1.-content)
	var look:=Vector2(-.33+.82*glance-.26*watch,.08+.51*glance+.35*watch)
	openness = lerpf(openness,2.45,surprise)
	look = look.lerp(Vector2(-.2,.13+.66*rise(age,.33,.66)),surprise)
	express(Vector2(624,376.6)-H,7.4,openness,look)
	express(Vector2(648,376.2)-H,9.2,openness,look)
	root=Vector2(660,361)
	draw_set_transform(bite*(root-H),a.y+ear_yaw)
	draw_texture(EAR,Vector2(650,338)-root)
	draw_set_transform(Vector2.ZERO)
	if age>=0. and age<1.8:
		_splat(t,age,bite)

func _warm_loaf(t:float)->void:
	# Faint dry-brush wisps above the newly replaced roll.
	var warmth:=1.-rise(t,2.7,3.91)+rise(t,13.49,14.35)
	if warmth<.01: return
	draw_set_transform(Vector2(594,433),-.22,Vector2(1,.23))
	draw_circle(Vector2.ZERO,21,Color(.27,.115,.18,.23*warmth),true,-1,true)
	draw_set_transform(Vector2.ZERO)
	for i in 2:
		var phase:=fposmod(t*2./3.+i*.45,1.)
		var alpha:=sin(PI*phase)*.78*warmth
		var pts:=PackedVector2Array()
		for j in 20:
			var y:=j/19.
			var x:=583+14*i+sin(phase*TAU-y*5.6+i)*3.2
			pts.append(Vector2(x,410-21*y-15*phase))
		draw_polyline(pts,Color(1.,.96,.85,alpha*.28),3.2,true)
		draw_polyline(pts,Color(1.,.96,.85,alpha*.9),1.2,true)

# Touch bounds follow the articulated neck rather than its rectangular texture.
static func hit(p:Vector2,t:float,pad:float)->bool:
	var path := joints(t)
	var q := Transform2D(acting(t).y,path[-1]).affine_inverse()*p+H
	if q.distance_to(Vector2(642,378)) <= 31.+pad: return true
	if q.distance_to(Geometry2D.get_closest_point_to_segment(q,NOSE,Vector2(648,338))) <= 15.+pad: return true
	for j in range(1,path.size()):
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p,path[j-1],path[j])) <= 19.+pad: return true
	if Rect2(905,716,66,107).grow(pad).has_point(p): return true
	if Rect2(883,740,29,43).grow(pad).has_point(p): return true
	return Rect2(914,818,44,149).grow(pad).has_point(p)

func _splat(t:float,age:float,head:Transform2D)->void:
	# Ink drops spring off the temples, leaving the eyes free of overlays.
	if age<.66:
		var pulse:=sin(PI*age/.66)
		for j in 5:
			var dir:=Vector2.from_angle(-2.66+.54*j+head.get_rotation())
			var p:=head*(Vector2(642,364)-H)+dir*(47+49*age)
			draw_set_transform(p,dir.angle(),Vector2.ONE*pulse)
			var mark:=PackedVector2Array([Vector2(-10,0),Vector2(2,-4),Vector2(7,-3),Vector2(9,0),Vector2(7,3),Vector2(2,4)])
			draw_colored_polygon(mark,Color("caf2f5"))
			mark.append(mark[0])
			draw_polyline(mark,INK,1.6,true)
		draw_set_transform(Vector2.ZERO)
	if age<RELEASE: return
	# Derive release pose from idle time, including when a catch straddles 15s.
	var launch:=site(fposmod(t-age+RELEASE,15.),RELEASE)
	var start:=launch*(Vector2(594,422)-H)
	var x:=clampf(lerpf(start.x,540.,.56),535.,655.)
	var awning:=Vector2(x,575.-.136*(x-470.))
	var u:=minf(1.,(age-RELEASE)/(IMPACT-RELEASE))
	var p:=start.lerp(awning,u)-Vector2(0,(awning.y-start.y+94.)*u*(1.-u))
	var after:=age-IMPACT
	var spin:=launch.get_rotation()-.03-TAU*.94*u
	var squash:=bump(age,IMPACT,.037)
	if after>=0.:
		var v:=minf(1.,after/.33)
		p+=Vector2(-43*after,23*v-121*v*(1.-v)+maxf(0.,after-.33)*169.)
		spin+=4.8*after
		_flakes(awning+Vector2(0,11),after)
	var size:=1.-rise(age,1.38,1.64)
	if size>.02:
		if u>.53 and after<0.:
			for j in [-1,1]:
				draw_line(p+Vector2(12*j,-24),p+Vector2(12*j+3,-39),Color(INK,.65),1.6,true)
		bun(p,spin,Vector2(1.1+.17*squash,1.15-.38*squash)*size)
		draw_set_transform(Vector2.ZERO)

func _flakes(origin:Vector2,age:float)->void:
	for j in 14:
		var dx:=age*(54.+13.*(j%6))*(1. if j%2 else -1.)
		var flight:=.23+.026*(j%7)
		var bounce:=minf(flight,age)
		var r:=age-flight
		var hop:=clampf(r,0.,flight*.45)
		var y:=-.136*dx-821.*(bounce*(flight-bounce)+hop*(flight*.45-hop))
		var pos:=origin+Vector2(dx,y+maxf(0.,r)*43.)
		var rad:=(2.7+j%3)*(1.-rise(age,.51,.78))
		draw_circle(pos,rad,INK,true,-1,true)
		draw_circle(pos,rad*.77,Color("ffcb62"),true,-1,true)
