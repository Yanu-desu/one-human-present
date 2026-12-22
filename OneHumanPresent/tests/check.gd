extends RefCounted
## Only invoked by --verify, with an isolated profile.
var game
var checks := 0
var failures := 0
var captures := 0
var review := ""


#region Verification and campaign setup
func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error("Verification failed: " + message)


# Refuse to start the suite on a real player profile.
func run(g) -> void:
	game = g
	if not g.testing or g.file.path != "user://blackout-test-%d.case"%OS.get_process_id():
		push_error("Verification requires a dedicated test profile.")
		g.get_tree().quit(1)
		return
	if DisplayServer.get_name() != "headless":
		var base := ProjectSettings.globalize_path("res://") if OS.has_feature("editor") else OS.get_executable_path().get_base_dir()
		review = base.path_join("../Review/Blackout").simplify_path()
		if "--small" in OS.get_cmdline_user_args(): review=review.path_join("small")
		check(DirAccess.make_dir_recursive_absolute(review) == OK, "Create Review directory")
	g.file.rng.seed = 1624

	await shot("home")
	if not review.is_empty():
		check(g.hud.targets.keys()==["duel","new","settings","quit"],"Continue disabled without a save")
	# Exercise text size, a new game and Continue before the campaign tests.
	await choose("settings")
	await shot("options")
	await choose("large_text")
	await choose("back")
	await choose("new")
	check(g.mode=="briefing" and not g.room.actors[1].visible,"New Game opens the prologue")
	await shot("prologue")
	await choose("continue")
	check(g.room.actors[1].visible and g.in_prologue(),"Dystenvia present during prologue")
	await choose("skip")
	await shot("large")
	await choose("menu")
	await choose("settings")
	await choose("large_text")
	await choose("back")
	await choose("home")
	await shot("continue")
	if not review.is_empty():
		check(g.hud.targets.keys()==["duel","continue","new","settings","quit"],"Main menu has both campaign modes")
	await choose("continue")
	check(g.mode=="desk" and not g.room.actors[1].visible,"Resume alone with Iona")
	await preload("res://tests/presentation.gd").new().run(g,self)
	await preload("res://tests/campaign.gd").new().run(g,self)
	if not review.is_empty() and "--mouse-only" in OS.get_cmdline_user_args():
		await preload("res://tests/mouse_campaign.gd").new().run(g,self)
	await preload("res://tests/duel.gd").new().run(g,self)
	g.speech.finish()
	g.audio.stop()
	g.ambience.stop()
	g.tape.stop()
	g.sfx.stop()
	await g.get_tree().create_timer(0.22).timeout
	print("Verification: %d checks, %d failures, %d screenshots" % [checks, failures, captures])
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(g.file.path+suffix): DirAccess.remove_absolute(g.file.path+suffix)
	g.get_tree().quit(1 if failures else 0)


#endregion

#region Screenshots and simulated input
# Only graphical reviews need screenshots. Wait for the UI to settle first.
func shot(id: String) -> void:
	if review.is_empty():
		return
	if game.mode=="desk" and game.overlay=="":
		# Capture the settled grip or landing, not the first frame of a camera move.
		await game.get_tree().create_timer(1.65 if game.file.data.phase=="result" else 0.56).timeout
	for frame in 2:
		await RenderingServer.frame_post_draw
	var image: Image = game.get_viewport().get_texture().get_image()
	if image == null or image.is_empty():
		check(false, "Read viewport " + id)
		return
	if image.get_size() != Vector2i(1280, 720):
		image.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
	var ok := image.save_png(review.path_join(id + ".png")) == OK
	check(ok, "Write " + id)
	if ok:
		captures += 1


func actions(ids: Array) -> void:
	for id in ids:
		game.action(id)

# Use action IDs headlessly and exercise visible buttons during graphical reviews.
func choose(id):
	if review.is_empty(): game.action(id)
	else: await click(id)


# Compare the restored case against a deep copy of the state before reload.
func reload_exact() -> void:
	var expected: Dictionary = game.file.data.duplicate(true)
	check(not game.file.save_failed, "Last checkpoint write")
	check(game.file.restore(), "Open saved case")
	check(game.file.data == expected, "Exact checkpoint contents on reload")
	game.resume_case()



func keypress(code):
	var event=InputEventKey.new()
	event.keycode=code
	event.pressed=true
	game.get_viewport().push_input(event,true)
	event.pressed=false
	game.get_viewport().push_input(event,true)

# Find the current target after drawing, then send a mouse event to the game.
func click(id):
	await RenderingServer.frame_post_draw
	if id.begins_with("lane"):
		for frame in 90:
			if game.hud.targets.has(id): break
			await RenderingServer.frame_post_draw
	if not game.hud.targets.has(id):
		check(false,"Button missing: "+id)
		return
	var event=InputEventMouseButton.new()
	event.position=game.hud.targets[id].get_center()
	event.button_index=MOUSE_BUTTON_LEFT
	event.pressed=true
	game.get_viewport().push_input(event,true)
	event.pressed=false
	game.get_viewport().push_input(event,true)
#endregion
