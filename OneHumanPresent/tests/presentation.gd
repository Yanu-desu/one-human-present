extends RefCounted

const Story=preload("res://story/story.gd")
const Speech=preload("res://session/speech.gd")

# Check the spoken lines and recording coverage across the cast.
func check_cast(suite):
	var lines=Story.final_lines()
	lines.append_array(Story.RADIO_WARNINGS)
	for cue in Story.SCENES:
		for who in Story.CASES:
			lines.append_array(Story.case_lines(who,cue))
	for ending in Story.ENDINGS: lines.append_array(Story.ending(ending))
	var seen={}
	var roles={}
	for line in lines:
		var path=Speech.path_for(line)
		if line[0] not in Speech.CAST:
			suite.check(path=="","Nonverbal caption stays silent")
			continue
		if seen.has(path):
			suite.check(seen[path]==line,"Same voice and caption for repeated take")
			continue
		seen[path]=line
		roles[line[0]]=true
		var wav=load(path) as AudioStreamWAV if ResourceLoader.exists(path) else null
		suite.check(wav!=null and wav.format==AudioStreamWAV.FORMAT_16_BITS and not wav.stereo and wav.mix_rate==24000 and wav.get_length()>0.5,"Playable PCM speech for "+path)
	suite.check(roles.size()==6 and seen.size()==104,"Six roles and 104 unique spoken lines")

# Exercise playback and framing, adding visual checks when rendering is available.
func run(g,suite):
	check_cast(suite)
	var graphical=not suite.review.is_empty()
	g.options.large_text=false
	g.new_case()
	g.action("continue")
	suite.check(g.room.shot=="guide" and g.speech.available and g.speech.duration>1.0,"Voice and framing for Dystenvia")
	var peak=0.0
	for value in g.speech.envelope: peak=maxf(peak,value)
	suite.check(peak>0.1 and g.speech.envelope.size()>=int(g.speech.duration*49),"Mouth envelope follows decoded voice")
	if graphical:
		await g.get_tree().create_timer(0.7).timeout
		suite.check(g.speech.playing and g.speech.progress()>0.0,"Real playback clock advances")
		await suite.shot("cinema-guide")
	g.action("continue")
	suite.check(not g.speech.available and g.room.shot=="wide","No synthetic speech on printer output")
	g.action("continue")
	var take=g.speech.current_id
	suite.actions(["menu","home"])
	suite.check(not g.speech.playing and not g.speech.available,"Returning to the title stops the line")
	suite.reload_exact()
	suite.check(g.mode=="dialogue" and g.index==2 and g.speech.current_id==take and take!="","Resume the player's line")
	var last=g.dialogue.size()-1
	for i in range(g.index,last): g.action("continue")
	suite.check(g.room.shot=="witness" and g.index==last and not g.room.actors[1].visible,"Camera follows Iona")
	if graphical:
		await g.get_tree().create_timer(0.75).timeout
		await suite.shot("cinema-iona")
		suite.keypress(KEY_V)
		suite.check(g.line_time==0.0 and g.speech.playing and g.index==last,"V replays the spoken line")
		await suite.click("previous")
	else:
		suite.actions(["revoice","previous"])
	suite.check(g.index==last-1 and g.room.shot=="guide" and g.room.actors[1].visible,"Back up one line")
	g.action("continue")
	g.action("menu")
	# Keep a reference time to detect dialogue advancing behind a menu.
	var paused_time=g.line_time
	if graphical:
		suite.check(g.speech.stream_paused,"Pause voice in a menu")
		await suite.click("feedback")
		await suite.click("fb_d1")
	else:
		suite.actions(["feedback","fb_d1"])
	suite.actions(["fb_c2","fb_focus1"])
	suite.check(g.overlay=="feedback" and g.feedback.answers.size()==3 and not g.feedback.saved,"Collect local answers before save")
	await suite.shot("feedback")
	g.action("fb_save")
	suite.check(g.feedback.saved and g.feedback._path=="user://verification-feedback.jsonl","Explicit save to isolated feedback file")
	g.action("back")
	suite.check(g.overlay=="menu" and g.line_time==paused_time,"Feedback preserves the paused conversation")
	suite.actions(["settings","voices-","cinema"])
	suite.check(g.options.voices==80 and g.room.shot=="desk","Separate voice level and fixed camera")
	suite.actions(["voices+","cinema","back","back"])
	suite.check(g.room.shot=="witness" and not g.speech.stream_paused,"Restore camera and audio")
	if graphical: suite.keypress(KEY_A)
	else: g.action("auto")
	suite.check(g.options.auto,"Enable auto-advance")
	g.line_time=g.advance_time+0.1
	if graphical:
		g._process(0.01)
		suite.check(g.cue=="intro","Auto-advance waits for the voice")
	g.speech.stop()
	g._process(0.01)
	suite.check(g.cue=="tutorial" and g.index==0,"Auto-advance enters tutorial")
	suite.check(g.remote and g.speech.bus==g.RADIO and not g.room.actors[1].visible,"Overseer speaks from the booth")
	await suite.shot("overseer")
	suite.actions(["auto","skip"])
	suite.check(not g.options.auto and g.mode=="desk" and not g.file.data.has("bookmark") and not g.speech.available,"Return control at the desk")

