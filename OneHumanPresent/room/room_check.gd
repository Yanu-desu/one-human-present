extends SceneTree
func _initialize():
	call_deferred("run")

# Wait for a completed frame before saving a room reference image.
func capture(id,prefix="room-"):
	await RenderingServer.frame_post_draw
	var target=ProjectSettings.globalize_path("res://../Review")
	if "--shadow" in OS.get_cmdline_user_args(): prefix="shadow-"+prefix
	DirAccess.make_dir_recursive_absolute(target)
	root.get_texture().get_image().save_png(target.path_join(prefix+id+".png"))

# Exercise dialogue framing, camera restoration and mouth movement.
func check_cameras(room):
	var desk=room.cam.transform
	room.set_priority("")
	for id in ["iona","mim","sable","vesper"]:
		room.set_witness(id)
		for shot in ["desk","wide","witness","guide"]:
			room.set_shot(shot)
			assert(room.shot_elapsed==room.shot_duration)
			await process_frame
			await process_frame
			var positions=[]
			for actor in [room.witness]:
				var middle=room.heads[actor].global_transform*Vector3(0,-0.009,0.148)
				positions.append(room.cam.unproject_position(middle).round())
				var p=positions.back()
				assert(p.x>=545 and p.x<=730 and p.y>=135 and p.y<=286)
			assert(not room.actors[1].is_visible_in_tree() and room.intercom.is_visible_in_tree())
			print("Camera ",id," ",shot," ",positions)
			if id=="iona": await capture(shot,"shot-")
			elif shot=="witness": await capture(id,"shot-")
			elif shot=="guide": await capture("guide-"+id,"shot-")
		room.set_reaction("broken")
		room.set_shot("witness")
		await process_frame
		await process_frame
		if id=="iona": await capture("broken","shot-")
		room.set_reaction("idle")
	room.set_shot("desk")
	assert(room.cam.transform.is_equal_approx(desk))
	room.set_reduced_motion(false)
	room.set_witness("iona")
	room.set_shot("guide")
	room._update_shot(0.15)
	var view=room.cam.transform
	assert(not view.is_equal_approx(desk))
	room.set_shot("witness")
	assert(room.cam.transform.is_equal_approx(view))
	room._update_shot(1.0)
	assert(room.shot_elapsed==room.shot_duration)
	room.set_speaker("Iona")
	room.set_mouth_level(0.0)
	room._process(0.08)
	var closed=room.mouths[0].scale.y
	room.set_mouth_level(0.95)
	room._process(0.08)
	assert(room.mouths[0].scale.y>closed+0.012)
	room.set_mouth_level(-1.0)
	assert(room.mouth_level==-1.0)
	room.set_speaker("")
	room.set_shot("guide")
	room.set_seated(false)
	view=room.cam.transform
	room.set_shot("witness")
	room._update_shot(1.0)
	assert(room.cam.transform.is_equal_approx(view))
	room.set_seated(true)
	room.set_reduced_motion(true)
	room.set_priority("left")
	assert(room.cam.transform.is_equal_approx(desk))

# Move in small steps so the test exercises the room's movement constraints.
func walk_to(room,goal):
	var delta=goal-room.cam.position
	for step in 160:
		room._step(delta/160.0)
	assert(room.cam.position.distance_to(goal)<0.001)

# Warm up rendering before sampling frame times and draw calls.
func profile_room(room):
	room.set_reduced_motion(false)
	room.set_speaker("Iona")
	for frame in 20: await process_frame
	var times=[]
	var calls=[]
	var start=Time.get_ticks_usec()
	for frame in 72:
		await process_frame
		var end=Time.get_ticks_usec()
		times.append((end-start)/1000.0)
		start=end
		calls.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	times.sort()
	calls.sort()
	print("Desk ",root.get_visible_rect().size," draw calls ",calls[36]," frame median ms ",times[36]," p95 ms ",times[68])

# Build the room alone and choose the requested visual or performance checks.
func run():
	var room=preload("res://room/room.gd").new()
	root.add_child(room)
	room.set_reduced_motion(true)
	room.set_seated(true)
	if "--profile-room" in OS.get_cmdline_user_args():
		await profile_room(room)
		await capture("sample","shadow-")
		quit()
		return
	if "--shadow" in OS.get_cmdline_user_args():
		room.set_prologue(true)
		room.set_shot("guide")
		await process_frame
		assert(room.actors[1].is_visible_in_tree() and not room.intercom.is_visible_in_tree())
		await capture("prologue")
		room.set_prologue(false)
		room.set_shot("desk")
		room.set_seated(false)
		room.cam.position=Vector3(1.53,1.53,0.36)
		room.cam.look_at(Vector3(0,1.54,3.79))
		await capture("bulkhead")
		room.point_at("chair")
		room.set_seated(true)
	await check_cameras(room)
	await capture("seated")
	for rep in 2:
		for id in ["iona","mim","sable","vesper"]:
			room.set_witness(id)
			assert(room.reaction=="idle")
			room.set_priority("" if id=="mim" else ("right" if id=="sable" else "left"))
			room.set_speaker(id.capitalize())
			room.set_witness(id)
			assert(room.talking==room.witness)
			for i in room.CHARACTERS.size():
				assert(room.actors[i].visible==(room.CHARACTERS[i]==id))
			if id=="mim":
				for arrow in room.beacons: assert(not arrow.is_visible_in_tree())
			room.set_speaker("Dystenvia")
			assert(room.talking==1)
			assert(room.intercom_led.is_visible_in_tree() and not room.actors[1].is_visible_in_tree())
			room.set_speaker("")
			if rep==0:
				await capture(id)
				for mood in room.REACTION_IDS:
					room.set_reaction(mood)
					assert(room.reaction==mood)
					await process_frame
					await process_frame
					if id=="iona" or mood=={"mim":"uncanny","sable":"pleased","vesper":"broken"}.get(id,""):
						await capture(id+"-"+mood)
					assert(room.fractures[room.witness].visible==(mood=="broken"))
					assert(room.negative_eyes[room.witness*2].visible==(mood=="uncanny"))
			room.set_reaction("idle")
			room.set_reduced_motion(false)
			room.set_reaction("alarmed")
			room.set_speaker(id)
			room.set_tape_playing(true)
			var reel_angle=room.reels[0].rotation.z
			await process_frame
			await process_frame
			assert(room.reels[0].rotation.z!=reel_angle)
			room.set_speaker("")
			room.set_reduced_motion(true)
			reel_angle=room.reels[0].rotation.z
			await process_frame
			assert(room.reels[0].rotation.z==reel_angle and room.tape_lamp.visible)
			room.set_tape_playing(false)
	room.set_witness("iona")
	room.set_priority("left")
	room.set_seated(false)
	for rep in 2:
		for id in ["manifest","chair"]:
			walk_to(room,room.STOPS[id])
			room.cam.look_at(room.TARGETS[id])
			assert(room.nearby()==id)
		walk_to(room,Vector3(1.55,1.53,2.69))
		for id in ["tape_deck","dystenvia"]:
			walk_to(room,room.STOPS[id])
			room.cam.look_at(room.TARGETS[id])
			assert(room.nearby()==id)
		walk_to(room,Vector3(1.55,1.53,2.69))
		walk_to(room,room.STOPS.chair)
	for step in 120: room._step(Vector3.FORWARD*0.02)
	assert(room.cam.position.z>=1.85)
	# Check that each interactive prop can be targeted from its stop.
	for id in ["chair","tape_deck","manifest","dystenvia"]:
		room.point_at(id)
		print(id, " = ",room.nearby())
		assert(id==room.nearby())
		await capture(id)
	print("ROOM OK")
	quit()

