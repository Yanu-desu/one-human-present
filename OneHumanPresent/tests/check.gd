extends RefCounted
## Only invoked by --verify, with an isolated profile.
var game
var checks := 0
var failures := 0
var captures := 0
var review := ""


func check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error("Verification failed: " + message)


func run(g) -> void:
	game = g
	if not g.testing or g.file.path != "user://blackout-test.case":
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
		check(g.hud.targets.keys()==["new","settings","quit"],"Continue disabled without a save")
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
		check(g.hud.targets.keys()==["new","continue","settings","quit"],"Main menu has exactly four choices")
	await choose("continue")
	check(g.mode=="desk" and not g.room.actors[1].visible,"Resume alone with Iona")
	await preload("res://tests/presentation.gd").new().run(g,self)
	await preload("res://tests/campaign.gd").new().run(g,self)
	if not review.is_empty() and "--mouse-only" in OS.get_cmdline_user_args():
		await preload("res://tests/mouse_campaign.gd").new().run(g,self)
	g.speech.finish()
	g.audio.stop()
	g.ambience.stop()
	g.tape.stop()
	g.sfx.stop()
	await g.get_tree().create_timer(0.22).timeout
	print("Verification: %d checks, %d failures, %d screenshots" % [checks, failures, captures])
	g.get_tree().quit(1 if failures else 0)


func shot(id: String) -> void:
	if review.is_empty():
		return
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

func choose(id):
	if review.is_empty(): game.action(id)
	else: await click(id)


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

func click(id):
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
