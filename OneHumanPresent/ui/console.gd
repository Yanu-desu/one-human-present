extends Control

const Story=preload("res://story/story.gd")
const InkDeck=preload("res://ui/ink_deck.gd")
const Duel=preload("res://rules/duel.gd")
const Rules=preload("res://rules/defense.gd")
const Incidents=preload("res://rules/incidents.gd")
const PAPER=Color("f5f1e5")
const GOLD=Color("f1b761")
const MINT=Color("9ad0be")
const MUTED=Color("b6bab8")
const ALERT=Color("ff8070")
const INK=Color("0c0e0e")
const PANEL=Color("101314f7")
const LINE=Color("4e5453")
const BLOOD=Color("a73328")
const TINT={"iona":Color("b5d8d1"),"mim":Color("c0daff"),"sable":Color("ff9994"),"vesper":Color("dbb9ff")}
const FINAL={"certify":"Certify","erase":"Erase","amend":"Amend"}
const WITNESSES=["iona","mim","sable","vesper"]
const ENDTEXT={"certify":"The approved count","erase":"A blank register","amend":"Two human beings"}
var who="iona"
var ordinal="01"
var tint=MINT

var g
var hover=""
var key_focus=""
var targets={}
var card_shapes={}
var body=SystemFont.new()
var mono=SystemFont.new()
var heavy=SystemFont.new()
var headline=SystemFont.new()
var left_fade=GradientTexture2D.new()
var top_fade=GradientTexture2D.new()
var bottom_fade=GradientTexture2D.new()
var patina=NoiseTexture2D.new()

#region Prepare the HUD and handle navigation
func _ready():
	mouse_filter=Control.MOUSE_FILTER_STOP
	var grit=FastNoiseLite.new()
	grit.frequency=0.38
	grit.fractal_octaves=3
	patina.width=512
	patina.height=512
	patina.noise=grit
	body.font_names=PackedStringArray(["Segoe UI","Arial"])
	mono.font_names=PackedStringArray(["Consolas","Courier New"])
	heavy.font_names=PackedStringArray(["Segoe UI","Arial"])
	heavy.font_weight=700
	headline.font_names=PackedStringArray(["Bahnschrift Condensed","Impact","Arial"])
	headline.font_weight=700
	for f in [left_fade,top_fade]:
		f.gradient=Gradient.new()
		f.gradient.colors=PackedColorArray([Color("060709ff"),Color("060709df"),Color("06070900")])
		f.gradient.offsets=PackedFloat32Array([0.0,0.48,1.0])
		f.fill_to=Vector2.RIGHT if f==left_fade else Vector2.DOWN
	bottom_fade.gradient=Gradient.new()
	bottom_fade.gradient.colors=PackedColorArray([Color("02050600"),Color("040607b8"),Color("050708f8")])
	bottom_fade.gradient.offsets=PackedFloat32Array([0.0,0.25,1.0])
	bottom_fade.fill_to=Vector2.DOWN

# Check the card outline so an empty corner of a tilted card does not count as a hit.
func point(p):
	key_focus=""
	var previous=hover
	hover=""
	for key in targets:
		if targets[key].has_point(p) and (not card_shapes.has(key) or Geometry2D.is_point_in_polygon(p,card_shapes[key])):
			hover=key
			# Resolve overlapping edges in the same order as the hand's mesh depth.
			if key.begins_with("pick") and key==previous: break
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if hover!="" else Control.CURSOR_ARROW

func navigate(key):
	if targets.is_empty(): return
	var ids=targets.keys()
	var step=1 if key in [KEY_DOWN,KEY_RIGHT] else -1
	var current=ids.find(key_focus)
	var next=(current+step+ids.size())%ids.size() if current>=0 else (0 if step>0 else ids.size()-1)
	key_focus=ids[next]
	hover=key_focus

#endregion

#region Shared drawing and button helpers
func box(x,y,w,h,c,b=null):
	var r=Rect2(x,y,w,h)
	draw_rect(r,c)
	if b!=null: draw_rect(r,b,false,1)

func line(x,y,x2,y2,c=LINE,width=1):
	draw_line(Vector2(x,y),Vector2(x2,y2),c,width,true)

func txt(s,x,y,size=18,c=PAPER,font=null,w=-1,align=HORIZONTAL_ALIGNMENT_LEFT):
	if not font: font=body
	while w>0 and size>11 and font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>w: size-=1
	draw_string(font,Vector2(x,y+font.get_ascent(size)),s,align,w,size,c)

func center(t,x,y,w,size=18,c=PAPER,f=null):
	txt(t,x,y,size,c,f,w,HORIZONTAL_ALIGNMENT_CENTER)

func paragraph(t,x,y,w,size=22,c=PAPER):
	draw_multiline_string(body,Vector2(x,y+body.get_ascent(size)),t,HORIZONTAL_ALIGNMENT_LEFT,w,size,-1,c,TextServer.BREAK_MANDATORY|TextServer.BREAK_WORD_BOUND)



# Register the action ID alongside the button so main.gd can handle the click.
func button(id,title,x,y,w,h=40,accent=false):
	targets[id]=Rect2(x,y,w,h)
	var over=id==hover
	var bg=Color("15191afa") if not over else Color("30312f")
	if accent: bg=PAPER if over else GOLD
	box(x,y,w,h,bg,GOLD if over or accent else LINE)
	var fs=18 if h>=48 else 16
	center(title,x+7,y+(h-1.35*fs)/2,w-14,fs,INK if accent else PAPER,heavy if accent else body)

func quiet(id,title,x,y,w,h=41):
	targets[id]=Rect2(x,y,w,h)
	var over=hover==id
	if over:
		box(x,y,w,h,Color("ffffff14"))
		box(x+5,y+h-3,w-10,2,GOLD)
	center(title,x+5,y+(h-22)/2,w-10,16,GOLD if over else PAPER)

func plate(x,y,w,h):
	box(x+3,y+5,w,h,Color("00000080"))
	box(x,y,w,h,PANEL,LINE)
	draw_texture_rect(patina,Rect2(x,y,w,h),true,Color(1,0.95,0.84,0.038))
	box(x,y,44,2,GOLD)

func shade_bottom(h=352):
	draw_texture_rect(bottom_fade,Rect2(0,720-h,1280,h),false)

func corners(x,y,w,h,c):
	for a in [0,1]:
		for b in [0,1]:
			var px=x+w*a
			var py=y+h*b
			line(px,py,px+12*(1-2*a),py,c,2)
			line(px,py,px,py+12*(1-2*b),c,2)


func emblem(x,y):
	corners(x,y,46,46,GOLD)
	draw_circle(Vector2(x+23,y+23),6,GOLD)
	for s in [-1,1]:
		line(x+7,y+23,x+23,y+23+s*11,PAPER,2)
		line(x+23,y+23+s*11,x+39,y+23,PAPER,2)

#endregion

#region Choose the screen and rebuild input targets
func _draw():
	if not g: return
	who=g.file.who()
	ordinal="%02d"%g.file.ordinal()
	tint=TINT[who]
	# Discard last frame's hit areas before drawing the controls currently on screen.
	targets.clear()
	card_shapes.clear()
	match g.mode:
		"home": home()
		"briefing": briefing()
		"dialogue": talk()
		"desk": desk()
		"break": recess()
		"walk": walk()
		"recover": recovery()
		"compare": compare_evidence()
		"report","failed": report()
		"records": records()
		"choice": choice()
		"credits": credits()
	if g.mode=="desk":
		quiet("menu","Menu",1190,13,76,38)
	elif g.mode!="home" and not (g.mode=="walk" and g.free_walk):
		button("menu","Menu",1157,24,96,40)
	if g.overlay!="":
		targets.clear()
		modal()
	if key_focus!="" and targets.has(key_focus):
		var outline=targets[key_focus].grow(3)
		corners(outline.position.x,outline.position.y,outline.size.x,outline.size.y,GOLD)
	if g.reconnect>0 and g.mode=="desk":
		var fade=clampf(1.0-absf(g.reconnect-0.34)/0.34,0,1)
		box(0,0,1280,720,Color(0.01,0.015,0.02,fade))
		center("RECONNECTING   /   TERMINAL 02",0,335,1280,21,Color(GOLD,fade),mono)
	if g.file.save_failed:
		box(333,0,614,32,BLOOD)
		center("Unable to save. Keep the game open to keep your progress.",333,4,614,17,PAPER,heavy)

#endregion

#region Title screen and mission briefing
func home():
	draw_texture_rect(left_fade,Rect2(0,0,724,720),false)
	txt("ONE HUMAN",76,125,76,PAPER,headline,387)
	txt("PRESENT",76,196,89,PAPER,headline,387)
	for i in 147:
		var x=80+(i*143)%326
		var y=153+(i*i*31+i*5)%137
		line(x,y,x+1+(i%13),y-0.75,Color("090a0b84"),1+i%2)
	box(80,333,53,3,BLOOD)
	var labels=["New Virus Duel","Continue","Classic Interview","Options","Exit"]
	var ids=["duel","continue","new","settings","quit"]
	for i in 5:
		var y=371+i*53
		var on=i!=1 or g.saved
		if on: targets[ids[i]]=Rect2(78,y,267,48)
		var hot=hover==ids[i] or (not targets.has(hover) and i==0)
		if hot and on:
			box(80,y+9,3,28,GOLD)
			draw_texture_rect(left_fade,Rect2(84,y,275,48),false,Color(1,1,1,0.3))
		txt(labels[i],101,y+7,24,GOLD if hot and on else (PAPER if on else Color("858582")),heavy if hot else body)

func briefing():
	draw_texture_rect(left_fade,Rect2(0,0,888,720),false)
	txt("PROLOGUE     /     SHELTER 14",72,144,17,GOLD,mono)
	txt("The last shift",70,187,53,PAPER,headline)
	paragraph("You were the evacuation clerk. You let hundreds of people through the gates before the ash buried the city.",73,278,443,21)
	paragraph("Now the shelter is cutting their air. Four malicious programs hold the records. You need all four signatures to open the wing.",73,405,448,21)
	button("continue","Enter the interrogation room",73,566,343,50,true)

#endregion

#region Interview panels, responses and subtitles
func case_tag():
	draw_texture_rect(top_fade,Rect2(0,0,1280,129),false,Color(1,1,1,0.68))
	txt("%02d   /   %s"%[g.file.ordinal(),who.to_upper()],36,26,16,tint,mono)
	txt(Incidents.TYPES[who],36,49,18,PAPER,heavy)

func cut_panel(x,y,w,h,color):
	draw_colored_polygon(PackedVector2Array([
		Vector2(x,y),Vector2(x+w,y),Vector2(x+w,y+h-14),
		Vector2(x+w-14,y+h),Vector2(x,y+h)]),color)

func response(id,title,x,y,w,h,detail="",enabled=true):
	if enabled: targets[id]=Rect2(x,y,w,h)
	var active=enabled and hover==id
	var ink=INK if active else (PAPER if enabled else MUTED)
	var mark=INK if active else (GOLD if enabled else LINE)
	cut_panel(x,y,w,h,GOLD if active else Color("101516ef"))
	box(x,y,3,h,mark if not active else PAPER)
	line(x+48,y+10,x+48,y+h-10,Color("93652c") if active else LINE)
	var cy=y+h/2.0
	if active:
		draw_colored_polygon(PackedVector2Array([Vector2(x+20,cy-7),Vector2(x+30,cy),Vector2(x+20,cy+7)]),INK)
	elif enabled:
		line(x+21,cy-6,x+27,cy,mark,2)
		line(x+27,cy,x+21,cy+6,mark,2)
	else:
		box(x+19,cy-3,12,10,MUTED)
		draw_arc(Vector2(x+25,cy-3),4,PI,TAU,12,MUTED,2)
	var fs=22 if g.options.large_text else 19
	txt(title,x+66,cy-fs*0.7 if detail=="" else y+8,fs,ink,heavy,w-86)
	if detail!="": txt(detail,x+66,y+39,fs-1,ink,body,w-88)

func talk():
	if g.in_prologue():
		txt("PROLOGUE    /    SHELTER 14",39,30,16,GOLD,mono)
	elif g.cue not in ["final","ending"]: case_tag()
	var e=g.dialogue[g.index]
	var speaker=e[0]
	var sub="INTERCOM" if g.remote else ("YOUR FRIEND" if speaker=="Dystenvia" else "")
	var c=MINT if g.remote else (tint if speaker.to_lower()==who else GOLD)
	var large=g.options.large_text
	var y=465 if large else 505
	shade_bottom(377 if large else 318)
	cut_panel(118,y-12,1044,712-y,Color("090e10dc"))
	box(118,y-12,4,642-y,GOLD)
	var label=speaker.to_upper()
	var tag_width=mono.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+40
	cut_panel(118,y-12,tag_width,34,c)
	center(label,118,y-7,tag_width,18,INK,mono)
	txt(sub,134+tag_width,y-5,16,c,mono)
	txt("%02d  /  %02d"%[g.index+1,g.dialogue.size()],1000,y-5,16,MUTED,mono,134,HORIZONTAL_ALIGNMENT_RIGHT)
	paragraph(e[1],144,y+32,993,26 if large else 22)
	var progress=g.speech.progress()
	if g.tape.playing: progress=clampf(g.tape.get_playback_position()/g.tape.stream.get_length(),0,1)
	line(145,630,1135,630,LINE)
	if progress>0: line(145,630,145+990*progress,630,c,2)
	var x=136
	if g.index>0:
		quiet("previous","Back",x,649,82)
		x+=86
	if g.speech.available:
		quiet("revoice","Replay line",x,649,115)
		x+=119
	if g.cue in ["tape_saved","replay"]:
		quiet("listen","Replay tape",x,649,125)
		x+=129
	quiet("auto","Stop auto" if g.options.auto else "Auto",x,649,99)
	x+=103
	if g.cue in ["intro","tutorial"]: quiet("skip","Skip to cards",x,649,137)
	var next="Next"
	if g.index+1==g.dialogue.size():
		next={"intro":"Briefing","tutorial":"Start interview","victory":"Review evidence","loss":"See result","recovery":"Recover tape","final":"Make a decision","ending":"See ending"}.get(g.cue,"Back to room")
	response("continue",next,866,646,269,45)

#endregion

#region Desk, card selection and round results
func desk():
	var d=g.file.data
	var result=d.phase=="result"
	var incident=g.file.incident()
	var large=g.options.large_text
	var player=d.result.player if result else d.player
	var enemy=d.result.enemy if result else d.enemy
	var fs=20 if large else 17
	draw_texture_rect(left_fade,Rect2(0,0,392,720),false,Color(1,1,1,0.84))
	draw_texture_rect(top_fade,Rect2(0,0,1280,90),false,Color(1,1,1,0.52))
	txt("You  %d/12"%player,28,22,fs,ALERT if player>=10 else GOLD,mono)
	txt("%s  %d/12"%[who.capitalize(),enemy],150,22,fs,ALERT if enemy>=10 else tint,mono)
	if result:
		receipt(d,incident)
		return

	var selected=g.chosen>=0
	if d.has("duel"):
		duel_panel(d,fs)
	else:
		classic_panel(d,incident,fs,selected)
	desk_targets(d,selected)

func classic_panel(d,incident,fs,selected):
	var x=28
	var w=290
	txt("%02d   %s"%[d.number,incident.title],x,79,fs+1,GOLD,heavy,w)
	paragraph(incident.scene,x,111,w,fs)
	var y=111+body.get_multiline_string_size(incident.scene,HORIZONTAL_ALIGNMENT_LEFT,w,fs).y+16
	if selected:
		paragraph(incident.cards[d.order[g.chosen]][0],x,y,w,fs,GOLD)
		y+=body.get_multiline_string_size(incident.cards[d.order[g.chosen]][0],HORIZONTAL_ALIGNMENT_LEFT,w,fs).y+12
	var guide=""
	if d.tie_break: guide="Tiebreaker. Another tie loses the interview."
	if selected: guide="Click a slot to play. Right-click to cancel."
	if d.blocked>=0 and g.speech.playing: guide=Story.RADIO_WARNINGS[d.blocked][1]
	if g.note!="": guide=g.note
	if guide!="": paragraph(guide,x,y,w,fs-1,MUTED)

func desk_targets(d,selected):
	if not d.copy_used and not (d.has("duel") and d.duel.jam):
		quiet("copy","Copy",14,655,72)
	elif d.copy_slot>=0:
		txt("Copy  %02d"%(d.copy_slot+1),25,665,15,MINT,mono)
	if not d.advice_used: quiet("assist","Call Dystenvia",99,655,134)
	quiet("walk","Search room",1132,655,130)
	for i in 3:
		if i==d.blocked or (d.has("duel") and not Duel.available(d,i)): continue
		var id="pick"+str(i)
		var quad=g.hand.areas[i]
		if quad.is_empty(): continue
		var edge=PackedVector2Array()
		for point in g.hand.Face.EDGE:
			var uv=point/Vector2(g.hand.Face.SIZE)
			edge.append(quad[0]+(quad[1]-quad[0])*uv.x+(quad[3]-quad[0])*uv.y)
		card_target(id,edge)
		if i==g.chosen or key_focus==id:
			edge.append(edge[0])
			draw_polyline(edge,GOLD,1.4,true)
	if selected and g.room.shot=="board" and g.room.shot_elapsed>=g.room.shot_duration:
		# Project each 3D lane onto the HUD so it can receive a placement click.
		for i in g.room.LANES.size():
			var id="lane"+str(i)
			var slot=g.hand.slot_polygon(i)
			if d.has("duel") and d.duel.sealed==i:
				draw_colored_polygon(slot,Color("7d1f22aa"))
				continue
			card_target(id,slot)
			var hot=hover==id
			if hot:
				var image=g.hand.cards[g.chosen].material_override.albedo_texture
				draw_colored_polygon(slot,Color(1,1,1,0.8),PackedVector2Array([Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]),image)
			slot.append(slot[0])
			draw_polyline(slot,GOLD if hot else Color("edb5689c"),2 if hot else 1,true)

# Keep both the bounding box and the projected corners for each card.
func card_target(id,quad):
	var bounds=Rect2(quad[0],Vector2.ZERO)
	for point in quad: bounds=bounds.expand(point)
	targets[id]=bounds.intersection(Rect2(0,0,1280,720))
	card_shapes[id]=quad

# Explain the resolved choice and show its effect on the round.
func receipt(d,incident):
	var r=d.result
	if r.has("card"):
		duel_receipt(r)
		return
	var card=incident.cards[r.rank]
	var color=[MINT,GOLD,ALERT][r.rank]
	var fs=20 if g.options.large_text else 17
	txt(Rules.LABELS[r.rank],28,79,fs+1,color,heavy,290)
	var shield="Copy  −%d     "%r.shield if r.shield else ("Copy expired    " if r.copied else "")
	txt(shield+"You +%d     %s +%d"%[r.player_gain,who.capitalize(),r.witness_gain],28,111,fs,color,mono,290)
	paragraph(card[0],28,155,290,fs)
	var y=171+body.get_multiline_string_size(card[0],HORIZONTAL_ALIGNMENT_LEFT,290,fs).y
	paragraph(card[1],28,y,290,fs,MUTED)
	var tip="Best defense   /   "+incident.cards[0][0] if r.rank!=0 else "Recording secured. You can review it in the room."
	if r.outcome=="tie": tip="Scores roll back for a tiebreaker. Another tie loses the interview."
	if r.outcome=="loss": tip="Your signal broke. Earlier statements are safe."
	if r.outcome=="loss" and r.player==r.enemy: tip="Second tie. "+who.capitalize()+" refused to sign. Retry this interview."
	if r.outcome=="win": tip=who.capitalize()+" reached the limit and must sign."
	txt(tip,28,663,fs,color,body,972)
	var next={"win":"Take statement","loss":"See report","tie":"New incident","continue":"Next round"}
	button("next",next[r.outcome]+"   ›",1057,652,195,42,true)

#endregion

#region Room navigation and evidence checks
# Pick the next investigation objective from the evidence already collected.
func goal_id():
	var d=g.file.data
	if d.challenged: return "chair"
	if not d.heard and ("gate_recording" in d.archive or d.won): return "tape_deck"
	if not d.manifest: return "manifest"
	return "dystenvia" if d.heard else "chair"

func recess():
	case_tag()
	shade_bottom()
	var seek=goal_id()!="chair"
	txt(who.capitalize()+" signed her statement.",135,482,29,PAPER,heavy)
	txt(Story.fact(who),136,535,22,MUTED,body,994)
	txt("Compare the recording and paper record with the overseer." if seek else "Dystenvia verified the discrepancy.",136,581,18,GOLD)
	button("walk","Search room" if seek else "Revisit room",136,631,221,48,seek)
	button("continue","File statement",376,631,223,48,not seek)

func walk():
	var d=g.file.data
	var goal=goal_id()
	var tip={"tape_deck":"Listen to the recording.","manifest":"Read the paper record.","dystenvia":"Call the overseer on the intercom.","chair":"Return to the chair."}[goal]
	if goal=="tape_deck" and "gate_recording" not in d.archive: tip="Recover the missing tape."
	if not g.free_walk:
		case_tag()
		shade_bottom(251)
		txt(tip,121,565,23,PAPER,heavy)
		if d.won and d.has("duel") and "Emergency Exit" in d.duel.signals:
			quiet("passage","Service passage",714,560,210)
		quiet("free","Walk freely with keys",941,560,205)
		var places=["tape_deck","manifest","dystenvia","chair"]
		var labels=["Play tape" if "gate_recording" in d.archive else ("Recover tape" if d.won else "Check recorder"),"Read paper record","Call intercom","Back to desk"]
		for i in 4:
			var done=[d.heard,d.manifest,d.challenged,false][i]
			button("go_"+places[i],("✓   " if done else "")+labels[i],121+i*262,619,247,52,places[i]==goal)
		return
	box(24,24,442,50,PANEL,LINE)
	txt(tip,40,36,19,PAPER,heavy)
	if g.options.markers: objective(goal)
	draw_circle(Vector2(640,360),3,GOLD)
	if g.focus!="":
		box(423,402,434,45,PANEL,LINE)
		center("Click to inspect   /   "+g.NAMES[g.focus],423,411,434,19,GOLD,heavy)
	box(199,637,882,53,PANEL)
	center("W A S D to walk    /    Click to inspect    /    Right-click or Esc for buttons",199,651,882,18,PAPER,heavy)

func objective(id):
	if g.focus==id: return
	var target=g.room.TARGETS[id]
	var cam=g.room.cam
	var v=cam.to_local(target)
	var behind=v.z>=0
	var screen=Vector2.ZERO if behind else cam.unproject_position(target)
	var offscreen=behind or screen.x<100 or screen.x>1180 or screen.y<116 or screen.y>605
	var p=Vector2(clampf(screen.x,97,1183),clampf(screen.y-48,136,580))
	if behind: p=Vector2(97 if v.x<0 else 1183,330)
	if not offscreen and id=="tape_deck":
		p.x=clampf(screen.x+108,97,1183)
		p.y=clampf(screen.y+32,136,580)
	if not offscreen and id=="dystenvia":
		p.y=clampf(screen.y-122,136,580)
	var label=g.NAMES[id]
	if offscreen: label=("‹  "+label) if p.x<640 else (label+"  ›")
	box(p.x-86,p.y-17,172,34,PANEL,GOLD)
	center(label,p.x-80,p.y-11,160,16,GOLD,heavy)
	if not offscreen:
		var pin=screen-Vector2(0,50 if id=="dystenvia" else 0)
		var direction=(pin-p).normalized()
		var edge=minf(86/maxf(0.001,absf(direction.x)),17/maxf(0.001,absf(direction.y)))
		if pin.distance_to(p)>edge:
			var start=p+edge*direction
			line(start.x,start.y,pin.x,pin.y,GOLD,1.5)
			draw_circle(pin,4,GOLD)


func response_stack(ids,labels):
	for i in ids.size():
		response(ids[i],labels[i],725,466+i*66,442,58)

func compare_evidence():
	shade_bottom()
	cut_panel(112,466,589,190,Color("090e10e7"))
	cut_panel(112,466,148,34,MINT)
	center("DYSTENVIA",112,471,148,18,INK,mono)
	txt("OBSERVATION BOOTH",276,472,16,MINT,mono)
	for i in 2:
		var y=519+i*52
		txt(["PAPER","AUDIO"][i],138,y+6,17,GOLD,mono)
		txt(Story.paper_note(who) if i==0 else Story.tape_note(who),242,y,25,PAPER,heavy,428)
	line(138,562,668,562)
	response_stack(["challenge","chat","return"],["Question the discrepancy","Talk over intercom","Back to room"])

func recovery():
	shade_bottom()
	cut_panel(112,466,589,190,Color("090e10e7"))
	txt("Restore the recording",138,480,28,PAPER,heavy)
	paragraph(g.note if g.note!="" else "Two copies may be compromised. Which source do you trust?",138,526,534,21,GOLD)
	response_stack(["unknown","live","restore"],["Unmarked drive","Live infected server","Verified offline archive"])
	quiet("back","Back",120,606,82)

#endregion

#region Reports, records and endings
func report():
	var d=g.file.data
	var lost=g.mode=="failed"
	draw_texture_rect(left_fade,Rect2(0,0,835,720),false)
	emblem(62,50)
	txt("%d / 4    STATEMENTS SIGNED"%d.signed.size(),128,64,16,MUTED,mono)
	txt(who.to_upper()+"   /   "+Incidents.TYPES[who].to_upper(),63,149,17,tint,mono)
	txt("Signal lost" if lost else Story.title(who),60,190,53,PAPER,headline,405)
	var content="You reached 12 Corruption. Check the decision log before retrying. Earlier statements are safe." if lost else Story.fact(who)
	paragraph(content,63,270,409,21)
	if lost:
		button("new","Retry interview",63,430,367,54,true)
		button("history","Decision log",63,500,367,46)
	else:
		txt("Contradiction confirmed" if d.challenged else "Evidence still open for review",63,362,17,GOLD,mono,401)
		var following=g.file.next_id()
		button("advance","Decide who gets air" if following=="" else "Interview "+following.capitalize(),63,424,367,54,true)
		button("walk","Reopen the room",63,490,367)
		button("records","Signed statements    /    %d"%d.signed.size(),63,546,367)
	button("home","Title screen",63,602,367)


func records():
	var d=g.file.data
	box(0,0,1280,720,Color("0c0907bd"))
	plate(144,54,992,612)
	txt("Signed statements",186,89,34,PAPER,heavy)
	txt("Reopen a room to inspect its records. Signed testimony stays on file.",187,144,18,MUTED)
	for i in 4:
		var id=WITNESSES[i]
		var y=198+92*i
		var record=d.signed.get(id,{})
		line(186,y,1094,y)
		txt("0%d    %s"%[i+1,id.to_upper()],188,y+21,16,TINT[id],mono)
		if record.is_empty():
			txt("Awaiting signature",367,y+24,19,MUTED)
		else:
			txt(Story.fact(id),367,y+15,19,PAPER,heavy,530)
			txt("Contradiction confirmed" if record.challenged else "Compare the clues over the intercom",367,y+47,16,TINT[id] if record.challenged else MUTED)
			button("visit_"+id,"Revisit",929,y+20,160,46)
	button("return","Back to report",186,589,904,46,true)

func choice():
	box(0,0,1280,720,Color("0c0907bd"))
	plate(131,78,1018,564)
	txt("SHELTER 14    /    FOUR SIGNATURES",176,118,17,GOLD,mono)
	txt("Whose count do you sign?",174,155,38,PAPER,heavy)
	line(176,231,1100,231)
	var unlocked=g.file.can_amend()
	var options=["Accept the count of 420. More than 200 people go without air.","Destroy the records. You and Dystenvia must run the fans by hand.","Send air to all 637 people and confess what you did." if unlocked else "Review Iona and Vesper. Compare their clues with Dystenvia."]
	for i in 3:
		var id=["certify","erase","amend"][i]
		var y=258+i*86
		var locked=i==2 and not unlocked
		response(id,"Amend   /   Locked" if locked else FINAL[id],175,y,925,76,options[i],not locked)
	line(176,525,1100,525)
	button("records","Review evidence",175,561,216,47)
	txt("A deleted interview was recovered." if g.file.hidden_record() else "You can revisit this decision after the ending.",420,575,17,MUTED)

func credits():
	draw_texture_rect(left_fade,Rect2(0,0,820,720),false)
	emblem(60,62)
	txt("FINAL RECORD    /    "+g.file.data.ending.to_upper(),60,162,17,GOLD,mono)
	txt(ENDTEXT[g.file.data.ending],58,213,50,PAPER,headline,414)
	txt("ONE HUMAN PRESENT",61,314,19,MINT,mono)
	txt("%d of 3 endings recorded"%g.file.data.endings.size(),61,356,18,MUTED)
	button("return","Choose another ending",61,490,352,54,true)
	button("home","Title screen",61,558,352)
	button("feedback","Playtest feedback",61,616,352)



#endregion

#region Overlay menus, settings and history
func modal():
	box(0,0,1280,720,Color("030505ba"))
	if g.overlay=="feedback":
		g.feedback.draw(self)
		return
	if g.overlay=="rules":
		rules_page()
		return
	if g.overlay in ["replace","import","copy"]:
		confirm_page()
		return
	plate(294,69,692,582)
	var title={"menu":"Paused","settings":"Options","history":"Decision log","file":"Evidence"}[g.overlay]
	txt(title,332,105,32,PAPER,heavy)
	line(332,165,948,165)
	match g.overlay:
		"menu":
			button("rules","How to play",332,192,616,48)
			button("settings","Options",332,253,616,48)
			button("file","Evidence",332,314,297,48)
			button("history","Decision log",642,314,306,48)
			button("feedback","Give feedback",332,375,297,48)
			button("home","Save and go to title",642,375,306,48)
			button("quit","Exit game",332,436,616,48)
			txt("Your progress is saved automatically.",333,507,18,MUTED)
		"settings": settings()
		"history": history()
		"file":
			var d=g.file.data
			txt(who.capitalize()+"    /    "+Incidents.TYPES[who],332,194,23,tint,heavy)
			paragraph(Incidents.TRAITS[who],332,239,603,19,MUTED)
			var tape="Play the saved tape." if "gate_recording" in d.archive else "Contain an incident to secure the tape."
			txt("Tape     /     "+(Story.tape_note(who) if d.heard else tape),332,325,19,PAPER,body,607)
			txt("Paper   /     "+(Story.paper_note(who) if d.manifest else "Read the paper record."),332,375,19,PAPER,body,607)
			txt("Status   /    "+(Story.fact(who) if d.won else "No signed statement yet."),332,425,19,PAPER,body,607)
			paragraph("Discrepancy confirmed." if d.challenged else "Choose Search room, check the tape and paper, then call the intercom.",332,494,604,18,GOLD)
	button("back","Resume" if g.overlay=="menu" else "Back",332,574,616,47,true)

func confirm_page():
	var pages={
		"replace":["Start over?","This replaces your Blackout progress and endings. Your earlier versions keep their saves.","new","Start new game"],
		"import":["Continue an earlier save?","Signed statements and endings carry over. The unfinished interview restarts because the defense cards use new rules. Your old save stays intact.","accept","Continue"],
		"copy":[("Back up slot %d?" if g.file.data.has("duel") else "Back up card %d?")%(g.chosen+1),"If you play this card, Copy blocks up to 2 Corruption. The backup expires at the end of this round, even if you play a different card. You only get one Copy per interview.","use_copy","Use Copy"]
	}
	var p=pages[g.overlay]
	plate(312,169,656,382)
	txt(p[0],354,209,30,PAPER,heavy)
	paragraph(p[1],355,281,566,20)
	button("back","Cancel",354,455,249,49)
	button(p[2],p[3],618,455,307,49,true)

func rules_page():
	plate(217,56,846,608)
	txt("Interrogation rules",258,87,31,PAPER,heavy)
	txt(who.to_upper()+"   /   "+Incidents.TYPES[who].to_upper(),259,147,17,tint,mono)
	txt(Incidents.TRAITS[who],259,180,18,PAPER,body,757)
	var lines=[
		["Pick a defense, then click any lit slot to play it.","The card sets the outcome. A safe response adds 1 Corruption to you and 4 to her. A partial defense adds 2 each. An unsafe choice adds 4 to you and 1 to her."],
		["Stay below 12. Get her to 12 to force a signature.","If you both break, the lower total wins. A tie rolls the scores back. A second tie loses the interview."],
		["Copy and the intercom each work once per interview.","Select a card, then Copy to block up to 2 damage on it this round. Call Dystenvia to rule out the worst option. Strong defenses secure a tape."]]
	if g.file.data.has("duel"):
		lines=[
			["Pick a card and a lane. Keep your other two cards.","A adds 1 hit. B blocks 1 attack damage. C plays face down for 3 more hits. A caught bluff costs 2 and cancels the card. D gives it away. Learn what each card does by playing it."],
			["Reach 12 Corruption and you lose. Watch her attack.","If both reach 12 the lower score wins. A tie rolls scores back once. The virus gets desperate at 8. Watch her expression before bluffing."],
			["Copy and the radio work once per interview.","Copy blocks up to 2 attack damage on the selected card. Call for a tip about this hand. A stronger hit than hers secures a recording."]]
	for i in lines.size():
		var y=235+110*i
		txt(lines[i][0],258,y,20,GOLD,heavy,753)
		paragraph(lines[i][1],259,y+35,756,18,MUTED)
	button("back","Back",258,583,762,46,true)

func settings():
	for i in 4:
		var y=175+i*42
		var id=["music","effects","clues","voices"][i]
		var amount=g.options[id]
		txt(["Music","Room & effects","Recorded clues","Synthetic voices"][i],333,y+6,18,PAPER,heavy)
		button(id+"-","−",528,y,46,35)
		for j in 10:
			box(590+j*23,y+12,19,14,MINT if j*10<amount else LINE)
		txt(str(amount)+"%",832,y+10,15,MUTED,mono)
		button(id+"+","+",901,y,46,35)
	var keys=["mute","motion","markers","large_text","grain","auto","cinema"]
	var flags=[g.muted,g.reduced,g.options.markers,g.options.large_text,g.options.grain,g.options.auto,g.options.cinema]
	var names=["Mute all","Reduced motion","Objective marker","Large text","Film grain","Auto-advance","Speaker camera"]
	for i in keys.size():
		button(keys[i],names[i]+"    /    "+("On" if flags[i] else "Off"),332+316*(i%2),347+42*(i/2),300,36)
	txt("Auto-advance only affects dialogue. Decisions wait for you.",333,527,17,MUTED)
	button("fullscreen","Exit full screen" if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else "Full screen",737,102,210,46)


func history():
	var entries=g.file.data.history
	if entries.is_empty():
		paragraph("Your choices and their consequences will appear here after you play a defense card.",333,223,596,21)
		return
	var r=entries[g.history_page]
	if r.has("card"):
		txt("ROUND %02d    /    %s"%[r.number,r.action],333,192,17,GOLD,mono)
		txt(r.card,333,232,23,PAPER,heavy)
		paragraph(r.detail if r.detail!="" else Duel.describe(r.card),333,280,605,18,MUTED)
		txt("You %+d      %s %+d"%[r.player_gain,who.capitalize(),r.witness_gain],333,452,18,GOLD)
	else:
		classic_history(r)
	history_controls(entries)

func classic_history(r):
	var scene=Incidents.CASES[who][r.incident]
	var card=scene.cards[r.rank]
	txt("ROUND %02d    /    %s"%[r.number,Rules.LABELS[r.rank].to_upper()],333,192,17,GOLD,mono)
	txt(scene.title,333,231,24,PAPER,heavy)
	paragraph(card[0],333,280,605,20)
	paragraph(card[1],333,350,605,18,MUTED)
	txt("You +%d      %s +%d      Shield %d"%[r.player_gain,who.capitalize(),r.witness_gain,r.shield],333,452,18,GOLD)
func history_controls(entries):
	if g.history_page+1<entries.size(): button("older","Earlier round",333,503,191)
	if g.history_page>0: button("recent","Later round",746,503,201)
	center("%d / %d"%[g.history_page+1,entries.size()],539,511,202,17,MUTED)

#endregion

func duel_panel(d,fs):
	var b=d.duel
	txt("TURN %02d   /   ATTACK %d"%[d.number,b.attacks[0]+int(not b.locks.is_empty())],28,74,fs,GOLD,mono)
	var state=[]
	if b.original: state.append("Original")
	if b.isolated: state.append("Isolated")
	if b.life: state.append("Second Chance")
	if b.exposed: state.append("Exposed")
	if b.safe or b.blind or b.extra: state.append("Powers paused")
	if b.leak: state.append("Leak")
	if b.jam: state.append("Copy jammed")
	if b.delay: state.append("Delayed")
	if b.owed: state.append("Debt %d"%b.owed)
	if b.pending: state.append("Stored hit %d"%b.pending)
	if d.tie_break: state.append("Tiebreak")
	var message=b.warning if b.warning!="" else Duel.HINTS[who]
	if g.note!="": message=g.note
	paragraph(message,28,109,282,fs,MUTED)
	if state: paragraph(" / ".join(state),28,183,282,fs-2,MINT)
	var preview=g.chosen
	if preview<0 and hover in ["pick0","pick1","pick2"]: preview=hover.right(1).to_int()
	if preview>=0:
		var id=b.hand[preview]
		txt(id,28,245,fs+1,GOLD,heavy,284)
		txt("SLOT %d     SEAL %s"%[preview+1,"41" if b.fake==preview else "14"],28,279,fs-2,MINT,mono)
		paragraph(InkDeck.CARDS[id][1],28,311,278,fs)
		if g.chosen<0:
			txt("Click to choose a lane",28,417,fs,MUTED)
		for j in (4 if g.chosen>=0 else 0):
			var off=b.sealed==j
			var hot=hover=="lane"+str(j)
			txt(Duel.LANES[j] if not off else "ABCD"[j]+"   Encrypted",28,408+j*36,fs,ALERT if off else (GOLD if hot else PAPER),mono)
	else:
		txt("Choose a card",28,247,fs+1,PAPER,heavy)
		paragraph("Get her to 12 before you reach 12. Read the clues. Slots run from 1 to 3, left to right.",28,288,244,fs,MUTED)
	if b.locks and not b.paid:
		button("ransom","Pay / "+b.demand,26,568,230,40)
		txt("She may keep the cards.",28,615,15,ALERT)
	quiet("rules","How to play",1045,13,135,38)

func duel_receipt(r):
	var fs=20 if g.options.large_text else 17
	var replica=r.outcome=="replica"
	txt("DUPLICATE OFFLINE" if replica else r.action,28,80,fs,GOLD,mono)
	txt(r.card,28,125,fs+1,PAPER,heavy,300)
	txt("You %+d    %s %+d"%[r.player_gain,who.capitalize(),r.witness_gain],28,166,fs,MINT,mono)
	paragraph(r.detail if r.detail!="" else Duel.describe(r.card),28,214,283,fs)
	var tips={"replica":"Iona returns at 0. You keep your damage and spent abilities.","loss":"Signal lost. Earlier statements are safe.","win":"Statement secured.","tie":"Scores roll back. A second tie loses.","continue":"Your other cards stay in hand unless an effect replaces them."}
	txt(tips[r.outcome],28,663,fs,GOLD,body,972)
	var labels={"replica":"Face original","win":"Take statement","loss":"See report","tie":"Break tie","continue":"Next round"}
	button("next",labels[r.outcome],1057,652,195,42,true)
