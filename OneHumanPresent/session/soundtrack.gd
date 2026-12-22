extends Node
## All four loops start together so changes of witness stay on the same beat.
const IDS=["iona","mim","sable","vesper"]
const LEVELS={"card":-3.0,"gate":-3.0,"print":-5.0,"deal":-8.0,"success":-5.0,"failure":-5.0,"step":-12.0}
var weights=[0.0,0.0,0.0,0.0]
var tracks=[]
var selected=0
var duck=1.0
var music=80
var effects=80
var clues=100
var last_pos=Vector3.ZERO
var walked=0.0
var foot=AudioStreamPlayer.new()
var sting=AudioStreamPlayer.new()
var host

func attach(game):
	host=game
	for id in IDS:
		var track=AudioStreamPlayer.new()
		add_child(track)
		track.stream=load("res://story/score_"+id+".wav")
		track.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
		track.stream.loop_end=roundi(track.stream.get_length()*track.stream.mix_rate)
		track.volume_db=-80
		tracks.append(track)
		if DisplayServer.get_name()!="headless": track.play()
	add_child(foot)
	add_child(sting)

func select_witness(id):
	selected=IDS.find(id)

func stop():
	for track in tracks: track.stop()
	foot.stop()
	sting.stop()
	set_process(false)

func set_levels(options):
	music=options.music
	effects=options.effects
	clues=options.clues
	host.ambience.volume_db=-12.0+level(effects)
	host.tape.volume_db=LEVELS.gate+level(clues)

func level(value):
	return linear_to_db(maxf(0.00001,value/100.0))

# Route footsteps, clues and result sounds to separate players so they can overlap.
func play(id):
	if DisplayServer.get_name()=="headless": return
	var player=host.sfx
	if id=="gate": player=host.tape
	if id=="step": player=foot
	if id in ["success","failure"]: player=sting
	player.stream=host.sounds[host.file.who()] if id=="gate" and host.file.who()!="iona" else host.sounds[id]
	player.volume_db=LEVELS[id]+level(clues if id=="gate" else effects)
	player.play()

# Use distance walked to time footsteps and ignore large jumps between camera stops.
func _process(dt):
	if not host or tracks.is_empty(): return
	var at=host.room.cam.position
	if host.mode=="walk" and host.overlay=="" and not host.testing:
		var dist=last_pos.distance_to(at)
		if dist<0.5:
			walked+=dist
			if walked>0.77:
				walked-=0.77
				foot.pitch_scale=1.03 if foot.pitch_scale<=1 else 0.97
				play("step")
	else: walked=0.0
	last_pos=at
	# Lower the music under recordings, speech and menus.
	var desired=0.26 if host.tape.playing else (0.42 if host.speech.playing and host.options.voices>0 else (0.54 if host.overlay!="" else 1.0))
	duck=move_toward(duck,desired,dt*(5.0 if desired<duck else 1.5))
	for i in tracks.size():
		weights[i]=move_toward(weights[i],1.0 if i==selected else 0.0,dt/1.7)
		tracks[i].volume_db=-7.0+level(music*weights[i]*duck)

