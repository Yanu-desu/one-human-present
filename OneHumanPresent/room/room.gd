extends Node3D

const STEEL="6d7376"
const DARK="292d31"
const TRIM="a0a19c"
const LIGHT="+b5362d"
const FROST="+afb6b4"
const WEAR=preload("res://room/wear.res")
const DECAY=preload("res://room/decay.gdshader")
var prologue=false
var intercom:Node3D
var intercom_led:MeshInstance3D
var guide_light:OmniLight3D
var weathered={}
var construction=true
const TARGETS={
	"chair": Vector3(0,0.97,1.38),
	"manifest":Vector3(-2.00,1.20,0.70),
	"tape_deck":Vector3(0.91,1.04,0.14),
	"dystenvia":Vector3(0.86,1.254,-0.86)
}
const STOPS={
	"chair":Vector3(0,1.53,2.69),
	"manifest":Vector3(-1.54,1.53,1.84),
	"tape_deck":Vector3(1.55,1.53,0.85),
	"dystenvia":Vector3(1.59,1.53,-0.40)
}
var cam=Camera3D.new()
var active=false
var seated=false
var mats={}
var heads=[]
var eyes=[]
var beacons=[]
const CHARACTERS=["iona","dystenvia","mim","sable","vesper"]
var actors=[]
var witness=0
var leads=[]
var latches=[]
var mouths=[]
var gazes=[]
var brows=[]
var mouth_edges=[]
var arms=[]
var negative_eyes=[]
var fractures=[]
var reaction="idle"
var contours={}
var expression=[0.0,0.0,0.0,0.0]
const REACTION_IDS=["pleased","alarmed","broken","uncanny"]
var speakers=[]
var reels=[]
var tape_lamp:MeshInstance3D
var talking=-1
var speaking_time=0.0
var playing=false
var phase=0.0
var side=-1
var reduced_motion=false
var saved_pose:Transform3D
# Local camera position, aim and vertical field of view. The walk camera's
# transform is saved separately and never participates in a dialogue move.
const SHOTS={
	"desk":[Vector3(0,1.28,1.60),Vector3(0,1.039,-0.12),44.0],
	"hand":[Vector3(-0.07,1.62,2.27),Vector3(-0.07,0.94,0.665),48.0],
	"board":[Vector3(-0.07,1.79,2.22),Vector3(-0.07,0.91,0.68),49.0],
	"played":[Vector3(-0.11,1.68,2.22),Vector3(-0.11,0.93,0.665),48.0],
	"wide":[Vector3(-0.08,1.35,1.78),Vector3(0,1.015,-0.15),47.0],
	"witness":[Vector3(-0.115,1.29,1.46),Vector3(0,1.093,-0.23),37.5],
	"guide":[Vector3(0.17,1.28,1.61),Vector3(0.067,1.081,-0.17),42.0],
}
const PROLOGUE_SHOTS={
	"desk":[Vector3(0.17,1.27,1.61),Vector3(0.23,1.05,-0.1),45.0],
	"wide":[Vector3(-0.06,1.36,1.73),Vector3(0.25,1.02,-0.1),50.0],
	"witness":[Vector3(-0.175,1.275,1.47),Vector3(0.115,1.101,-0.1),39.6],
	"guide":[Vector3(0.583,1.263,1.485),Vector3(0.36,1.09,-0.1),39.7],
}
var shot="desk"
var shot_elapsed=1.0
var shot_duration=0.50
var shot_start:Transform3D
var shot_start_fov=46.0
var mouth_level=-1.0
var mouth_envelope=0.0
var witness_focus=0.0
var guide_focus=0.0
var blocks=[
	Rect2(-1.34,-0.24,2.68,1.62),
	Rect2(-0.56,1.19,1.12,0.66),
	Rect2(-0.77,-0.99,1.95,0.99),
	Rect2(-2.69,0.04,1.16,1.25),
	Rect2(-2.69,-2.0,1.08,1.86)
]

#region Build the room and position the cast
# Build the 3D scene in code. Start here to find where each prop or character is created.
func _ready():
	var environment=Environment.new()
	environment.background_mode=Environment.BG_COLOR
	environment.background_color=Color("080a0c")
	environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color=Color("a5b1be")
	environment.ambient_light_energy=0.145
	cam.environment=environment
	add_child(cam)
	cam.near=0.03
	cam.make_current()
	chamber()
	equipment()
	batch_boxwork()
	construction=false
	for i in LANES.size():
		for j in 3:
			var point=card_slot(i)+Vector3((j-1)*0.053,0.003,0.128-ROW_GAP)
			var lamp=box(point,Vector3(0.043,0.003,0.012),"+a6e6d7")
			lamp.visible=false
			board_lights.append(lamp)
	speaker_box()
	for id in CHARACTERS:
		person(Vector3(0.63,0,-0.47) if id=="dystenvia" else Vector3(0,0,-0.23),id)
	set_witness("iona")
	point_at("chair")
	set_priority("")

func set_active(value:bool):
	active=value

func set_prologue(value:bool):
	if prologue==value: return
	prologue=value
	if actors.is_empty(): return
	_sync_cast()
	if seated:
		shot_start=cam.transform
		shot_start_fov=cam.fov
		shot_elapsed=0.0
		shot_duration=0.53
		if reduced_motion: _finish_shot()

func _sync_cast():
	for i in actors.size(): actors[i].visible=i==witness or (i==1 and prologue)
	intercom.visible=not prologue
	guide_light.visible=prologue
	intercom_led.visible=talking==1

func _frame():
	return PROLOGUE_SHOTS[shot] if prologue and PROLOGUE_SHOTS.has(shot) else SHOTS[shot]

func set_reduced_motion(value:bool):
	reduced_motion=value
	if value:
		set_reaction(reaction)
		if seated: _finish_shot()

func set_mouth_level(value:float):
	mouth_level=clampf(value,0.0,1.0) if value>=0 and is_finite(value) else -1.0

#endregion

#region Dialogue camera movement
# Start a camera move from the current view so changing speakers can interrupt a shot.
func set_shot(id:String):
	if not seated: return
	var requested=id if SHOTS.has(id) else "desk"
	if requested==shot: return
	shot=requested
	# Interruptible so skipping a line always starts from the visible frame.
	shot_start=cam.transform
	shot_start_fov=cam.fov
	shot_elapsed=0.0
	shot_duration=0.44 if shot in ["desk","hand","board"] else 0.70
	if reduced_motion: _finish_shot()

func _target_pose():
	var frame=_frame()
	var aim=frame[1]
	# The witness bows on defeat. Keep her face above the dialogue panel.
	if shot=="witness": aim.y-=0.099*expression[2]
	if shot=="guide": aim.y-=0.077*expression[2]
	if shot=="wide": aim.y-=0.068*expression[2]
	return Transform3D(Basis.IDENTITY,frame[0]).looking_at(aim)

func _finish_shot():
	shot_elapsed=shot_duration
	cam.transform=_target_pose()
	cam.fov=_frame()[2]

func _update_shot(dt):
	if not seated: return
	if shot_elapsed>=shot_duration:
		if shot!="desk": cam.transform=_target_pose()
		return
	shot_elapsed=minf(shot_elapsed+dt,shot_duration)
	var u=smoothstep(0.0,shot_duration,shot_elapsed)
	cam.transform=shot_start.interpolate_with(_target_pose(),u)
	cam.fov=lerpf(shot_start_fov,_frame()[2],u)

#endregion

#region Witness expressions, speech and tape playback
func set_reaction(id:String):
	reaction=id if id in REACTION_IDS else "idle"
	if reduced_motion:
		for i in REACTION_IDS.size(): expression[i]=float(reaction==REACTION_IDS[i])

func set_speaker(speaker:String):
	var who=CHARACTERS.find(speaker.strip_edges().to_lower())
	if who!=1 and who!=witness: who=-1
	if talking!=who:
		speaking_time=0.0
		mouth_envelope=0.0
		if who==-1: mouth_level=-1.0
	talking=who
	intercom_led.visible=talking==1
	for i in speakers.size(): speakers[i].visible=i==talking

func set_tape_playing(on:bool):
	playing=on
	if tape_lamp: tape_lamp.visible=on

func set_witness(id:String):
	var next=CHARACTERS.find(id.to_lower())
	if next<0 or next==1: next=0
	if next!=witness:
		set_speaker("")
		set_priority("")
		set_reaction("idle")
		expression.fill(0.0)
	witness=next
	_sync_cast()

#endregion

#region Chair, interaction targets and free movement
# Save the walk camera when sitting down so standing restores the previous view.
func set_seated(value:bool):
	if value==seated: return
	seated=value
	shot="desk"
	shot_elapsed=shot_duration
	if seated:
		saved_pose=cam.transform
		_finish_shot()
	else:
		cam.fov=71
		cam.transform=saved_pose

func set_priority(value:String):
	side={"left":-1,"right":1}.get(value,0)
	for b in beacons: b.visible=signf(b.position.x)==side

# Guided navigation moves directly to a predefined stop facing the selected object.
func point_at(target:String):
	if not STOPS.has(target): return
	seated=false
	shot="desk"
	shot_elapsed=shot_duration
	cam.fov=71
	cam.position=STOPS[target]
	cam.look_at(TARGETS[target])

# Choose the interaction target for the prompt and the Use action.
func nearby()->String:
	if seated: return ""
	var match_id=""
	var best=0.855
	for id in TARGETS:
		var delta=TARGETS[id]-cam.position
		if delta.length()>1.90: continue
		var alignment=(-cam.basis.z).dot(delta.normalized())
		if alignment>best:
			best=alignment
			match_id=id
	return match_id

func _input(event):
	if active and not seated and event is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		cam.rotation.y-=event.screen_relative.x*0.0023
		cam.rotation.x=clampf(cam.rotation.x-event.screen_relative.y*0.0023,-1.25,1.25)

func _physics_process(dt):
	if seated or not active or Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED: return
	cam.rotation.y+=dt*1.65*(int(Input.is_key_pressed(KEY_LEFT))-int(Input.is_key_pressed(KEY_RIGHT)))
	cam.rotation.x=clampf(cam.rotation.x+dt*1.35*(int(Input.is_key_pressed(KEY_UP))-int(Input.is_key_pressed(KEY_DOWN))),-1.25,1.25)
	var move=Vector3(int(Input.is_physical_key_pressed(KEY_D))-int(Input.is_physical_key_pressed(KEY_A)),0,int(Input.is_physical_key_pressed(KEY_S))-int(Input.is_physical_key_pressed(KEY_W)))
	move=move.normalized().rotated(Vector3.UP,cam.rotation.y)*dt*(3.4 if Input.is_physical_key_pressed(KEY_SHIFT) else 2.1)
	_step(move)

func _step(move:Vector3):
	for axis in [0,2]:
		var p=cam.position
		p[axis]+=move[axis]
		var safe=absf(p.x)<2.39 and p.z>-1.63 and p.z<3.65
		for block in blocks:
			if block.has_point(Vector2(p.x,p.z)): safe=false
		if safe: cam.position=p

#endregion

#region Animate the camera, characters and faces
func _process(dt):
	phase=0.0 if reduced_motion else phase+dt
	for k in REACTION_IDS.size():
		var target=float(reaction==REACTION_IDS[k])
		expression[k]=target if reduced_motion else lerpf(expression[k],target,1.0-exp(-dt*10.5))
	_update_shot(dt)
	var ease=1.0 if reduced_motion else 1.0-exp(-dt*5.2)
	witness_focus=lerpf(witness_focus,float(seated and shot=="witness"),ease)
	guide_focus=lerpf(guide_focus,float(seated and shot=="guide" and prologue),ease)
	if playing and not reduced_motion:
		for reel in reels: reel.rotation.z-=dt*2.55
	if talking!=-1: speaking_time+=dt
	if mouth_level>=0.0:
		var response=42.0 if mouth_level>mouth_envelope else 22.0
		mouth_envelope=lerpf(mouth_envelope,mouth_level,1.0-exp(-response*dt))
	for i in heads.size():
		if i!=witness and not (i==1 and prologue): continue
		var h=heads[i]
		var t=phase+i*1.3
		var relative=cam.position-h.global_position
		var tracking=clampf(atan2(relative.x,maxf(relative.z,0.32)),-1.08,1.08)
		h.rotation=Vector3(0.055+sin(t*1.7)*0.025,side*0.13 if i!=1 else tracking+0.048*sin(t*1.2),0.04*sin(t))
		if i==2: h.rotation.z+=0.12
		if i==3: h.rotation.x-=0.074
		if i==4: h.rotation.x+=0.073
		h.position.y=1.296+0.006*sin(t*1.8)
		# The listener looks toward the voice, the speaker leans in.
		if i==1:
			h.rotation.y-=0.43*witness_focus
			h.rotation.z+=0.048*guide_focus
			h.position.x=-0.026*guide_focus
		else:
			h.rotation.y+=0.29*guide_focus
			h.position.x=0.012*guide_focus
		var syllable=0.0
		if talking==i and not reduced_motion:
			# A short phrase eases to rest if the player lingers on its caption.
			var age=speaking_time
			var pause=clampf(1.0+sin(age*4.4)*1.25,0.0,1.0)
			var weight=clampf((4.6-age)*2.0,0.0,1.0)
			syllable=mouth_envelope if mouth_level>=0.0 else absf(sin(age*13.5+sin(age*7.0)))*pause*weight
			h.rotation.x+=0.045*sin(age*6.1)*weight
			h.rotation.z+=0.044*sin(age*3.1)*weight
		pose_face(i,h,syllable)
	if witness==0:
		for piece in leads: piece.rotation.z=sin(phase*1.7+piece.position.x)*0.032
	elif witness==4:
		for i in latches.size(): latches[i].rotation.z=0.047*sin(phase*1.6+0.7*i)

# Combine speech and reaction animation on the same face.
func pose_face(i,h,syllable):
	var guide=i==1
	var delight=expression[0] if not guide else 0.24*expression[1]
	var alarm=expression[1] if not guide else 0.28*expression[0]+0.60*expression[3]
	var broken=expression[2] if not guide else 0.0
	var uncanny=expression[3] if not guide else 0.0
	var smile=delight+uncanny*1.28-broken*0.62-alarm*0.28+(0.36 if i==2 else 0)
	# The guide looks across at the witness when the projection fails.
	if guide: h.rotation.y-=0.48*expression[2]
	h.rotation.x+=-0.107*delight-0.098*alarm+0.22*broken+0.072*uncanny
	h.rotation.z+=delight*0.105+broken*0.24-uncanny*0.19
	h.rotation.y*=1.0-uncanny
	h.position.z=0.029*delight-0.056*alarm+0.063*broken+0.085*uncanny+(0.062*guide_focus if guide else 0.013*witness_focus)
	h.position.y+=-0.067*broken+0.012*alarm-0.012*uncanny
	var blink=clampf(absf(fmod(phase+i*1.23,4.3)-2.15)*12.0,0.045,1.0)
	var openness=1.0+alarm*0.31-0.31*delight-0.77*broken+0.22*uncanny
	if i==3: openness*=0.76+0.23*alarm
	if i==2: openness*=1.13
	var mouth_width=0.028+0.007*delight-0.012*alarm+0.027*uncanny
	var mouth_height=0.004+0.019*syllable+0.021*alarm+0.008*broken+0.010*uncanny
	mouths[i].scale=Vector3(mouth_width*(1.0+0.50*alarm),mouth_height,0.007)
	mouths[i].position.y=-0.092-0.004*syllable
	fractures[i].visible=broken>0.49
	for j in 2:
		var idx=i*2+j
		var s=j*2-1
		var edge=mouth_edges[idx]
		edge.rotation.z=s*smile*0.52
		edge.scale=Vector3(mouth_width*0.68,mouth_height*0.42*(1.0-alarm*0.94),0.005)
		edge.position=Vector3(s*mouth_width*0.65,-0.092+0.006*smile-0.004*syllable,0.138)
		var eye=eyes[idx]
		eye.scale.y=0.80*openness*lerpf(blink,1.0,uncanny)
		eye.rotation.z=s*(0.075*delight-0.11*broken)
		gazes[idx].scale.x=1.0-0.41*alarm-0.34*uncanny
		gazes[idx].scale.y=1.0-0.43*alarm-0.24*uncanny
		gazes[idx].position.x=-0.0025*s+(0.0045*side+0.005*guide_focus if not guide else -0.008*expression[2]-0.004*witness_focus)
		gazes[idx].position.y=-0.004*broken
		negative_eyes[idx].visible=uncanny>0.52
		var neutral=-0.28 if i in [2,4] else 0.17
		var tilt=neutral*(1.0-delight-alarm-broken-uncanny)+0.34*delight-0.37*alarm-0.47*broken+0.04*uncanny
		brows[idx].rotation.z=s*tilt
		brows[idx].position.y=0.040+0.014*alarm-0.012*broken+0.008*uncanny+(0.013 if i==2 else 0.0)
		if j==1: brows[idx].position.y+=0.007*delight
		arms[idx].rotation.z=s*(0.21+alarm*0.09-broken*0.13)
		arms[idx].position.y=0.939+0.027*alarm-0.035*broken

#endregion

#region Materials, mesh builders, lights and labels
func worn(c,kind=0):
	var key=c+str(kind)
	if not weathered.has(key):
		var material=ShaderMaterial.new()
		material.shader=DECAY
		material.set_shader_parameter("paint",Color(c))
		material.set_shader_parameter("surface_kind",kind)
		material.set_shader_parameter("damage",WEAR)
		weathered[key]=material
	return weathered[key]

func mat(c):
	if construction and not c.begins_with("+"):
		if c in ["565a60","525457","34373b","3a3e41"]: return worn(c,1)
		if c=="494d52": return worn(c,2)
		if c in [STEEL,DARK,TRIM,"8c593b","324044","b99b5d","263d40","a1aa9f","8e3626","253739"]: return worn(c)
	if mats.has(c): return mats[c]
	var m=StandardMaterial3D.new()
	m.albedo_color=Color(c.trim_prefix("+"))
	if c.begins_with("+"): m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	if m.albedo_color.a<1.0: m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mats[c]=m
	return m

func part(mesh,p,c,parent):
	var n=MeshInstance3D.new()
	n.mesh=mesh
	n.material_override=mat(c)
	parent.add_child(n)
	n.position=p
	return n

func group(p,host=self):
	var n=Node3D.new()
	host.add_child(n)
	n.position=p
	return n

func box(p,s,c,host=self):
	var m=BoxMesh.new()
	m.size=s
	return part(m,p,c,host)

func ball(p,s,c,host=self):
	var m=SphereMesh.new()
	m.radial_segments=18
	m.rings=10
	var n=part(m,p,c,host)
	n.scale=s*2
	return n

# Reuse sculpted meshes across all five figures. Front remains tangent to the
# eyelids and lips. The lower face narrows at the jaw, and hair tapers to tips.
func sculpt(piece,kind):
	if not contours.has(kind):
		var sphere=SphereMesh.new()
		sphere.radial_segments=36
		sphere.rings=20
		var data=sphere.get_mesh_arrays()
		var points=data[Mesh.ARRAY_VERTEX]
		var colors=PackedColorArray()
		for i in points.size():
			var v=points[i]
			var low=clampf(-v.y*2.0,0.0,1.0)
			var shade=Color.WHITE
			if kind in ["face","human"]:
				v.x*=1.0-0.28*pow(low,1.75)
				v.y*=1.0-0.043*low
				var cheek=clampf(1.0-Vector2(abs(v.x)-0.286,v.y+0.14).length()*7.4,0.0,1.0)
				shade=Color.WHITE.lerp(Color("ffb8a6"),cheek*0.55)
				if v.y>0.09: shade=shade.lerp(Color("c797a3"),minf(0.44,(v.y-0.09)*3.0))
				if kind in ["human","face"]:
					var tired=clampf(1.0-Vector2(absf(v.x)-0.219,(v.y+0.132)*1.9).length()*5.2,0.0,1.0)
					var soot=smoothstep(0.13,0.46,absf(v.x)+sin(v.y*78.0+v.x*44.0)*0.04)
					shade=shade.lerp(Color("5c3336"),tired*0.61)
					shade=shade.lerp(Color("665045"),soot*(0.46 if kind=="human" else 0.21))
			else:
				v.x*=1.0-0.75*pow(low,1.33)
				v.x+=low*low*0.082
				v.z*=1.0-0.32*low
				var shine=clampf(1.0-absf(v.y-0.069-v.x*0.19)*21.0,0.0,1.0)
				shade=Color.WHITE*(0.98+0.54*shine-0.24*low)
				shade.a=1.0
			points[i]=v
			colors.append(shade)
		data[Mesh.ARRAY_VERTEX]=points
		data[Mesh.ARRAY_COLOR]=colors
		var surface=ArrayMesh.new()
		surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		contours[kind]=surface
	piece.mesh=contours[kind]
	piece.material_override.vertex_color_use_as_albedo=true

func tube(p,r,h,c,host=self,bottom=1.0):
	var m=CylinderMesh.new()
	m.radial_segments=24
	m.top_radius=r
	m.bottom_radius=r*bottom
	m.height=h
	return part(m,p,c,host)

func lamp(p,c,e,r):
	var l=OmniLight3D.new()
	add_child(l)
	l.position=p
	l.light_color=Color(c)
	l.light_energy=e
	l.omni_range=r
	l.omni_attenuation=1.3
	return l

func words(p,msg,size,c,host=self):
	var tag=Label3D.new()
	tag.text=msg
	tag.font_size=64
	tag.outline_size=0
	tag.pixel_size=size/64
	tag.modulate=Color(c)
	host.add_child(tag)
	tag.position=p
	return tag

#endregion

#region Character models, hair and restraints
# Build one figure and keep references to the parts that move during dialogue.
func person(p,id):
	var projected=id!="dystenvia"
	var base=group(p)
	actors.append(base)
	if not projected:
		tube(Vector3(0,0.266,0),0.045,0.53,STEEL,base)
		tube(Vector3(0,0.012,0),0.22,0.021,DARK,base)
		box(Vector3(0,0.514,0),Vector3(0.476,0.068,0.436),DARK,base)
		box(Vector3(0,0.825,-0.185),Vector3(0.476,0.52,0.068),DARK,base)
		box(Vector3(0,0.793,0.318),Vector3(0.581,0.084,0.21),STEEL,base)
	var paint={
		"iona":["752e1d","bd6235","f3c6ac","6f5541","996346","+e7834a","b4502b"],
		"dystenvia":["252226","454246","dcb18d","283136","414745","+cf5440","986b45"],
		"mim":["122528","335158","ebd4c2","556569","394348","+8ccfc4","356973"],
		"sable":["251b24","843a43","c48c74","582e2d","43272c","+e55947","d24f3d"],
		"vesper":["928e8b","d9d6c8","e7d1c4","292932","42404a","+beabc9","84778e"]
	}[id]
	var hair=paint[0]
	var shine=paint[1]
	var skin=paint[2]
	var coat=paint[3]
	var sleeve=paint[4]
	var accent=paint[5]
	var iris=paint[6]
	var glove="41454a" if projected else "272c2d"
	var ink="191416"
	var head=group(Vector3(0,1.296,0),base)
	head.scale=Vector3(0.843,0.902,0.887)
	heads.append(head)
	tube(Vector3(0,1.114,0),0.061,0.217,skin,base)
	tube(Vector3(0,0.805,0),0.184,0.49,coat,base,0.84).scale.z=0.72
	ball(Vector3(0,1.014,0),Vector3(0.231,0.082,0.13),coat,base)
	tube(Vector3(0,1.074,0),0.084,0.075,"282427",base,1.30)
	box(Vector3(0,0.925,0.13),Vector3(0.016,0.32,0.014),ink,base)
	for i in 9:
		box(Vector3(0,1.054-i*0.018,0.14),Vector3(0.009,0.005,0.003),"777672",base)
	for s in [-1,1]:
		var arm=ball(Vector3(0.214*s,0.939,0.033),Vector3(0.075,0.164,0.079),sleeve,base)
		arms.append(arm)
		arm.rotation.x=-0.42
		arm.rotation.z=0.21*s
		ball(Vector3(0.219*s,0.89,0.23),Vector3(0.066,0.065,0.152 if projected else 0.173),coat,base).rotation.y=-s*0.19
		ball(Vector3(0.194*s,0.863,0.422),Vector3(0.054,0.028,0.066),glove,base)
		ball(Vector3(0.194*s,0.868,0.392),Vector3(0.047,0.029,0.061),glove,base)
		box(Vector3(s*0.058,1.044,0.104),Vector3(0.067,0.126,0.044),sleeve,base).rotation.z=-s*0.65
		box(Vector3(s*0.059,1.044,0.13),Vector3(0.044,0.102,0.009),coat,base).rotation.z=-s*0.65
		box(Vector3(s*0.153,1.058,0.018),Vector3(0.104,0.014,0.099),sleeve,base).rotation.z=-s*0.20
		for j in 3:
			ball(Vector3(s*(0.208+0.006*j),0.885,0.295-0.023*j),Vector3(0.065,0.068,0.028),sleeve if j==0 else coat,base).rotation.y=0.16*s
		ball(Vector3(s*0.09,0.553,0.102),Vector3(0.085,0.081,0.204),sleeve,base)
		ball(Vector3(0.106*s,0.321,0.209),Vector3(0.073,0.296,0.08),sleeve,base)
		ball(Vector3(0.106*s,0.063,0.25),Vector3(0.076,0.058,0.13),DARK,base)
		for j in 4:
			var x=s*(0.161+0.022*j)
			var z=0.475-0.007*absf(j-1.1)
			var digit=ball(Vector3(x,0.85,z),Vector3(0.0114,0.014,0.045-0.006*absf(j-1.1)),glove,base)
			digit.rotation.y=-0.12*s
			ball(Vector3(x,0.864,z-0.006),Vector3(0.009,0.004,0.014),"29292b",base)
		ball(Vector3(s*0.144,0.853,0.42),Vector3(0.018,0.017,0.039),glove,base).rotation.y=-0.58*s
	if projected:
		var number={"iona":"01-W","mim":"02-S","sable":"03-T","vesper":"04-R"}[id]
		box(Vector3(0.093,0.97,0.123),Vector3(0.116,0.058,0.011),"b6ac98",base)
		words(Vector3(0.093,0.98,0.131),number,0.028,"161414",base)
		for j in 15:
			box(Vector3(0.047+j*0.0065,0.954,0.132),Vector3(0.0017+(j*7%4)*0.0008,0.012,0.002),ink,base)
		restraints(base)
	# Laundry and dirt stay mapped to sleeve UVs during reactions.
	for part_node in base.get_children():
		if not part_node is MeshInstance3D: continue
		for dye in [coat,sleeve]:
			if part_node.material_override==mat(dye): part_node.material_override=worn(dye,3)
	# Eyelids and pupils articulate independently under the sculpted fringe.
	ball(Vector3(0,0.019,-0.044),Vector3(0.184,0.211,0.177),hair,head)
	sculpt(ball(Vector3(0,0.005,0.002),Vector3(0.161,0.186,0.158),skin,head),"face" if projected else "human")
	ball(Vector3(0,0.128,0.032),Vector3(0.176,0.089,0.139),hair,head)
	fringe(head,id,hair,shine)
	ball(Vector3(0,-0.045,0.152),Vector3(0.006,0.015,0.007),skin,head).rotation.z=0.12
	ball(Vector3(0,-0.057,0.155),Vector3(0.005,0.002,0.002),"925854",head)
	ball(Vector3(0,-0.101,0.132),Vector3(0.019,0.0028,0.003),"b96c63",head)
	mouths.append(ball(Vector3(0,-0.092,0.139),Vector3(0.024,0.0027,0.003),ink,head))
	var damaged=group(Vector3.ZERO,head)
	fractures.append(damaged)
	damaged.visible=false
	for j in 10:
		var u=1 if j%2==0 else -1
		var y=0.126-j*0.027
		box(Vector3(0.137*u,y,0.226),Vector3(0.042+0.09*abs(sin(j*2.1)),0.005+j%3*0.004,0.003),accent+"ab",damaged)
		box(Vector3(0.178*u,y-0.009,0.227),Vector3(0.104,0.006,0.002),"+141836ac",damaged)
	for j in 5:
		var x=-0.085+0.004*sin(j*1.56)
		box(Vector3(x,-0.044-j*0.012,0.168),Vector3(0.009,0.009,0.003),accent,damaged)
	var speech=group(Vector3(-0.107,0.961,0.144),base)
	speech.visible=false
	speakers.append(speech)
	box(Vector3.ZERO,Vector3(0.015,0.006,0.004),"+dc4134",speech)
	for s in [-1,1]:
		mouth_edges.append(ball(Vector3(0,-0.092,0.138),Vector3(0.013,0.0027,0.003),ink,head))
		var eye=group(Vector3(s*0.065,-0.009,0.148),head)
		eye.scale.x=0.93
		eyes.append(eye)
		eye.rotation.y=s*0.32
		ball(Vector3.ZERO,Vector3(0.046,0.029,0.009),"e1d9cc",eye)
		var gaze=group(Vector3.ZERO,eye)
		gazes.append(gaze)
		ball(Vector3(0,0,0.009),Vector3(0.021,0.029,0.006),ink,gaze)
		ball(Vector3(0,-0.002,0.014),Vector3(0.018,0.024,0.003),iris,gaze)
		ball(Vector3(0,-0.011,0.017),Vector3(0.014,0.014,0.002),accent+"aa",gaze)
		ball(Vector3(0,0.003,0.019),Vector3(0.012,0.017,0.002),ink,gaze)
		ball(Vector3(-0.012,0.011,0.022),Vector3(0.004,0.005,0.002),"+ffffff",gaze)
		ball(Vector3(0.009,-0.010,0.022),Vector3(0.0028,0.0028,0.001),"+fefdea",gaze)
		ball(Vector3(-0.005,-0.019,0.021),Vector3(0.005,0.002,0.001),accent,gaze)
		var erased=group(Vector3.ZERO,eye)
		erased.visible=false
		negative_eyes.append(erased)
		ball(Vector3(0,0,0.026),Vector3(0.046,0.029,0.003),"+110d1b",erased)
		ball(Vector3(0,0,0.031),Vector3(0.0058,0.0068,0.003),"+ffffff",erased)
		loop(erased,Vector3(0,0,0.032),0.017,0.002,accent)
		ball(Vector3(s*0.003,0.023,0.018),Vector3(0.050,0.0056,0.006),ink,eye).rotation.z=s*0.09
		ball(Vector3(s*0.043,0.022,0.013),Vector3(0.017,0.004,0.005),ink,eye).rotation.z=s*0.42
		ball(Vector3(s*0.044,0.014,0.011),Vector3(0.011,0.003,0.004),ink,eye).rotation.z=s*0.22
		ball(Vector3(s*0.026,-0.022,0.008),Vector3(0.013,0.0015,0.004),"633532",eye).rotation.z=s*0.34
		var brow=ball(Vector3(s*0.064,0.035,0.149),Vector3(0.041,0.005,0.006),ink,head)
		brows.append(brow)
		brow.rotation.z=s*0.17
		if id in ["mim","vesper"]: brow.rotation.z=-s*0.31
		# Unhealed cuts beneath the eye. Vary their side and length per case.
		if projected and s==(-1 if id in ["mim","sable"] else 1):
			var scratch=group(Vector3(s*0.076,-0.059,0.13),head)
			scratch.rotation=Vector3(0.33,s*0.56,0.39*s)
			box(Vector3.ZERO,Vector3(0.004,0.049,0.003),"792929",scratch)
			for q in 3: box(Vector3(0,0.011*q-0.011,0.002),Vector3(0.012,0.0025,0.003),"53221e",scratch).rotation.z=-0.18
		if not projected:
			tube(Vector3(s*0.18,0,0),0.065,0.054,ink,head).rotation.z=PI/2
			tube(Vector3(s*0.209,0,0),0.038,0.005,STEEL,head).rotation.z=PI/2
	if projected:
		malware(id,base,head,hair,shine,accent)
		for s in [-1,1]:
			var mark=group(Vector3(s*0.327,1.269,0.104),base)
			beacons.append(mark)
			for j in [-1,1]:
				box(Vector3(0,j*0.014,0.012),Vector3(0.046,0.007,0.005),accent,mark).rotation.z=-0.73*s*j
	else:
		survivor(base,head,coat,sleeve)
		box(Vector3(-0.15,-0.074,0.127),Vector3(0.012,0.18,0.015),DARK,head).rotation.x=-0.68
		ball(Vector3(-0.15,-0.144,0.18),Vector3(0.018,0.022,0.02),ink,head)
		for s in [-1,1]:
			ball(Vector3(0.183*s,-0.021,0.078),Vector3(0.017,0.066,0.017),DARK,head)
			ball(Vector3(0.185*s,-0.021,0.093),Vector3(0.006,0.034,0.003),LIGHT,head)
			for k in 3:
				box(Vector3(0.171*s,1.055-0.010*k,0.071),Vector3(0.044,0.0045,0.011),"cfab64",base)
		# Faded diagonal scar and clipped comms lead.
		for j in range(2):
			ball(Vector3(0.103+j*0.010,-0.048,0.116-j*0.009),Vector3(0.002,0.015,0.004),"ac7259",head).rotation.z=-0.44
		strand(base,Vector3(-0.151,1.139,0.11),Vector3(-0.105,0.976,0.149),0.004,DARK)
		box(Vector3(-0.105,0.976,0.149),Vector3(0.048,0.069,0.023),DARK,base)
		for j in 4: box(Vector3(-0.105,0.96+j*0.011,0.164),Vector3(0.034,0.004,0.004),TRIM,base)
	# Keep facial details under the soft key. The harder overhead light should
	# cast contact shadows on the desk without eyelash shadows crossing cheeks.
	for geometry in head.find_children("*","MeshInstance3D",true,false):
		geometry.layers=2

func survivor(base,head,coat,sleeve):
	# Fatigues, headset and improvised first aid.
	var wrap=group(Vector3(-0.212,0.89,0.269),base)
	wrap.rotation.y=0.18
	for i in 5:
		var strip=tube(Vector3(0,0,i*0.017-0.026),0.066-i*i*0.00055,0.022,"b3a17c" if i%2 else "ccbb96",wrap)
		strip.rotation.x=PI/2+0.08*cos(5*i)
	ball(Vector3(0.006,0.063,0.013),Vector3(0.023,0.004,0.018),"61241d",wrap)
	ball(Vector3(0.012,0.061,0.027),Vector3(0.008,0.004,0.012),"8a3729",wrap)
	# The adhesive follows the curvature of her cheek, clear of the moving eyelid.
	var patch=group(Vector3(-0.076,-0.061,0.131),head)
	patch.rotation=Vector3(0.32,-0.55,0.19)
	box(Vector3.ZERO,Vector3(0.061,0.018,0.003),"d9bd99",patch)
	box(Vector3(0,0,0.002),Vector3(0.024,0.020,0.003),"e6d5ae",patch)
	ball(Vector3(-0.003,-0.002,0.004),Vector3(0.009,0.005,0.001),"913b2b",patch)
	ball(Vector3(0.004,-0.005,0.004),Vector3(0.004,0.003,0.001),"78221d",patch)
	# A sewn-up field uniform, crude enough to read in the wide shot.
	for j in 4:
		box(Vector3(0.081+0.008*j,1.018-0.011*j,0.146),Vector3(0.026,0.003,0.004),"ae926c",base).rotation.z=0.76

# Thread, lintel and lanyard segments between two local points.
func strand(host,a,b,r,c):
	var delta=b-a
	var piece=tube((a+b)*0.5,r,delta.length(),c,host)
	piece.quaternion=Quaternion(Vector3.UP,delta.normalized())
	return piece

func loop(host,p,r,thickness,c):
	var shape=TorusMesh.new()
	shape.inner_radius=r-thickness
	shape.outer_radius=r
	shape.rings=32
	shape.ring_segments=6
	var torus=part(shape,p,c,host)
	torus.rotation.x=PI/2
	return torus

# Each lock has a broad root, an arched cross section and an actual tapered
# tip. A thin reflected stripe runs along the ridgeline of the fringe.
func lock_of_hair(head,a,b,c,d,r,dye):
	var verts=PackedVector3Array()
	var normals=PackedVector3Array()
	var shades=PackedColorArray()
	var triangles=PackedInt32Array()
	for i in 13:
		var t=i/12.0
		var p=a.bezier_interpolate(b,c,d,t)
		var tangent=(a.bezier_interpolate(b,c,d,t+0.01)-p).normalized()
		var right=tangent.cross(Vector3.FORWARD).normalized()
		var width=r*(1.01-pow(t,3))*(0.62+0.45*sin(PI*t))
		for j in 7:
			var u=(j-3)/3.0
			verts.append(p+right*(u*width)+Vector3.BACK*(width*(1.0-u*u)*0.51))
			normals.append((Vector3(0,0.52-t,1)+right*u*0.88).normalized())
			var shine=0.23 if (i==5 or i==6) and j in [2,5] else 0.0
			var tone=0.59+0.38*(1.0-absf(u))+shine
			shades.append(Color(tone,tone,tone,1))
			if i>0 and j>0:
				var v=i*7+j
				triangles.append_array(PackedInt32Array([v-8,v-7,v,v-8,v,v-1]))
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=verts
	data[Mesh.ARRAY_NORMAL]=normals
	data[Mesh.ARRAY_COLOR]=shades
	data[Mesh.ARRAY_INDEX]=triangles
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	var lock=part(mesh,Vector3.ZERO,dye,head)
	lock.material_override.vertex_color_use_as_albedo=true
	lock.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED

func fringe(head,id,hair,shine):
	var sweep={"iona":0.066,"mim":-0.017,"sable":-0.112,"vesper":0.054,"dystenvia":-0.045}[id]
	ball(Vector3(-sweep*0.46,0.202,0.025),Vector3(0.076,0.046,0.078),hair,head)
	for k in range(-5,6):
		var x=k*0.031
		var start=x*0.51-sweep*0.40
		var tip=x+sweep*0.38
		var end_y=0.036+0.020*sin(k*3.9)-0.026*absf(k/5.0)
		if id=="sable":
			end_y=0.049+0.091*sin(k*0.43+0.66)
			tip-=0.046
		if id=="mim": end_y=0.052+0.014*cos(k*2.21)
		if id=="vesper": end_y=0.135-0.134*(1.0-absf(x)*3.0)
		var z=0.179-1.82*x*x
		var crown=0.244-x*x*1.95
		lock_of_hair(head,Vector3(start,crown,-0.029),Vector3(start+x*0.39,crown+0.017,z+0.006),Vector3(x-sweep*0.36,0.105,z+0.026),Vector3(tip,end_y,z+0.005),0.038 if k%3 else 0.029,shine if k%3==0 else hair)
	for s in [-1,1]:
		for i in 5:
			var length={"iona":0.19,"mim":0.125,"sable":0.068,"vesper":0.48,"dystenvia":0.095}[id]
			if id=="sable" and s<0: length=0.30
			if id=="dystenvia" and i>=2: continue
			var z=0.115-i*0.052
			var x=s*(0.15+0.009*i)
			lock_of_hair(head,Vector3(x*0.42,0.205,-0.02),Vector3(x*1.20,0.16,z),Vector3(x*0.91,-0.051,z),Vector3(x*(0.98+0.15*sin(i*1.9)), -length-0.038*sin(i*2.8+s),z+0.027),0.049,hair if i%3 else shine)

func restraints(base):
	# Two riveted guards are chained to the same desk anchor.
	tube(Vector3(0,1.097,0),0.086,0.055,"232527",base)
	tube(Vector3(0,1.117,0),0.088,0.005,"918c81",base)
	box(Vector3(0,1.096,0.084),Vector3(0.056,0.033,0.016),"4b4946",base)
	box(Vector3(0,1.096,0.097),Vector3(0.029,0.006,0.004),"+a72521",base)
	for s in [-1,1]:
		for i in 3:
			tube(Vector3(s*0.202,0.89,0.333+0.025*i),0.059 if i!=1 else 0.057,0.013 if i!=1 else 0.044,"8e8880" if i!=1 else "393835",base).rotation.x=PI/2
		tube(Vector3(s*0.201,0.877,0.385),0.042,0.042,"41454a",base).rotation.x=PI/2
		for offset in [-1,1]:
			ball(Vector3(s*0.202+offset*0.032,0.919,0.389),Vector3(0.005,0.005,0.003),"a39e92",base)
		box(Vector3(s*0.151,0.89,0.356),Vector3(0.036,0.045,0.045),"56555a",base)
		ball(Vector3(s*0.151,0.904,0.378),Vector3(0.007,0.007,0.005),"c4bfb4",base)
		for i in 7:
			var link=loop(base,Vector3(s*(0.132-i*0.020),0.888-0.015*sin(i*0.46),0.362+0.005*i),0.014,0.0039,"908a84")
			link.scale.x=1.34
			link.rotation.x=0.29 if i%2 else 1.53
			link.rotation.y=s*0.22
	tube(Vector3(0,0.853,0.395),0.034,0.038,"5b5a59",base)
	loop(base,Vector3(0,0.882,0.395),0.021,0.006,"8f8b83")

func malware(id,base,head,hair,shine,accent):
	match id:
		"iona":
			# A replicating worm fans out through segmented jack leads.
			for s in [-1,1]:
				for j in 2:
					var lead=group(Vector3(s*0.16,0.007,-0.046-j*0.052),head)
					leads.append(lead)
					var prev=Vector3.ZERO
					for i in range(1,17):
						var t=i/16.0
						var next=Vector3(s*(0.038*j+0.084*sin(t*PI)+0.028*sin(t*6.7+s)), -t*(0.405-0.11*j), t*0.178+0.019*cos(i*0.3))
						strand(lead,prev,next,0.021-0.012*t,"3e3531" if i%2 else ("b3643e" if i%4==0 else "918174"))
						prev=next
					box(prev,Vector3(0.026,0.041,0.021),"2d2d2a",lead)
					box(prev+Vector3(0,-0.02,0.012),Vector3(0.019,0.012,0.008),accent,lead)
				tube(Vector3(s*0.16,0.016,0),0.052,0.057,"312e2c",head).rotation.z=PI/2
			for i in 3:
				box(Vector3(-0.128+i*0.012,0.082+i*0.012,0.172),Vector3(0.035,0.006,0.007),"c68e6a",head).rotation.z=0.56
		"mim":
			# A camera obscures one eye. A pair of severed signal aerials rises
			# from her opposite ear.
			var lens=group(Vector3(-0.071,-0.006,0.188),head)
			lens.rotation.y=-0.16
			for i in 3:
				tube(Vector3(0,0,i*0.015),0.063-i*0.009,0.017,["24292b","777c78","0d1414"][i],lens).rotation.x=PI/2
			loop(lens,Vector3(0,0,0.043),0.031,0.0025,accent)
			ball(Vector3(0.005,0.012,0.044),Vector3(0.008,0.005,0.004),"+b8ded5",lens)
			ball(Vector3(-0.048,0.045,0.032),Vector3(0.005,0.005,0.004),"+f03528",lens)
			strand(head,Vector3(-0.108,-0.004,0.168),Vector3(-0.166,0.001,0),0.019,STEEL)
			box(Vector3(0.178,0.017,0.041),Vector3(0.062,0.142,0.082),DARK,head)
			for i in 2:
				var tip=Vector3(0.224+0.053*i,0.225-0.059*i,0.034)
				strand(head,Vector3(0.177,0.058,0.031),tip,0.004,"857e77")
				ball(tip,Vector3(0.006,0.006,0.006),"9c9891",head)
			for i in 4: box(Vector3(0.181,0.048-i*0.023,0.086),Vector3(0.035,0.009,0.003),STEEL,head)
		"sable":
			# The Trojan hides her profile under a cracked ceramic half-mask.
			var mask=group(Vector3(0.135,-0.01,0.105),head)
			mask.rotation=Vector3(-0.12,0.86,-0.17)
			ball(Vector3(0.021,0.012,0),Vector3(0.103,0.161,0.039),"bdb1a1",mask)
			ball(Vector3(0.010,0.012,0.038),Vector3(0.062,0.021,0.009),"211c1f",mask).rotation.z=0.18
			ball(Vector3(0.011,0.013,0.047),Vector3(0.023,0.003,0.002),accent,mask).rotation.z=0.18
			var prev=Vector3(0.048,0.159,0.02)
			for point in [Vector3(0,0.087,0.037),Vector3(0.02,0.068,0.043),Vector3(-0.019,0.03,0.042)]:
				strand(mask,prev,point,0.003,DARK)
				prev=point
			for i in 5: box(Vector3(-0.022+i*0.018,-0.063,0.038),Vector3(0.008,0.042,0.008),"342c2a",mask)
			ball(Vector3(-0.107,0.175,-0.11),Vector3(0.119,0.107,0.13),hair,head)
			for j in 4:
				lock_of_hair(head,Vector3(-0.097,0.198,-0.118),Vector3(-0.301,0.291,-0.172),Vector3(-0.22,0.029,-0.179),Vector3(-0.295-0.023*j,-0.047*j,-0.112),0.045,shine if j%2 else hair)
		"vesper":
			# Each suspended evidence tag represents an encrypted record.
			for s in [-1,1]:
				for i in 4:
					var key=group(Vector3(s*(0.151+0.026*i),0.07-0.017*i,0.051-0.031*i),head)
					latches.append(key)
					var length=0.232+0.102*sin(i*1.52+s)
					strand(key,Vector3.ZERO,Vector3(0,-length,0.032),0.0035,"7d7d7d")
					box(Vector3(0,-length,0.032),Vector3(0.026,0.077,0.016),DARK,key)
					for j in 3:
						box(Vector3(0,-length+0.016-j*0.012,0.043),Vector3(0.016,0.003,0.003),accent if (i+j)%4==0 else "a69c8e",key)
				strand(head,Vector3(s*0.159,0.134,0.135),Vector3(s*0.238,0.001,-0.056),0.011,"303035")
			loop(base,Vector3(0,1.051,0.146),0.027,0.009,TRIM)
			box(Vector3(0,1.013,0.152),Vector3(0.077,0.065,0.029),"827462",base)
			ball(Vector3(0,1.017,0.168),Vector3(0.009,0.009,0.002),"211c1c",base)
			box(Vector3(0,1.006,0.168),Vector3(0.009,0.016,0.002),"211c1c",base)

#endregion

#region Shelter architecture and desk equipment
func batch_boxwork():
	# Static only. The animated controls, cast, arrows, weather and layered
	# transparencies remain separate so they can still move and sort.
	var zones=[{},{},{},{}]
	for n in find_children("*","MeshInstance3D",true,false):
		if not n.mesh is BoxMesh or n==tape_lamp: continue
		var m=n.material_override
		if m is StandardMaterial3D and m.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED: continue
		var p=n.global_position
		var zone=0 if p.z< -2.35 else (1 if p.z< -1.0 else (2 if p.z<1.65 and absf(p.x)<1.4 else 3))
		zones[zone].get_or_add(m,[]).append(n)
	var cube=BoxMesh.new()
	for zone in zones:
		for material in zone:
			var pieces=zone[material]
			if pieces.size()<4: continue
			var blocks_mesh=MultiMesh.new()
			blocks_mesh.transform_format=MultiMesh.TRANSFORM_3D
			blocks_mesh.mesh=cube
			blocks_mesh.instance_count=pieces.size()
			for i in pieces.size():
				var n=pieces[i]
				var xf=global_transform.affine_inverse()*n.global_transform
				blocks_mesh.set_instance_transform(i,xf.scaled_local(n.mesh.size))
				n.free()
			var batch=MultiMeshInstance3D.new()
			batch.multimesh=blocks_mesh
			batch.material_override=material
			add_child(batch)

func chamber():
	# Poured concrete shell. The only light behind the suspect is the camera's
	# status LED. The wall opposite has a flush steel door with a check slot.
	box(Vector3(0,3.02,1),Vector3(5.5,0.1,6.1),DARK)
	box(Vector3(0,-0.04,1),Vector3(5.50,0.079,6.12),"494d52")
	for s in [-1,1]:
		for j in 6:
			box(Vector3(2.68*s,1.5,j-1.52),Vector3(0.10,3,0.993),"565a60" if j%2 else "525457")
			box(Vector3(2.616*s,0.50,j-1.52),Vector3(0.036,0.96,0.995),"34373b")
		for h in [0.076,0.99,2.76]:
			box(Vector3(2.585*s,h,1),Vector3(0.052,0.065,6),DARK)
		for h in [2.43,2.51]:
			tube(Vector3(s*2.55,h,1),0.022,5.98,STEEL).rotation.x=PI/2
			for j in 6:
				tube(Vector3(s*2.55,h,j-1.5),0.029,0.046,DARK).rotation.x=PI/2
		for j in 4:
			box(Vector3(s*1.55,2.92,-1.41+j*1.55),Vector3(2.1,0.11,0.13),STEEL)
		for z in [-0.90,2.90]:
			var vent=group(Vector3(2.576*s,1.77,z))
			vent.rotation.y=-s*PI/2
			box(Vector3.ZERO,Vector3(0.69,0.45,0.058),DARK,vent)
			for j in 9:
				box(Vector3(0,-0.17+j*0.042,0.036),Vector3(0.613,0.020,0.032),STEEL,vent).rotation.x=0.47
	box(Vector3(0,1.48,4),Vector3(5.38,3,0.10),"525457")
	var door=group(Vector3(0,0,3.93))
	door.rotation.y=PI
	box(Vector3(0,1.185,0),Vector3(1.32,2.37,0.12),DARK,door)
	box(Vector3(0,1.15,0.078),Vector3(1.183,2.27,0.036),"34373b",door)
	for h in [0.31,0.86,1.96]:
		box(Vector3(-0.58,h,0.115),Vector3(0.18,0.087,0.032),STEEL,door)
	box(Vector3(0,1.61,0.127),Vector3(0.447,0.184,0.082),STEEL,door)
	box(Vector3(0,1.61,0.171),Vector3(0.36,0.112,0.007),"08090b",door)
	for j in 5: box(Vector3(-0.139+j*0.068,1.61,0.18),Vector3(0.011,0.116,0.016),TRIM,door)
	box(Vector3(0.48,1.11,0.126),Vector3(0.11,0.28,0.052),STEEL,door)
	box(Vector3(0.401,1.12,0.19),Vector3(0.199,0.027,0.076),TRIM,door)
	words(Vector3(0,1.237,0.114),"04",0.178,"888985",door)
	box(Vector3(0,2.492,0.12),Vector3(0.49,0.115,0.102),DARK,door)
	box(Vector3(0,2.492,0.178),Vector3(0.4,0.051,0.032),"+a1211c",door)
	# A deep window frame sits proud of the acoustic panels. The glass
	# shader reflects only a dim overhead tube. It never shows a second actor.
	box(Vector3(0,1.49,-2.0),Vector3(5.42,3.0,0.15),"525457")
	for i in 8:
		var x=(i-3.5)*0.634
		box(Vector3(x,1.61,-1.906),Vector3(0.622,2.39,0.074),"3a3e41")
		for y in [0.53,2.67]:
			tube(Vector3(x,y,-1.854),0.017,0.02,TRIM).rotation.x=PI/2
	for h in [0.16,0.774,2.096]:
		box(Vector3(0,h,-1.84),Vector3(5.36,0.064,0.082),DARK)
	box(Vector3(0,1.435,-1.824),Vector3(3.254,1.358,0.135),DARK)
	var glass=ShaderMaterial.new()
	glass.shader=preload("res://room/silvered.gdshader")
	glass.set_shader_parameter("wear",WEAR)
	box(Vector3(0,1.435,-1.746),Vector3(3.08,1.21,0.024),"+060709").material_override=glass
	for s in [-1,1]:
		box(Vector3(s*1.564,1.435,-1.711),Vector3(0.037,1.284,0.081),STEEL)
		box(Vector3(0,1.435+s*0.628,-1.711),Vector3(3.16,0.04,0.078),STEEL)
		box(Vector3(s*1.724,1.427,-1.833),Vector3(0.091,1.308,0.061),DARK)
		for i in 11:
			box(Vector3(s*1.819,1.436+(i-5)*0.061,-1.792),Vector3(0.294,0.02,0.06),DARK)
	# Wall-mounted security camera, angled toward the chair.
	var recorder=group(Vector3(-1.66,1.814,-1.63))
	recorder.rotation=Vector3(0.26,0.72,0)
	box(Vector3(0,0,-0.1),Vector3(0.051,0.066,0.274),STEEL,recorder)
	box(Vector3.ZERO,Vector3(0.18,0.141,0.281),TRIM,recorder)
	tube(Vector3(0,0,0.149),0.054,0.084,DARK,recorder).rotation.x=PI/2
	tube(Vector3(0,0,0.195),0.043,0.011,"09090b",recorder).rotation.x=PI/2
	ball(Vector3(0.063,0.041,0.153),Vector3(0.009,0.009,0.008),"+c52923",recorder)
	# Only one lamp casts shadows. Separate soft fill on layer two prevents
	# pupil and eyelid geometry from casting spurious shadows on the face.
	for x in [-0.481,0.481]: tube(Vector3(x,2.659,0.114),0.006,0.696,STEEL)
	box(Vector3(0,2.329,0.114),Vector3(1.38,0.094,0.328),STEEL)
	box(Vector3(0,2.266,0.114),Vector3(1.437,0.062,0.389),DARK)
	for j in [-1,1]:
		tube(Vector3(0,2.239,0.114+j*0.068),0.025,1.298,"+dcdeda").rotation.z=PI/2
	var inspection=SpotLight3D.new()
	add_child(inspection)
	inspection.position=Vector3(0.052,2.224,0.159)
	inspection.rotation_degrees=Vector3(-88,0,0)
	inspection.light_color=Color("e8eeef")
	inspection.light_cull_mask=1
	inspection.light_energy=1.32
	inspection.spot_range=2.78
	inspection.spot_angle=27
	inspection.spot_angle_attenuation=0.15
	inspection.shadow_enabled=true
	inspection.shadow_bias=0.025
	inspection.shadow_normal_bias=0.72
	inspection.shadow_opacity=0.95
	var key=lamp(Vector3(-0.221,1.831,0.142),"f2eee6",0.61,1.23)
	key.light_cull_mask=2
	var fill=lamp(Vector3(0.28,1.25,0.57),"becad6",0.209,1.34)
	fill.light_cull_mask=2
	var rim=lamp(Vector3(0.129,1.65,-0.681),"b7c9d7",0.55,1.82)
	rim.light_cull_mask=2
	guide_light=lamp(Vector3(0.79,1.62,-0.07),"d6dbe1",0.182,1.02)
	lamp(Vector3(0,2.374,3.479),"9c201c",0.72,1.52)
	lamp(Vector3(-1.83,1.93,1.06),"c5c9d2",0.19,1.82)
	lamp(Vector3(-0.198,1.783,0.958),"9cacc1",0.099,2.35)

func speaker_box():
	intercom=group(TARGETS.dystenvia)
	intercom.rotation.y=0.44
	tube(Vector3(0,-0.666,0),0.019,1.143,STEEL,intercom)
	tube(Vector3(0,-1.238,0),0.107,0.031,DARK,intercom)
	box(Vector3.ZERO,Vector3(0.256,0.245,0.134),DARK,intercom)
	box(Vector3(0,0,0.071),Vector3(0.23,0.221,0.017),STEEL,intercom)
	for i in 8:
		box(Vector3(0,0.07-i*0.016,0.083),Vector3(0.173,0.009,0.008),"101013",intercom)
	words(Vector3(-0.021,-0.079,0.084),"INTERCOM",0.024,"a3a8a7",intercom)
	ball(Vector3(0.081,-0.077,0.085),Vector3(0.01,0.01,0.006),"+761d1a",intercom)
	intercom_led=ball(Vector3(0.081,-0.077,0.089),Vector3(0.013,0.013,0.003),"+ff4338",intercom)
	for x in [-0.105,0.105]:
		for y in [-0.10,0.10]:
			ball(Vector3(x,y,0.082),Vector3(0.005,0.005,0.004),DARK,intercom)

const SLOT_SPACING=0.298
const SLOT_SIZE=Vector2(0.215,0.342)
const LANES=["A","B","C","D"]
const ROW_GAP=0.39
var board_lights=[]

static func card_slot(i:int)->Vector3:
	return Vector3((i-1.5)*SLOT_SPACING,0.858,0.861)

func table():
	# Four lanes. The twelve indicators on the far side mirror the witness meter.
	box(Vector3(0,0.839,0.666),Vector3(1.20,0.006,0.819),"262524")
	box(Vector3(0,0.845,0.666),Vector3(1.18,0.004,0.009),"9b7952")
	for i in LANES.size():
		var pad=card_slot(i)
		for row in 2:
			var p=pad-Vector3(0,0,row*ROW_GAP)
			box(p-Vector3(0,0.012,0),Vector3(SLOT_SIZE.x+0.014,0.008,SLOT_SIZE.y+0.014),"988569" if row==0 else "626969")
			box(p-Vector3(0,0.006,0),Vector3(SLOT_SIZE.x,0.005,SLOT_SIZE.y),DARK if row==0 else "191e23")
		words(pad,LANES[i],0.06,"c1ac89").rotation.x=-PI/2
		var seal=pad-Vector3(0,0,ROW_GAP)
		for side in [-1,1]:
			for end in [-1,1]:
				box(seal+Vector3(0.039*side,0,0.025*end),Vector3(0.096,0.003,0.006),"b49c74").rotation.y=side*end*0.57
		tube(seal,0.024,0.005,"b49c74")
		tube(seal+Vector3(0,0.003,0),0.011,0.006,"121314")
		for j in 3:
			box(seal+Vector3((j-1)*0.053,0,0.128),Vector3(0.043,0.003,0.012),"55545a")

func equipment():
	# Terminals, physical recorder and steel workstation
	box(Vector3(0,0.765,0.56),Vector3(2.17,0.125,1.21),DARK)
	box(Vector3(0,0.828,0.56),Vector3(2.14,0.015,1.18),STEEL)
	box(Vector3(0,0.78,1.165),Vector3(2.09,0.045,0.012),TRIM)
	for s in [-1,1]:
		for z in [0.065,1.033]:
			box(Vector3(s*0.882,0.36,z),Vector3(0.104,0.724,0.104),DARK)
			box(Vector3(s*0.882,0.013,z),Vector3(0.183,0.023,0.183),STEEL)
		box(Vector3(s*0.882,0.21,0.55),Vector3(0.06,0.082,1.044),STEEL)
		for z in [0.052,0.617,1.053]:
			tube(Vector3(s*1.01,0.834,z),0.02,0.012,DARK)
	table()
	for p in [Vector3(0,0,1.42),Vector3(0,0,-0.235)]:
		var chair=group(p)
		if p.z>0: chair.rotation.y=PI
		tube(Vector3(0,0.26,0),0.059,0.52,STEEL,chair)
		tube(Vector3(0,0.017,0),0.207,0.031,DARK,chair)
		box(Vector3(0,0.514,0),Vector3(0.482,0.068,0.436),DARK,chair)
		box(Vector3(0,0.875,-0.188),Vector3(0.474,0.29,0.044),DARK,chair)
		for x in [-0.193,0.193]:
			tube(Vector3(x,0.746,-0.194),0.014,0.561,TRIM,chair)
			for z in [-0.122,0.122]:
				tube(Vector3(x*0.57,0.03,z),0.012,0.025,STEEL,chair)
	# Cassette recorder with two contrasting magnetic reels.
	var deck=group(Vector3(0.91,0.981,0.133))
	deck.rotation.x=-0.32
	deck.rotation.y=-0.15
	box(Vector3.ZERO,Vector3(0.394,0.30,0.144),DARK,deck)
	box(Vector3(0,0,0.073),Vector3(0.373,0.277,0.013),TRIM,deck)
	for x in [-0.085,0.085]:
		tube(Vector3(x,0.042,0.093),0.077,0.024,DARK,deck).rotation.x=PI/2
		tube(Vector3(x,0.042,0.112),0.065,0.011,"a1aa9f",deck).rotation.x=PI/2
		var spool=group(Vector3(x,0.042,0.121),deck)
		reels.append(spool)
		for j in 3:
			var a=j*TAU/3
			tube(Vector3(0.039*sin(a),0.039*cos(a),0),0.017,0.009,DARK,spool).rotation.x=PI/2
		tube(Vector3.ZERO,0.009,0.013,TRIM,spool).rotation.x=PI/2
	tape_lamp=box(Vector3(-0.124,-0.078,0.119),Vector3(0.027,0.044,0.005),FROST,deck)
	tape_lamp.visible=false
	for i in 6: box(Vector3(-0.124+i*0.049,-0.078,0.098),Vector3(0.038,0.062,0.038),[DARK,DARK,"8e3626",LIGHT,DARK,DARK][i],deck)
	# Filing cabinet and offset data rack.
	box(Vector3(-2.07,0.74,0.67),Vector3(0.58,1.48,0.68),DARK)
	for i in 4:
		var y=0.225+i*0.343
		box(Vector3(-1.78,y,0.67),Vector3(0.055,0.314,0.625),STEEL)
		box(Vector3(-1.745,y+0.052,0.67),Vector3(0.023,0.092,0.283),"ddc3a1")
		box(Vector3(-1.70,y-0.064,0.67),Vector3(0.099,0.038,0.214),DARK)
	words(Vector3(-2.07,1.246,1.019),"MANIFEST",0.084,"968f84")
	for j in 4:
		box(Vector3(-2.070,0.22+0.042*j,1.016),Vector3(0.435,0.023,0.009),STEEL)
	for j in 4:
		box(Vector3(-2.06,1.496+j*0.018,0.672),Vector3(0.35,0.017,0.46),"b89d75" if j%2 else "cfc3a4").rotation.y=j*0.05
	words(Vector3(-1.715,1.304,0.67),"MANIFEST",0.048,"262f31").rotation.y=PI/2
	box(Vector3(-2.18,1.076,-1.02),Vector3(0.69,2.15,0.62),DARK)
	for i in 12:
		var y=0.26+i*0.154
		box(Vector3(-2.18,y,-0.706),Vector3(0.605,0.133,0.053),STEEL)
		for j in 3: box(Vector3(-2.34+j*0.058,y,-0.672),Vector3(0.029,0.032,0.014),[LIGHT,FROST,DARK,DARK][(i*3+j)%4])
	# Desk printer with feed slot, amber status lamps and incident number.
	box(Vector3(-0.823,0.932,0.16),Vector3(0.382,0.199,0.295),DARK)
	box(Vector3(-0.823,0.96,0.31),Vector3(0.314,0.046,0.021),"0a1313")
	var paper=group(Vector3(-0.823,0.937,0.392))
	paper.rotation.x=0.267
	box(Vector3.ZERO,Vector3(0.24,0.007,0.214),"e3dcc3",paper)
	for j in 7:
		box(Vector3(-0.012,0.004,-0.059+j*0.02),Vector3(0.176-0.016*(j%3),0.002,0.004),STEEL,paper)
	for j in 3: box(Vector3(-0.717+j*0.028,1.006,0.311),Vector3(0.02,0.012,0.006),LIGHT)


#endregion
