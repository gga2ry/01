extends Node2D
## Deterministic ballistic crumbs with a first impact against the curved
## canopy, a low restitution bounce and a brief rest before they roll off.
const ANIMAL := preload("res://game/postcards/bakery/giraffe.gd")
const TOP := preload("res://game/postcards/bakery/art/Parasol.png")
const HUB := Vector2(513,1114)
const ORIGIN := Vector2(356,958)
const INK := Color("81361f")
const G := 935.
var pieces:Array[Dictionary] = []

func surface(x:float)->float:
	return 986.+.0039*pow(x-502,2)

func _ready()->void:
	var rng:=RandomNumberGenerator.new()
	rng.seed=10037
	for i in range(39):
		var cluster:=i%5
		var born:float=[4.68,5.19,5.81,6.28,6.74][cluster]+rng.randf_range(-.072,.192)
		var size:=rng.randf_range(1.66,4.34)
		var p:Vector2=ANIMAL.bite_position(born)+Vector2(rng.randf_range(-12.,2.),rng.randf_range(5.,15.))
		var dest:=rng.randf_range(439,577)
		var y0:=surface(dest)-size+rng.randf_range(0,7)
		var vy:=rng.randf_range(-70,100)
		var life:=(-vy+sqrt(vy*vy+2.*G*(y0-p.y)))/G
		var wind:float=rng.randf_range(-38,60)
		var xvel:float=(dest-p.x-.5*wind*life*life)/life
		var sign_x:=signf(dest-502.)
		var turn:float=sign_x*rng.randf_range(16,44)
		var bounce:=rng.randf_range(.235,.51)
		pieces.append({"born":born,"size":size,"p":p,"v":Vector2(xvel,vy),"wind":wind,
			"dest":Vector2(dest,y0),"life":life,"turn":turn,"bounce":bounce,
			"release":rng.randf_range(8.44,9.78),"phase":rng.randf()*TAU,"scale_y":rng.randf_range(.59,1.05)})

func crumb(p:Vector2,r:float,theta:float,aspect:float)->void:
	draw_set_transform(p,theta,Vector2(r,r*aspect))
	var pts:=PackedVector2Array([Vector2(-.85,-.43),Vector2(-.09,-1.05),Vector2(.88,-.58),Vector2(.98,.29),Vector2(.32,.98),Vector2(-.72,.71)])
	draw_colored_polygon(pts,Color("#f8ad43"))
	pts.append(pts[0])
	draw_polyline(pts,INK,.28,true)
	draw_circle(Vector2(.13,-.11),.70,Color("ffdf71"),true,-1,true)
	draw_circle(Vector2(.28,-.46),.33,Color("fff1b9"),true,-1,true)
	draw_set_transform(Vector2.ZERO)

func paint(t:float)->void:
	var jiggle:=0.
	for k in pieces:
		var since:float=t-k.born-k.life
		if since>0 and since<.46: jiggle+=.32*sin(28*since)*exp(-since*7.6)
	var tip:= ANIMAL.hold(t,8.79,9.05,9.36,9.84)
	var angle:=.0046*sin(t*TAU/5.)+.0051*jiggle-.068*tip
	var up:=Vector2(0,1.96*jiggle+2.5*tip)
	var canopy:=Transform2D(angle,HUB+up)
	draw_set_transform_matrix(canopy)
	draw_texture(TOP,ORIGIN-HUB)
	draw_set_transform(Vector2.ZERO)
	for k in pieces:
		var a:float=t-k.born
		if a<0. or t>11.43: continue
		var r:float=k.size
		var p:Vector2
		var after:float=a-k.life
		if after<0.:
			p=k.p+k.v*a+Vector2(k.wind,G)*.5*a*a
			r*=smoothstep(0,.065,a)
			if k.size>2.9 and fmod(a*7.,4.)<1.0:
				var back:Vector2=-(k.v+Vector2(0,G*a)).normalized()
				draw_line(p+back*(r+2),p+back*(r+7),Color("#9e552f",.53),.99,true)
		else:
			var q:=minf(after,k.bounce)
			var x:float=k.dest.x+k.turn*q
			var y:float=k.dest.y+surface(x)-surface(k.dest.x)-.5*G*q*(k.bounce-q)
			if after<.13 and k.size>3.75:
				var alpha:=1.-after/.13
				for j in [-1.,1.]:
					var s:Vector2=k.dest+Vector2(4*j,-4)
					draw_line(s,s+Vector2(6*j,-7)*(1.-alpha),Color("#ffdca2",alpha),1.48,true)
			if after>k.bounce:
				q=clampf(after-k.bounce,0.,k.bounce*.31)
				y-=.5*G*q*(k.bounce*.31-q)
				var run:=maxf(0,t-k.release)
				var sign_x:=signf(k.turn)
				var dist:=absf(502.+sign_x*132.-x)
				var exit_at:=sqrt(dist/258.)
				var v:=minf(run,exit_at)
				x+=sign_x*258*v*v
				y=surface(x)+y-surface(k.dest.x+k.turn*k.bounce)
				if run>exit_at:
					var d:=run-exit_at
					x+=sign_x*158*d
					y+=d*(210+.5*G*d)
					r*=1.-smoothstep(0.21,.58,d)
			p=canopy*(Vector2(x,y)-HUB)
		if r>.19:
			var spin:float=k.phase+minf(a,k.life+k.bounce)*8.4+maxf(0.,t-k.release)*k.turn*.51
			crumb(p,r,spin,k.scale_y)
