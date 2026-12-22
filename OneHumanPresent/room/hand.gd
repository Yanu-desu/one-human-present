extends Node3D
## One mesh per card. Hold the hand relative to the lens, then move the
## chosen mesh into the same world space as the play lanes on the desk.
const Face=preload("res://ui/card_face.gd")
const Titles=preload("res://ui/card_titles.gd")
const Room=preload("res://room/room.gd")
const CARD_WIDTH=0.18
const ASPECT=float(Face.SIZE.y)/Face.SIZE.x
const FLIGHT=0.38
var game
var cards=[]
var prints=[]
var layout=[]
var areas=[]
var print_key=[]
var elapsed=0.0
var flight_start:Transform3D
var flying=false

# Each card has a private 2D viewport whose texture is printed on a 3D quad.
func _ready():
	process_priority=1 # Follow the camera after the room finishes its shot update.
	visible=false
	var title_font=SystemFont.new()
	title_font.font_names=PackedStringArray(["Impact","Bahnschrift Condensed","Arial"])
	for i in 3:
		var page=SubViewport.new()
		page.size=Face.SIZE
		page.disable_3d=true
		page.transparent_bg=true
		page.render_target_update_mode=SubViewport.UPDATE_DISABLED
		add_child(page)
		var image=Face.new()
		image.slot=i
		image.header=title_font
		image.body=game.hud.heavy
		page.add_child(image)
		prints.append(image)
		var ink=StandardMaterial3D.new()
		ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		ink.albedo_texture=page.get_texture()
		ink.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		ink.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR
		var card=MeshInstance3D.new()
		card.mesh=QuadMesh.new()
		card.mesh.size=Vector2(CARD_WIDTH,CARD_WIDTH*ASPECT)
		card.material_override=ink
		card.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(card)
		cards.append(card)
		layout.append(Vector4.ZERO)
		areas.append(PackedVector2Array())

# Reprint only when the deal, status stamps or text size changes.
func refresh(d):
	var key=[d.who,d.incident,d.order,d.blocked,d.copy_slot,game.options.large_text]
	if d.has("duel"):
		var b=d.duel
		key.append_array([b.hand.duplicate(),b.fake,b.locks.duplicate(),b.disabled,b.force,d.result])
	if key==print_key: return
	print_key=key
	var incident=game.file.incident()
	for i in 3:
		var image=prints[i]
		image.face=Titles.FACES[d.who][d.incident][d.order[i]]
		image.original=d.who=="iona" and d.incident==0
		image.label=incident.cards[d.order[i]][0]
		image.large=game.options.large_text
		image.blocked=d.blocked==i
		image.face_down=false
		image.duel_id=""
		if d.has("duel"):
			var b=d.duel
			var id=b.hand[i]
			var replay=d.phase=="result" and d.result.pick==i
			if replay:
				id=d.result.card
				image.face_down=d.result.lane==2
			var duel=game.file.Rules.Duel
			image.duel_id=id
			image.label=Face.Deck.CARDS[id][1]
			image.forged=d.result.get("forged",false) if replay else i==b.fake
			image.back=Face.Deck.OPEN_EYE if d.number%2==0 else Face.Deck.CLOSED_EYE
			image.blocked=not replay and not duel.available(d,i)
		image.copied=d.copy_slot==i
		image.queue_redraw()
		image.get_parent().render_target_update_mode=SubViewport.UPDATE_ONCE

# Capture the selected card's pose before animating it into the desk tray.
func place(i:int):
	elapsed=0.0
	flight_start=cards[i].transform
	flying=visible and not game.reduced

# Follow the camera while holding cards and update the clickable outlines for the HUD.
func _process(delta):
	if game.mode!="desk":
		if visible:
			for lamp in game.room.board_lights: lamp.visible=false
		visible=false
		flying=false
		return
	var d=game.file.data
	var result=d.phase=="result"
	var count=d.result.enemy if result else d.enemy
	for j in game.room.board_lights.size(): game.room.board_lights[j].visible=j<count
	var selecting=game.chosen>=0
	if not result: flying=false
	if not flying or (result and d.has("duel") and d.result.lane==2): refresh(d)
	var shot="board" if selecting or result else "hand"
	if result and (not flying or elapsed>0.82): shot="played"
	game.room.set_shot(shot)
	if not game.options.cinema and game.room.shot_elapsed<game.room.shot_duration:
		game.room._finish_shot()
	var snap=game.reduced or not visible
	visible=true
	for i in 3:
		var card=cards[i]
		if result and i==d.result.pick:
			card.visible=true
			# Older results have no lane, so fall back to the selected card's slot.
			var lane=d.result.get("lane",i)
			if lane not in [0,1,2,3]: lane=i
			var landing=Transform3D(Basis(Vector3.RIGHT,-PI/2),Room.card_slot(lane))
			var t=1.0 if snap or not flying else clampf(elapsed/FLIGHT,0,1)
			card.transform=flight_start.interpolate_with(landing,smoothstep(0,1,t))
			card.position.y+=0.075*sin(PI*t)
			card.material_override.albedo_color=Color.WHITE.lerp(Color("e8d9c0"),t)
			continue
		card.visible=not result or (flying and elapsed<FLIGHT)
		if not card.visible: continue
		var hot=game.hud.hover=="pick"+str(i) and not result
		var chosen=game.chosen==i
		var pose=hand_pose(i,selecting,chosen,hot)
		if not result:
			layout[i]=pose if snap else layout[i].lerp(pose,1.0-exp(-18.0*delta))
		pose=layout[i]
		if result: pose.y+=smoothstep(0.0,FLIGHT,elapsed)*540
		hold(i,pose,hot,chosen)
		var light=Color.WHITE if hot else (Color("fff1cc") if chosen else Color("bd9c76"))
		var ink=card.material_override
		ink.albedo_color=light if snap else ink.albedo_color.lerp(light,1.0-exp(-18.0*delta))
	if flying: elapsed+=delta

# Screen-space grip in 1280 x 720 design units, independent of resolution.
func hand_pose(i:int,selecting:bool,chosen:bool,hot:bool)->Vector4:
	var side=i-1
	var width=210.0 if game.options.large_text else 196.0
	# In placement view keep the raised card clear of the live lane targets.
	if selecting: width=130.0
	var x=640+side*(width-27)
	# Only the name and top of each print sit above the bottom of the frame.
	# The hovered card slides up just until its action clears the lower edge.
	if hot: return Vector4(x+side*14,729-width*ASPECT/2,width,0)
	var top=524+abs(side)*27
	if selecting: top+=59 if not chosen else 11
	return Vector4(x,top+width*ASPECT/2,width,side*0.15)

func hold(i:int,pose:Vector4,hot:bool,chosen:bool):
	var cam=game.room.cam
	# Separate the overlapping sheets in depth. The hovered one always wins.
	var depth=0.22 if hot else (0.23 if chosen else 0.26-0.008*i)
	var unit=depth*tan(deg_to_rad(cam.fov)*0.5)/360.0
	var center=Vector2(pose.x,pose.y)
	var scale_factor=unit*pose.z/CARD_WIDTH
	var offset=Vector3((pose.x-640)*unit,(360-pose.y)*unit,-depth)
	cards[i].transform=cam.transform*Transform3D(Basis(Vector3.BACK,-pose.w).scaled(Vector3.ONE*scale_factor),offset)
	var points=PackedVector2Array()
	for corner in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		points.append(center+(corner*Vector2(pose.z,pose.z*ASPECT)*0.5).rotated(pose.w))
	areas[i]=points

# Project the tray into screen coordinates for the HUD.
func slot_polygon(i:int)->PackedVector2Array:
	var points=PackedVector2Array()
	for corner in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:
		var edge=corner*Room.SLOT_SIZE*0.5
		points.append(game.room.cam.unproject_position(Room.card_slot(i)+Vector3(edge.x,0,edge.y)))
	return points
