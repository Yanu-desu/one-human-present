extends Control

const Story=preload("res://story/story.gd")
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
var body=SystemFont.new()
var mono=SystemFont.new()
var heavy=SystemFont.new()
var headline=SystemFont.new()
var left_fade=GradientTexture2D.new()
var top_fade=GradientTexture2D.new()
var bottom_fade=GradientTexture2D.new()
var patina=NoiseTexture2D.new()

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

func point(p):
	key_focus=""
	hover=""
	for key in targets:
		if targets[key].has_point(p): hover=key
	mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND if hover!="" else Control.CURSOR_ARROW

func navigate(key):
	if targets.is_empty(): return
	var ids=targets.keys()
	var step=1 if key in [KEY_DOWN,KEY_RIGHT] else -1
	var current=ids.find(key_focus)
	var next=(current+step+ids.size())%ids.size() if current>=0 else (0 if step>0 else ids.size()-1)
	key_focus=ids[next]
	hover=key_focus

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

func _draw():
	if not g: return
	who=g.file.who()
	ordinal="%02d"%g.file.ordinal()
	tint=TINT[who]
	targets.clear()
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
	if g.mode!="home" and not (g.mode=="walk" and g.free_walk):
		button("menu","Menu",1157,24,96,40)
	if g.overlay!="":
		targets.clear()
		modal()
	if key_focus!="" and targets.has(key_focus):
		var outline=targets[key_focus].grow(3)
		corners(outline.position.x,outline.position.y,outline.size.x,outline.size.y,GOLD)
	if g.file.save_failed:
		box(333,0,614,32,BLOOD)
		center("Unable to save. Keep the game open to keep your progress.",333,4,614,17,PAPER,heavy)

func home():
	draw_texture_rect(left_fade,Rect2(0,0,724,720),false)
	txt("ONE HUMAN",76,125,76,PAPER,headline,387)
	txt("PRESENT",76,196,89,PAPER,headline,387)
	for i in 147:
		var x=80+(i*143)%326
		var y=153+(i*i*31+i*5)%137
		line(x,y,x+1+(i%13),y-0.75,Color("090a0b84"),1+i%2)
	box(80,333,53,3,BLOOD)
	var labels=["New Game","Continue","Options","Exit"]
	var ids=["new","continue","settings","quit"]
	for i in 4:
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

func case_tag():
	draw_texture_rect(top_fade,Rect2(0,0,1280,129),false,Color(1,1,1,0.68))
	txt("%02d   /   %s"%[g.file.ordinal(),who.to_upper()],36,26,16,tint,mono)
	txt(Incidents.TYPES[who],36,49,18,PAPER,heavy)

func talk():
	if g.in_prologue():
		txt("PROLOGUE    /    SHELTER 14",39,30,16,GOLD,mono)
	elif g.cue not in ["final","ending"]: case_tag()
	var e=g.dialogue[g.index]
	var speaker=e[0]
	var sub= "   /   INTERCOM" if g.remote else ("   /   YOUR FRIEND" if speaker=="Dystenvia" else "")
	var c=MINT if g.remote else (tint if speaker.to_lower()==who else GOLD)
	var large=g.options.large_text
	var y=484 if large else 521
	shade_bottom(377 if large else 318)
	txt(speaker.to_upper()+sub,145,y,17,c,mono)
	txt("%d   /   %d"%[g.index+1,g.dialogue.size()],1000,y,15,MUTED,mono,134,HORIZONTAL_ALIGNMENT_RIGHT)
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
	button("continue",next+"   ›",937,646,198,45,true)

func score(x,name,amount,c):
	txt(name,x,24,18,PAPER,heavy,187)
	txt("%d / 12"%amount,x+190,25,17,c,mono,84,HORIZONTAL_ALIGNMENT_RIGHT)
	for i in 12:
		box(x+i*23,56,20,5,(ALERT if amount>=10 else c) if i<amount else Color("454747"))

func desk():
	var d=g.file.data
	var result=d.phase=="result"
	var incident=g.file.incident()
	var large=g.options.large_text
	draw_texture_rect(top_fade,Rect2(0,0,1280,134),false,Color(1,1,1,0.72))
	score(36,"You   /   Corruption",d.result.player if result else d.player,GOLD)
	score(841,who.capitalize()+"   /   "+Incidents.TYPES[who],d.result.enemy if result else d.enemy,tint)
	shade_bottom(380 if large else 351)
	if result:
		receipt(d,incident)
		return
	var y=417 if large else 445
	txt("%02d    /    %s"%[d.number,incident.title.to_upper()],105,y,16,GOLD,mono,540)
	var guide="Choose a defense. Keep your Corruption below 12."
	if d.tie_break: guide="Tiebreaker. Another tie loses the interview."
	if g.chosen>=0: guide="Check your choice, then click Play card."
	if d.blocked>=0: guide="Intercom    /    "+Story.RADIO_WARNINGS[d.blocked][1]
	if d.copy_slot>=0: guide="Copy protects card %d only. It expires this round."%(d.copy_slot+1)
	if d.blocked>=0 and g.speech.playing: guide="Intercom    /    "+Story.RADIO_WARNINGS[d.blocked][1]
	if g.note!="": guide=g.note
	txt(guide,615,y-1,17,MUTED,body,560,HORIZONTAL_ALIGNMENT_RIGHT)
	paragraph(incident.scene,104,y+24,1073,23 if large else 20)
	var row=510 if large else 536
	for i in 3: response_card(i,incident.cards[d.order[i]][0],row,121 if large else 95)
	if d.copy_used:
		txt("Copy on card "+str(d.copy_slot+1) if d.copy_slot>=0 else "Copy used",106,662,16,GOLD if d.copy_slot>=0 else MUTED,heavy)
	else:
		button("copy","Copy  ·  1 use",105,649,151,44)
	if not d.advice_used:
		button("assist","Call Dystenvia",268,649,164,44)
	else: center("Call used",268,661,164,16,MUTED)
	quiet("walk","Search room",455,650,143)
	quiet("history","History",600,650,108)
	quiet("rules","How to play",709,650,141)
	if g.chosen>=0:
		button("confirm","Play card "+str(g.chosen+1)+"   ›",955,647,220,48,true)
	else:
		txt("Select a card",933,660,18,MUTED,body,240,HORIZONTAL_ALIGNMENT_RIGHT)

func response_card(i,label,y,h):
	var x=104+361*i
	var w=350
	var id="pick"+str(i)
	var dim=g.file.data.blocked==i
	var active=i==g.chosen
	var over=hover==id
	var c=GOLD if active or over else MUTED
	if not dim: targets[id]=Rect2(x,y,w,h)
	if g.file.data.copy_slot==i:
		box(x+5,y-5,w,h,Color("1d302d"),MINT)
		box(x+1,y-1,w,h,INK)
	box(x+2,y+4,w,h,Color("0000009a"))
	box(x,y,w,h,Color("393021") if active else (Color("272927") if over else Color("14191afc")),c if active or over else LINE)
	draw_texture_rect(patina,Rect2(x,y,w,h),true,Color(1,0.95,0.84,0.07))
	box(x,y,3,h,GOLD if active else (ALERT if dim else LINE))
	if dim:
		txt("×",x+17,y+10,23,ALERT,heavy)
		txt("Ruled out by Dystenvia",x+51,y+13,17,MUTED,heavy)
		paragraph(label,x+18,y+44,w-34,16,MUTED)
		return
	box(x+14,y+14,26,26,GOLD if active else Color("393d3b"))
	center(str(i+1),x+14,y+15,26,17,INK if active else PAPER,heavy)
	paragraph(label,x+52,y+10,w-66,20 if g.options.large_text else 18,PAPER)
	if active:
		line(x+1,y+h-2,x+w-1,y+h-2,GOLD,2)
		corners(x-2,y-2,w+4,h+4,GOLD)

func receipt(d,incident):
	var r=d.result
	var card=incident.cards[r.rank]
	var y=417 if g.options.large_text else 451
	var color=[MINT,GOLD,ALERT][r.rank]
	txt(Rules.LABELS[r.rank].to_upper()+"   /   "+incident.title.to_upper(),106,y,17,color,mono,545)
	var shield="Copy expired   −%d     "%r.shield if r.shield else ("Copy expired     " if r.copied else "")
	txt(shield+"You +%d     %s +%d"%[r.player_gain,who.capitalize(),r.witness_gain],630,y,17,PAPER,heavy,544,HORIZONTAL_ALIGNMENT_RIGHT)
	txt(card[0],105,y+32,23,PAPER,heavy,1057)
	paragraph(card[1],105,y+74,1066,23 if g.options.large_text else 20)
	var tip="Best defense   /   "+incident.cards[0][0] if r.rank!=0 else "Recording secured. You can review it in the room."
	if r.outcome=="tie": tip="Scores roll back for a tiebreaker. Another tie loses this interview."
	if r.outcome=="loss": tip="Your signal broke. Earlier statements are safe."
	if r.outcome=="loss" and r.player==r.enemy: tip="Second tie. "+who.capitalize()+" refused to sign. Retry this interview."
	if r.outcome=="win": tip=who.capitalize()+" reached the limit and must sign."
	line(106,630,1175,630)
	txt(tip,106,659,18,color,body,813)
	var next={"win":"Take statement","loss":"See report","tie":"New incident","continue":"Next round"}
	button("next",next[r.outcome]+"   ›",960,645,215,49,true)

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


func compare_evidence():
	shade_bottom()
	txt("OBSERVATION BOOTH     /     DYSTENVIA",141,479,17,MINT,mono)
	txt("Paper    "+Story.paper_note(who),141,520,22,PAPER,heavy,965)
	txt("Audio    "+Story.tape_note(who),141,557,22,PAPER,heavy,965)
	button("challenge","Question the discrepancy",141,619,342,50,true)
	button("chat","Talk over intercom",499,619,262,50)
	button("return","Back to room",778,619,212,50)

func recovery():
	shade_bottom()
	txt("Restore the recording",137,503,28,PAPER,heavy)
	txt(g.note if g.note!="" else "Two copies may be compromised. Which source do you trust?",137,554,19,GOLD)
	for i in 3:
		button(["unknown","live","restore"][i],["Unmarked drive","Live infected server","Verified offline archive"][i],137+i*297,608,282,50)
	quiet("back","Back",1036,609,111)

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
		if i==2 and not unlocked:
			box(175,y,216,59,INK,LINE)
			center("Amend   /   Locked",175,y+18,216,17,MUTED)
		else:
			button(id,FINAL[id],175,y,216,59,id=="amend")
		txt(options[i],420,y+15,19,PAPER,body,676)
	line(176,525,1100,525)
	button("records","Review evidence",175,561,216,47)
	txt("You can revisit this decision after the ending.",420,575,17,MUTED)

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
		"copy":["Back up card %d?"%(g.chosen+1),"If you play this card, Copy blocks up to 2 Corruption. The backup expires at the end of this round, even if you play a different card. You only get one Copy per interview.","use_copy","Use Copy"]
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
		["Read the incident. Click a defense, then Play card.","The safest response adds 1 Corruption to you and 4 to her. A partial defense gives you 2 each. An unsafe choice gives you 4 and her 1."],
		["Stay below 12. Get her to 12 to force a signature.","If you both break, the lower total wins. A tie rolls the scores back. A second tie loses the interview."],
		["Copy and the intercom each work once per interview.","Select a card, then Copy to block up to 2 damage on it this round. Call Dystenvia to rule out the worst option. Strong defenses secure a tape."]]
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
	var scene=Incidents.CASES[who][r.incident]
	var card=scene.cards[r.rank]
	txt("ROUND %02d    /    %s"%[r.number,Rules.LABELS[r.rank].to_upper()],333,192,17,GOLD,mono)
	txt(scene.title,333,231,24,PAPER,heavy)
	paragraph(card[0],333,280,605,20)
	paragraph(card[1],333,350,605,18,MUTED)
	txt("You +%d      %s +%d      Shield %d"%[r.player_gain,who.capitalize(),r.witness_gain,r.shield],333,452,18,GOLD)
	if g.history_page+1<entries.size(): button("older","Earlier round",333,503,191)
	if g.history_page>0: button("recent","Later round",746,503,201)
	center("%d / %d"%[g.history_page+1,entries.size()],539,511,202,17,MUTED)

