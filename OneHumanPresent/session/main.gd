extends Node3D

const CaseFile=preload("res://session/case.gd")
const Rules=preload("res://rules/defense.gd")
const Story=preload("res://story/story.gd")
const Room=preload("res://room/room.gd")
const Screen=preload("res://ui/console.gd")
const NAMES={"chair":"Interview chair","tape_deck":"Tape deck","manifest":"Paper manifest","dystenvia":"Intercom"}
var file=CaseFile.new()
var room=Room.new()
var hud=Screen.new()
var mode="home"
var overlay=""
var chosen=-1
var standing=false
var focus=""
var dialogue=[]
var cue=""
var index=0
var note=""
var note_until=0.0
var clock=0.0
var prefs=ConfigFile.new()
var muted=false
var reduced=false
var saved=false
var testing=false
var tape=AudioStreamPlayer.new()
var ambience=AudioStreamPlayer.new()
var sfx=AudioStreamPlayer.new()
var sounds={}
var speech_time=0.0
var tape_live=false
var audio=preload("res://session/soundtrack.gd").new()
var options={"music":80,"effects":80,"clues":100,"voices":90,"auto":false,"cinema":true,"markers":true,"large_text":false,"grain":true}
var speech=preload("res://session/speech.gd").new()
var feedback=preload("res://ui/feedback.gd").new()
var line_time=0.0
var advance_time=0.0
var shade=ColorRect.new()
var mode_since=0.0
var free_walk=false
var parent_menu=""
var history_page=0
var remote=false
const RADIO="Observation booth"

func _ready():
	testing="--verify" in OS.get_cmdline_user_args()
	if testing: file.path="user://blackout-test.case"
	else:
		if prefs.load("user://blackout.cfg")!=OK and prefs.load("user://ashfall.cfg")!=OK: prefs.load("user://settings.cfg")
		muted=prefs.get_value("options","muted",false)
		reduced=prefs.get_value("options","reduced",false)
		for key in options:
			var v=prefs.get_value("options",key,options[key])
			if typeof(v)==typeof(options[key]):
				options[key]=clampi(v,0,100) if v is int else v
		saved=file.restore()
	add_child(room)
	var layer=CanvasLayer.new()
	add_child(layer)
	shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	shade.size=Vector2(1280,720)
	var film=ShaderMaterial.new()
	film.shader=preload("res://ui/glass.gdshader")
	shade.material=film
	layer.add_child(shade)
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.g=self
	for id in ["bunker","gate","print","card","mim","sable","vesper","step","success","failure","deal"]:
		sounds[id]=load("res://story/"+id+".wav")
	for node in [ambience,tape,sfx,speech]: add_child(node)
	if AudioServer.get_bus_index(RADIO)==-1:
		var radio=AudioServer.bus_count
		AudioServer.add_bus()
		AudioServer.set_bus_name(radio,RADIO)
		var low=AudioEffectLowPassFilter.new()
		low.cutoff_hz=4200
		var high=AudioEffectHighPassFilter.new()
		high.cutoff_hz=280
		AudioServer.add_bus_effect(radio,low)
		AudioServer.add_bus_effect(radio,high)
	var loop=sounds.bunker
	loop.loop_mode=AudioStreamWAV.LOOP_FORWARD
	loop.loop_end=roundi(loop.get_length()*loop.mix_rate)
	ambience.stream=loop
	ambience.volume_db=-6
	if DisplayServer.get_name()!="headless": ambience.play()
	add_child(audio)
	audio.attach(self)
	apply_prefs()
	open_home()
	if testing: call_deferred("run_checks")

func apply_prefs():
	AudioServer.set_bus_mute(0,muted or testing)
	room.set_reduced_motion(reduced)
	shade.visible=options.grain
	audio.set_levels(options)
	speech.volume_db=audio.level(options.voices)
	if not testing:
		prefs.set_value("options","muted",muted)
		prefs.set_value("options","reduced",reduced)
		for key in options: prefs.set_value("options",key,options[key])
		prefs.save("user://blackout.cfg")

func sound(id):
	audio.play(id)

func run_checks():
	var tests=load("res://tests/check.gd").new()
	await tests.run(self)

func _process(dt):
	clock+=dt
	if mode=="dialogue" and overlay=="":
		line_time+=dt
		if speech_time>0.0:
			speech_time-=dt
			room.set_mouth_level(speech.sample_mouth(dt))
			if speech_time<=0.0: room.set_speaker("")
		if options.auto and line_time>=advance_time and not speech.playing and not tape.playing:
			speak()
	if tape_live!=tape.playing:
		tape_live=tape.playing
		room.set_tape_playing(tape_live)
	if mode=="walk" and overlay.is_empty(): focus=room.nearby()
	if clock>=note_until: note=""
	hud.queue_redraw()

func _notification(what):
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_inside_tree() and mode in ["walk","dialogue"] and overlay=="" and not testing:
		window("menu")

func cancel():
	chosen=-1
	note=""

func sync_pointer():
	var walk=mode=="walk" and free_walk and overlay.is_empty()
	room.set_active(walk and not testing)
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if walk and not testing else Input.MOUSE_MODE_VISIBLE
	hud.hover=""
	hud.key_focus=""


func window(value):
	if value!="menu" and overlay in ["","menu"]:
		parent_menu=overlay
	if value=="feedback": feedback.open_for(file.who(),testing)
	if value=="history": history_page=0
	overlay=value
	if mode=="desk" and speech.available:
		speech.stream_paused=not value.is_empty()
	if mode=="dialogue":
		speech.stream_paused=not value.is_empty()
		tape.stream_paused=not value.is_empty()
		if value!="":
			room.set_speaker("")
		elif speech_time>0.0:
			room.set_speaker("" if remote else dialogue[index][0])
	sync_pointer()

func scene(value):
	if mode=="desk" and speech.available: speech.finish()
	if mode=="dialogue":
		speech.finish()
		tape.stream_paused=false
		tape.stop()
		room.set_mouth_level(-1.0)
	mode=value
	mode_since=clock
	overlay=""
	cancel()
	room.set_witness(file.who())
	if mode!="dialogue": room.set_prologue(false)
	audio.select_witness(file.who())
	reaction()
	if mode!="dialogue":
		room.set_speaker("")
		room.set_shot("desk")

	room.set_priority("")
	if mode=="desk" and file.data.copy_slot!=file.data.blocked: chosen=file.data.copy_slot
	sync_pointer()

func reaction():
	var mood="idle"
	if mode=="desk" and file.data.phase=="result":
		var r=file.data.result
		var diff=r.get("player_gain",0)-r.get("witness_gain",0)
		if r.outcome=="win": mood="broken"
		elif r.outcome=="loss" or diff>0: mood="pleased"
		elif diff<0: mood="alarmed"
	elif mode=="dialogue":
		if cue in ["challenge","replay","final","ending"]: mood="uncanny"
		elif cue=="victory": mood="broken"
		elif cue=="loss": mood="pleased"
	elif mode=="compare": mood="uncanny"
	room.set_reaction(mood)

func sit(value):
	if standing==value:
		standing=not value
		room.set_seated(value)


func open_home():
	standing=false
	free_walk=false
	room.set_seated(true)
	tape.stop()
	scene("home")

func new_case():
	file.fresh()
	saved=true
	resume_case()

func resume_case():
	var d=file.data
	sit(d.phase!="walk")
	if d.has("bookmark"):
		var mark=d.bookmark
		if d.phase=="walk": room.point_at(CaseFile.WALK_TARGETS[mark.cue])
		say(mark.cue,mark.index)
		return
	match d.phase:
		"briefing": scene("briefing")
		"opening": say("intro")
		"deal","result": scene("desk")
		"victory","loss","final","ending": say(d.phase)
		"break","walk": scene(d.phase)
		"closed": scene("report")
		"choice","credits": scene(d.phase)

func say(id,start=0):
	match id:
		"final": dialogue=Story.final_lines()
		"ending": dialogue=Story.ending(file.data.ending)
		_: dialogue=Story.case_lines(file.who(),id)
	cue=id
	index=clampi(start,0,dialogue.size()-1)
	scene("dialogue")
	begin_line()
	if id=="victory": sound("print")


func in_prologue():
	return mode=="dialogue" and file.who()=="iona" and cue=="intro" and index<dialogue.size()-1

func begin_line():
	var entry=dialogue[index]
	var speaker=entry[0]
	room.set_prologue(in_prologue())
	remote=speaker=="Dystenvia" and not in_prologue()
	speech.bus=RADIO if remote else "Master"
	tape.stop()
	line_time=0.0
	room.set_speaker("" if remote else speaker)
	speech.start_line(entry)
	room.set_mouth_level(0 if speech.available else -1.0)
	speech_time=speech.duration+0.06 if speech.available else clampf(entry[1].length()/21.0,0.75,4.0)
	advance_time=maxf(speech_time+0.55,clampf(entry[1].length()/17.0,1.8,7.5))
	frame_speaker()
	if cue in ["tape_saved","replay"] and index==0: sound("gate")
	if speaker=="Printer": sound("print")
	var mark={"cue":cue,"index":index}
	if file.data.get("bookmark")!=mark:
		file.data.bookmark=mark
		file.checkpoint()

func frame_speaker():
	var speaker=dialogue[index][0]
	var shot="wide"
	if speaker.to_lower()==file.who(): shot="witness"
	elif speaker=="Dystenvia": shot="guide" if not remote else "desk"
	room.set_shot(shot if options.cinema else "desk")

func replay_voice():
	if mode!="dialogue" or not speech.available: return
	begin_line()

func speak(skip=false):
	index+=1
	if index<dialogue.size() and not skip:
		begin_line()
		return
	file.data.erase("bookmark")
	if cue in ["tape_saved","replay"]: tape.stop()
	file.visit(cue)
	match cue:
		"intro":
			if skip: enter_deal()
			else: say("tutorial")
		"tutorial": enter_deal()
		"victory":
			file.phase("break")
			scene("break")
		"loss": scene("failed")
		"recovery": scene("recover")
		"final":
			file.phase("choice")
			scene("choice")
		"ending":
			file.finish_ending()
			scene("credits")
		_: scene("walk")

func enter_deal():
	if file.data.won: return
	sit(true)
	file.phase("deal")
	scene("desk")
	sound("deal")

func roam(free=false):
	free_walk=free
	file.phase("walk")
	sit(false)
	if not free_walk: room.point_at("chair")
	scene("walk")

func tell(text):
	note=text
	note_until=clock+3.5

func interact(id):
	var d=file.data
	match id:
		"chair":
			if d.won:
				sit(true)
				file.phase("break")
				scene("break")
			else: enter_deal()
		"tape_deck":
			if CaseFile.GATE in d.archive:
				say("replay" if d.heard else "tape_saved")
			elif d.won: say("recovery")
			else: say("tape_missing")
		"manifest":
			say("manifest")
		"dystenvia":
			if d.heard and d.manifest and not d.challenged: scene("compare")
			else: say("dystenvia")

func finish_case():
	sit(true)
	file.sign()
	scene("report")


func continue_campaign():
	if file.next_id()=="":
		file.phase("final")
		resume_case()
	elif file.launch(): resume_case()

func submit():
	if chosen<0 or not file.resolve(chosen): return
	speech.finish()
	reaction()
	var r=file.data.result
	sound("success" if r.outcome=="win" else ("failure" if r.outcome=="loss" else "print"))
	cancel()
	sync_pointer()

func toggle_fullscreen():
	var fullscreen=DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if fullscreen else DisplayServer.WINDOW_MODE_FULLSCREEN)


func action(id):
	if id.is_empty(): return
	if id=="back":
		if overlay!="":
			window("" if overlay=="menu" else parent_menu)
		elif mode=="walk" and free_walk:
			free_walk=false
			sync_pointer()
		elif chosen!=-1: cancel()
		elif mode=="records": scene("report")
		elif mode in ["recover","compare"]: scene("walk")
		elif mode!="home": window("menu")
		return
	if overlay!="":
		if overlay=="feedback":
			feedback.action(id)
			return
		if overlay=="import":
			if id=="accept":
				file.imported=false
				file.checkpoint()
				resume_case()
			return
		if overlay=="replace":
			if id=="new": new_case()
			return
		if overlay=="copy":
			if id=="use_copy" and file.use_copy(chosen):
				sound("card")
				window("")
			return
		if overlay=="settings":
			if id=="fullscreen":
				toggle_fullscreen()
				return
			for channel in ["music","effects","clues","voices"]:
				if id in [channel+"+",channel+"-"]:
					options[channel]=clampi(options[channel]+(10 if id.ends_with("+") else -10),0,100)
					apply_prefs()
					if channel=="effects": sound("card")
					return
			if id in ["markers","large_text","grain","auto","cinema"]:
				options[id]=not options[id]
				if id=="cinema" and mode=="dialogue": frame_speaker()
				apply_prefs()
			if id=="mute":
				muted=not muted
				apply_prefs()
			if id=="motion":
				reduced=not reduced
				apply_prefs()
			return
		if overlay=="history":
			if id=="older": history_page=mini(history_page+1,maxi(0,file.data.history.size()-1))
			elif id=="recent": history_page=maxi(0,history_page-1)
			return
		if overlay=="menu":
			if id in ["rules","settings","history","feedback","file"]: window(id)
			if id=="home": open_home()
			if id=="quit": get_tree().quit()
		return
	if mode!="home" and id in ["menu","file","rules","history","feedback"]:
		window(id)
		return
	match mode:
		"briefing":
			if id=="continue":
				file.phase("opening")
				say("intro")
		"home":
			if id=="new":
				if saved and not file.imported: window("replace")
				else: new_case()
			elif id=="continue" and saved:
				if file.imported: window("import")
				else: resume_case()
			elif id=="settings": window("settings")
			elif id=="quit": get_tree().quit()
		"failed":
			if id=="new":
				file.retry()
				resume_case()
			elif id=="home": open_home()
		"report":
			if id=="advance": continue_campaign()
			elif id=="walk": roam()
			elif id=="home": open_home()
			elif id=="records": scene("records")
		"records":
			if id.begins_with("visit_") and file.review(id.trim_prefix("visit_")): roam()
			elif id=="return": scene("report")

		"choice":
			if id=="records":
				file.phase("closed")
				scene("records")
			elif file.decide(id): resume_case()
		"credits":
			if id=="home": open_home()
			elif id=="return":
				file.phase("choice")
				scene("choice")
		"dialogue":
			if id in ["continue","skip"]: speak(id=="skip")
			elif id=="revoice": replay_voice()
			elif id=="previous" and index>0:
				index-=1
				begin_line()
			elif id=="auto":
				options.auto=not options.auto
				advance_time=maxf(advance_time,line_time+1.0)
				apply_prefs()
			elif id=="listen" and cue in ["tape_saved","replay"]:
				speech.stop()
				room.set_speaker("")
				speech_time=0.0
				sound("gate")
				advance_time=line_time+3.8
		"break":
			if id=="walk": roam()
			elif id=="free": roam(true)
			elif id=="continue":
				if file.data.won: finish_case()
				else: enter_deal()
		"walk":
			if id=="use": interact(room.nearby())
			elif id=="free":
				free_walk=true
				sync_pointer()
			elif id.begins_with("go_"):
				var dest=id.trim_prefix("go_")
				if dest in NAMES:
					room.point_at(dest)
					interact(dest)
		"compare":
			if id=="challenge": say("challenge")
			elif id=="chat": say("dystenvia")
			elif id=="return": scene("walk")

		"recover":
			if id=="restore":
				file.archive([CaseFile.GATE])
				say("replay")
			elif id in ["unknown","live"]: tell("Check the source first. Use the verified offline archive.")
		"desk":
			var d=file.data
			if d.phase=="result":
				if id=="next":
					file.advance()
					resume_case()
					if mode=="desk": sound("deal")
				return
			if id in ["pick0","pick1","pick2"]:
				var spot=id.right(1).to_int()
				if d.blocked==spot: return
				chosen=-1 if chosen==spot else spot
				sound("card")
				note=""
			elif id=="confirm": submit()
			elif id=="copy" and not d.copy_used:
				if chosen<0: tell("Choose a card first, then click Copy to protect it this round.")
				else: window("copy")
			elif id=="assist" and file.ask_overseer():
				if chosen==d.blocked: chosen=-1
				speech.bus=RADIO
				speech.start_line(Story.RADIO_WARNINGS[d.blocked])
				note=""
			elif id=="walk": roam()
			elif id=="free": roam(true)

func _input(event):
	if not hud.g: return
	if event is InputEventMouseMotion and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:
		hud.point(event.position)
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_RIGHT:
			action("back")
		elif event.button_index==MOUSE_BUTTON_LEFT and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:
			hud.point(event.position)
			action(hud.hover)
		elif event.button_index==MOUSE_BUTTON_LEFT and mode=="walk" and overlay=="":
			action("use")
	if not event is InputEventKey or not event.pressed or event.echo: return
	var key=event.keycode
	if key==KEY_F11:
		toggle_fullscreen()
		return
	if key==KEY_ESCAPE:
		action("back")
		return
	if key in [KEY_UP,KEY_DOWN,KEY_RIGHT,KEY_LEFT] and (mode!="walk" or not free_walk or overlay!=""):
		hud.navigate(key)
		return
	if key in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER] and hud.key_focus!="" and hud.targets.has(hud.key_focus):
		var target=hud.key_focus
		hud.key_focus=""
		hud.hover=""
		action(target)
		return

	if overlay!="": return
	if mode=="dialogue" and key==KEY_A: action("auto")
	if mode=="dialogue" and key==KEY_V: action("revoice")
	if key==KEY_L and mode not in ["home","briefing"]: action("history")
	if key==KEY_TAB and mode not in ["home","dialogue","briefing"]: window("file")
	if key==KEY_E and mode=="walk": action("use")
	if key==KEY_R and mode in ["desk","break","walk"]: action("free")
	if mode=="desk":
		if key in [KEY_1,KEY_2,KEY_3]: action("pick"+str(key-KEY_1))
		if key==KEY_H: action("assist")
		if key==KEY_C: action("copy")
	if key in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER]:
		match mode:
			"desk": action("next" if file.data.phase=="result" else "confirm")
			"dialogue","break","briefing": action("continue")
			"home": action("continue" if saved and not file.imported else "new")
			"failed": action("new")
			"compare": action("challenge")
			"report": action("advance")
			"credits": action("return")

