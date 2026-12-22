extends SceneTree
## Offline procedural materials for the Compatibility renderer.
## Rebuild with --headless --script res://room/tools/bake.gd

const N=512
const W=2304
const H=768
const FIRES=[237,525,789,937,1166,1401,1535,1731,2086]
var rng=RandomNumberGenerator.new()
var noise=FastNoiseLite.new()
var sky:Image
var mask:Image

func _initialize():
	rng.seed=913415
	noise.seed=17085
	noise.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.fractal_octaves=5
	noise.fractal_gain=0.58
	noise.frequency=1
	wear()
	afterburn()
	quit()

# Save the generated image as a texture the room can load directly.
func bake(source,id):
	source.generate_mipmaps()
	var tex=ImageTexture.create_from_image(source)
	var error=ResourceSaver.save(tex,"res://room/"+id+".res",ResourceSaver.FLAG_COMPRESS)
	print("Baked ",id," ",source.get_size()," ",error_string(error))
	assert(error==OK)

#region Tileable surface damage
# Combine broad stains, fine grit and hand-drawn damage in one texture.
func wear():
	# RG hold cloudy dirt and aggregate. B holds fine cuts. A holds cracked
	# concrete. Periodic noise prevents lighting seams between adjacent panels.
	mask=Image.create(N,N,false,Image.FORMAT_RGBA8)
	noise.frequency=0.014
	var broad=noise.get_seamless_image(N,N,false,false,0.2)
	noise.frequency=0.087
	var grit=noise.get_seamless_image(N,N,false,false,0.2)
	noise.frequency=1
	for y in N:
		for x in N:
			var tooth=grit.get_pixel(x,y).r
			mask.set_pixel(x,y,Color(broad.get_pixel(x,y).r,0.62*tooth+0.38*rng.randf(),0.0,0.0))
	for j in 650:
		var origin=Vector2(rng.randf()*N,rng.randf()*N)
		var size=pow(rng.randf(),4)*66+2
		var slope=rng.randf_range(-0.45,0.53)+(1.13 if j%5==0 else 0.0)
		var power=rng.randf_range(0.22,1)
		for i in int(size):
			var p=origin+Vector2.from_angle(slope)*i
			etch(p,2,power*(1.0-i/size))
	for j in 6:
		crack(Vector2(rng.randf()*N,rng.randf()*N),rng.randf()*TAU,3,13)
	bake(mask,"wear")

# Wrap marks across the image edges so the damage pattern tiles cleanly.
func etch(point,channel,value):
	var x=posmod(roundi(point.x),N)
	var y=posmod(roundi(point.y),N)
	var c=mask.get_pixel(x,y)
	c[channel]=maxf(value,c[channel])
	mask.set_pixel(x,y,c)

# Trace a fracture through the damage mask.
func crack(origin,angle,depth,amount):
	for k in amount:
		angle+=rng.randf_range(-0.58,0.58)
		var size=rng.randi_range(3,16)
		var direction=Vector2.from_angle(angle)
		for i in size:
			var p=origin+direction*i
			etch(p,3,0.12+depth*0.27)
			if depth==3: etch(p+Vector2.RIGHT,3,0.70)
		origin+=direction*size
		if depth>1 and rng.randf()<0.34:
			crack(origin,angle+rng.randf_range(-1.25,1.25),depth-1,maxi(3,amount/2))

#endregion

#region Skyline and distant fires
# Paint the distant skyline in layers before adding the foreground details.
func afterburn():
	sky=Image.create(W,H,false,Image.FORMAT_RGB8)
	# A hot inversion trapped between the skyline and the soot.
	for y in H:
		var heat=smoothstep(125.0,448.0,y)
		for x in W:
			var cloud=noise.get_noise_2d(x*0.005,y*0.011)
			var rolling=noise.get_noise_2d(x*0.017,y*0.016)
			var warmth=clampf(heat+0.34*cloud+0.11*rolling,0.0,1.0)
			var color=Color("15171a").lerp(Color("774030"),warmth).lerp(Color("f79348"),warmth*warmth*0.84)
			sky.set_pixel(x,y,color)
	for layer in 3:
		var x=-10
		while x<W:
			var width=rng.randi_range(20,62)+layer*5
			var top=rng.randi_range(321,399)+layer*22
			if x>720 and x<799: top+=35
			var shade=[Color("67392c"),Color("442925"),Color("281c1b")][layer]
			tower(x,top,width,shade*rng.randf_range(0.84,1.22))
			x+=width+rng.randi_range(-3,22)
	# Wind pulls smoke up and to the right from pockets of fire.
	for source in FIRES:
		var base=rng.randi_range(413,447)
		for y in range(98,base+42):
			var rise=base-y
			var spread=20+0.31*maxi(0,rise)
			var plume=source+rise*0.37+sin(y*0.041)*10
			for x in range(int(plume-200),int(plume+201)):
				if x<0 or x>=W: continue
				var c=sky.get_pixel(x,y)
				var swirl=noise.get_noise_2d((x+rise)*0.02,y*0.023)
				var curl=noise.get_noise_2d(x*0.053,y*0.038)
				var smoke=1-absf(plume-x)/spread+0.53*swirl+0.29*curl
				smoke=clampf(smoke*0.95,0.0,1.0)*smoothstep(42,105,rise)*(1-smoothstep(187,321,rise))
				c=c.lerp(Color("191619"),smoke*0.92)
				var d=Vector2((x-source)*0.84,rise*0.82).length()
				c=c.lerp(Color("ff5819"),0.66*(1-smoothstep(0,129,d)))
				var ignition=Vector2((x-plume)*1.73,rise).length()+swirl*20+curl*22
				c=c.lerp(Color("ffad38"),1-smoothstep(24,59,ignition))
				c=c.lerp(Color("fff3b5"),1-smoothstep(4,33,ignition))
				sky.set_pixel(x,y,c)
	# Bombed industrial stacks, suspended cables and exposed reinforcing bars.
	for x in [164,405,651,719,845,1012,1221,1314,1484,1603,1845,2131]:
		var top=rng.randi_range(259,345)
		var metal=Color("211c1c")
		var height=438-top
		bar(x,top,11,height,metal)
		for k in maxi(2,int(height/39)):
			bar(x-4,top+k*33+6,19,4,metal)
			bar(x+2,top+k*33+13,2,11,Color("6b3928"))
		bar(x+3,top-4,3,4,Color("ff6134"))
		for j in 2:
			for u in 82:
				var delta=u/82.0
				var shift=roundi(19*sin(delta*PI)+delta*46)
				bar(x+6+u,top+34+j*7+shift,1,2,metal)
	var x=-8
	while x<W:
		var width=rng.randi_range(30,79)
		var top=rng.randi_range(425,481)
		tower(x,top,width,Color("140f10"))
		x+=width+rng.randi_range(-4,12)
	for i in 1300:
		bar(rng.randi_range(0,W-1),rng.randi_range(274,480),1,rng.randi_range(1,3),Color("ffad61")*rng.randf_range(0.45,1.05))
	bake(sky,"afterburn")

func bar(x,y,w,h,color):
	sky.fill_rect(Rect2i(x,y,w,h),color)

# Build a single silhouette and its rows of windows.
func tower(x,y,w,color):
	bar(x,y,w,H-y,color)
	for i in int(w/4):
		var h=rng.randi_range(0,8)
		bar(x+4*i,y-h,4,h,color)
		if rng.randf()<0.24: bar(x+4*i,y-h-10,1,13,color)
	for floor in 11:
		if rng.randf()>0.76: bar(x-2,y+8+floor*14,w+4,3,color)
		for col in int(w/10):
			var roll=rng.randf()
			if roll>0.92:
				bar(x+col*10+3,y+floor*14+6,5,4,Color("ff8d39")*rng.randf_range(0.5,1.0))
			elif roll>0.36:
				bar(x+col*10+3,y+floor*14+6,5,7,color*0.68)

#endregion
