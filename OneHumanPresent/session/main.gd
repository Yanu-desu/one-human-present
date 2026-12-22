extends Node3D

# Interrogation is the scene root. _ready() adds the room, HUD, cards and audio at runtime.
const CaseFile=preload("res://session/case.gd")
const Rules=preload("res://rules/defense.gd")
const Story=preload("res://story/story.gd")
const Room=preload("res://room/room.gd")
const Screen=preload("res://ui/console.gd")
const NAMES={"chair":"Interview chair","tape_deck":"Tape deck","manifest":"Paper manifest","dystenvia":"Intercom"}
# CaseFile owns saved progress. The other objects display it and handle interaction.
var file=CaseFile.new()
var room=Room.new()
var hud=Screen.new()
var hand=preload("res://room/hand.gd").new()
# mode selects the current screen. overlay opens a menu without losing that screen.
var mode="home"
var overlay=""
var chosen=-1
var standing=false
var focus=""
# A cue selects a conversation. The index points to the current line within it.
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
# Separate players let a recording continue while a button or card makes a sound.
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
var start_duel=false
var reconnect=0.0
var remote=false
const RADIO="Observation booth"

#region Startup, saved preferences and audio
func _ready():
	# Verification uses a separate save so it cannot overwrite the current case.
	testing="--verify" in OS.get_cmdline_user_args()
	if testing: file.path="user://blackout-test-%d.case"%OS.get_process_id()
	else:
		if prefs.load("user://blackout.cfg")!=OK and prefs.load("user://ashfall.cfg")!=OK: prefs.load("user://settings.cfg")
		muted=prefs.get_value("options","muted",false)
		reduced=prefs.get_value("options","reduced",false)
		for key in options:
			var v=prefs.get_value("options",key,options[key])
			if typeof(v)==typeof(options[key]):
				options[key]=clampi(v,0,100) if v is int else v
		saved=file.restore()
	# Keep the HUD above the film effect so the shader only covers the 3D view.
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
	hand.game=self
	add_child(hand)
	for id in ["bunker","gate","print","card","mim","sable","vesper","step","success","failure","deal"]:
		sounds[id]=load("res://story/"+id+".wav")
	for node in [ambience,tape,sfx,speech]: add_child(node)
	# Filter remote speech to sound like it comes through the booth intercom.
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

#endregion

#region Frame updates and focus changes
func _process(dt):
	clock+=dt
	if reconnect>0:
		reconnect=maxf(0,reconnect-dt) if mode=="desk" and not reduced else 0.0
		if reconnect==0: room.set_witness(file.who())
	if mode=="dialogue" and overlay=="":
		line_time+=dt
		if speech_time>0.0:
			speech_time-=dt
			room.set_mouth_level(speech.sample_mouth(dt))
			if speech_time<=0.0: room.set_speaker("")
		# Wait for both the reading timer and any recorded audio before moving on.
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

#endregion

#region Screen transitions, overlays and mouse capture
func cancel():
	chosen=-1
	note=""

# Only free walking captures the mouse. Menus and guided exploration need a cursor.
func sync_pointer():
	var walk=mode=="walk" and free_walk and overlay.is_empty()
	room.set_active(walk and not testing)
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if walk and not testing else Input.MOUSE_MODE_VISIBLE
	hud.hover=""
	hud.key_focus=""


# Pause playback while a menu covers the interview, then resume the same line.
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

# Leave the old screen, clear transient selections and sync the cast and music.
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

# Translate the round result or story cue into an expression for the witness.
func reaction():
	var mood="idle"
	if mode=="desk" and file.data.phase=="result":
		var r=file.data.result
		var diff=r.get("player_gain",0)-r.get("witness_gain",0)
		if r.outcome=="replica": mood="uncanny"
		elif r.outcome=="win": mood="broken"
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


#endregion

#region Start or resume a case
func open_home():
	standing=false
	free_walk=false
	room.set_seated(true)
	tape.stop()
	scene("home")

func new_case():
	file.fresh(start_duel)
	saved=true
	resume_case()

# A saved dialogue bookmark takes priority over the start of the current phase.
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

#endregion

#region Dialogue, voice playback and camera shots
func say(id,start=0):
	match id:
		"passage": dialogue=[
			["You","Past the service door, the wall is covered in pencil marks. Every mark has a date and a height."],
			["Dystenvia","I used to stand on my toes for those. Check behind the loose brick."],
			["You","A copy of the gate tape. Two sets of fingerprints in the dust."]]
		"final": dialogue=Story.final_lines()
		"ending": dialogue=Story.ending(file.data.ending)
		_: dialogue=Story.case_lines(file.who(),id)
	if file.data.has("duel"):
		var b=file.data.duel
		if id=="tutorial" and file.who()=="iona":
			dialogue=[
				["Dystenvia","Two terminals answered when I called this room. Save some strength."],
				["Dystenvia","Keep your Corruption below twelve. Pick a card, then strike, guard, bluff or give it away."],
				["Dystenvia","You keep the cards you don't play. Give her something nasty if you get the chance."]]
		if id=="ending" and file.hidden_record():
			dialogue=dialogue.duplicate()
			dialogue.append(["Printer","Recovered interview. Clerk 02 requested that her identity be removed from the count."])
			dialogue.append(["Dystenvia","That was my signature. I thought if there was only one place left, you would take it."])
		if id=="victory" and not b.signals.is_empty():
			dialogue=dialogue.duplicate()
			dialogue.append(["Dystenvia","I found another entry in your file. "+Rules.Duel.STORIES[b.signals[-1]]])
	cue=id
	index=clampi(start,0,dialogue.size()-1)
	scene("dialogue")
	begin_line()
	if id=="victory": sound("print")


func in_prologue():
	return mode=="dialogue" and file.who()=="iona" and cue=="intro" and index<dialogue.size()-1

# Start the voice, frame the speaker and save the line for Continue.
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
	# Estimate speaking time from the caption when there is no recorded take.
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

# Advance one line or finish the cue. Skipping still records the visit.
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

#endregion

#region Deal cards and investigate the room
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

# Both guided navigation and free walking use the same evidence checks.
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

#endregion

#region Case reports and campaign progression
func finish_case():
	sit(true)
	file.sign()
	scene("report")


func continue_campaign():
	if file.next_id()=="":
		file.phase("final")
		resume_case()
	elif file.launch(): resume_case()

#endregion

#region Card confirmation and feedback
# Let CaseFile validate and score the choice before moving the card to the desk.
func submit(lane=-1):
	if chosen<0 or not file.resolve(chosen,lane): return
	hand.place(chosen)
	speech.finish()
	reaction()
	var r=file.data.result
	sound("success" if r.outcome=="win" else ("failure" if r.outcome=="loss" else "print"))
	cancel()
	sync_pointer()

#endregion

#region Menu and gameplay actions
func toggle_fullscreen():
	var fullscreen=DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if fullscreen else DisplayServer.WINDOW_MODE_FULLSCREEN)


# HUD buttons and keyboard shortcuts send the same action IDs here.
func action(id):
	if id.is_empty() or (reconnect>0 and mode=="desk"): return
	# Dismiss the topmost menu or interaction before opening the pause menu.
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
		# An open overlay consumes input so clicks cannot reach the screen underneath.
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
	# The same action can mean different things on different screens.
	match mode:
		"briefing":
			if id=="continue":
				file.phase("opening")
				say("intro")
		"home":
			if id in ["new","duel"]:
				start_duel=id=="duel"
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
			if id=="passage" and file.data.won and file.data.has("duel") and "Emergency Exit" in file.data.duel.signals:
				room.point_at("manifest")
				say("passage")
			elif id=="use": interact(room.nearby())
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
			# Keep the result visible until Next advances the case.
			if d.phase=="result":
				if id=="next":
					var replica=d.result.outcome=="replica"
					file.advance()
					resume_case()
					if replica and not reduced:
						reconnect=0.68
						room.actors[room.witness].visible=false
					if mode=="desk": sound("deal")
				return
			if id in ["pick0","pick1","pick2"]:
				var spot=id.right(1).to_int()
				if d.blocked==spot or (d.has("duel") and not Rules.Duel.available(d,spot)): return
				chosen=-1 if chosen==spot else spot
				if d.has("duel"):
					var b=d.duel
					room.set_reaction("idle" if chosen<0 else ("pleased" if b.challenge or b.returning else "alarmed"))
				hud.hover=""
				hud.key_focus=""
				sound("card")
				note=""
			elif id=="confirm": submit()
			# A lane click commits the selected card and sets its landing position.
			elif id in ["lane0","lane1","lane2","lane3"]: submit(id.right(1).to_int())
			elif id=="copy" and not d.copy_used and not (d.has("duel") and d.duel.jam):
				if chosen<0: tell("Choose a card first, then click Copy to protect it this round.")
				else: window("copy")
			elif id=="ransom":
				if file.ransom(): cancel()
				else: tell("You cannot afford this payment.")
			elif id=="assist" and file.ask_overseer():
				if d.has("duel"):
					var b=d.duel
					var msg="She will challenge a bluff." if b.challenge else "She will let a bluff pass."
					if b.fake>=0: msg="Slot %d holds a forgery."%(b.fake+1)
					if b.locks: msg="She will release the locks." if b.honest else "She will keep the cards."
					if b.reads:
						b.exposed=2
						msg="Mim intercepted us. Avoid "+str(b.reads[0]+1)+(" and "+str(b.reads[1]+1) if b.reads.size()>1 else "")+"."
					b.warning=msg
					file.checkpoint()
					return
				if chosen==d.blocked: chosen=-1
				speech.bus=RADIO
				speech.start_line(Story.RADIO_WARNINGS[d.blocked])
				note=""
			elif id=="walk": roam()
			elif id=="free": roam(true)

#endregion

#region Mouse and keyboard shortcuts
func _input(event):
	if not hud.g: return
	# During verification the suite positions the pointer, independent of the desktop mouse.
	if event is InputEventMouseMotion and not testing and Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED:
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

	# Block gameplay shortcuts while a menu is open.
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
			"home": action("continue" if saved and not file.imported else "duel")
			"failed": action("new")
			"compare": action("challenge")
			"report": action("advance")
			"credits": action("return")

#endregion
