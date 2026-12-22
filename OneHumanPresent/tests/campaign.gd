extends RefCounted

# Follow a case from the first desk interaction through the ending choices.
func run(g,s):
	var f=g.file
	g.hud.point(Vector2(8,8))
	await s.shot("desk")
	if not s.review.is_empty():
		var rest=g.hand.layout[1]
		var pointer=g.hud.targets.pick1.get_center()
		s.check(g.hud.targets.pick1.position.y>=g.hud.size.y*0.7,"Resting hand stays near the bottom of the screen")
		g.hud.point(pointer)
		await s.shot("hover")
		var raised=g.hand.layout[1]
		var caption_bottom=raised.y+raised.z*(773.0/g.hand.Face.SIZE.y-0.5)*g.hand.ASPECT
		s.check(raised.y<rest.y and is_equal_approx(raised.z,rest.z) and caption_bottom<720,"Hover reveals the full printed action without zooming")
		g.hud.point(pointer)
		s.check(g.hud.hover=="pick1" and g.chosen==-1 and f.data.phase=="deal","Raised card stays under the pointer without committing a move")
		g.hud.point(Vector2(8,8))
		await g.get_tree().create_timer(0.5).timeout
		s.check(absf(g.hand.layout[1].y-rest.y)<1,"Leaving the card returns it to the hand")
		s.keypress(KEY_2)
		await s.shot("board")
		s.check(g.chosen==1 and f.data.phase=="deal","Keyboard selection opens the board without scoring")
		var held=g.hand.layout[1]
		g.hud.point(g.hud.targets.pick1.get_center())
		await g.get_tree().create_timer(0.4).timeout
		s.check(g.hud.targets.pick1.position.y>g.hud.targets.lane1.end.y,"A lifted card leaves the placement lane clear")
		g.hud.point(g.hud.targets.lane1.get_center())
		s.check(g.hud.hover=="lane1","Slot previews the held card")
		await s.shot("placement")
		s.check(g.hud.hover=="lane1" and absf(g.hand.layout[1].y-held.y)<1,"Card settles back into the hand while previewing a lane")
		s.keypress(KEY_ESCAPE)
		s.check(g.chosen==-1 and f.data.phase=="deal","Cancel placement without playing")
		await g.get_tree().create_timer(0.5).timeout
	await s.choose("menu")
	await s.choose("rules")
	await s.shot("rules")
	await s.choose("back")
	await s.choose("back")
	await s.choose("copy")
	s.check(g.overlay=="" and not f.data.copy_used,"Can't spend Copy without a selected card")
	# Deliberately protect the breach to test Copy, cancellation and reload.
	var wrong=f.data.order.find(2)
	await s.choose("pick"+str(wrong))
	await s.choose("copy")
	await s.shot("copy")
	await s.choose("back")
	s.check(not f.data.copy_used,"Cancel does not spend Copy")
	await s.choose("copy")
	await s.choose("use_copy")
	s.reload_exact()
	s.check(f.data.copy_slot==wrong and f.data.copy_used and not f.use_copy(wrong),"Copy armed once, even on reload")
	s.check(f.data.phase=="deal" and g.chosen==wrong,"Selection does not commit")
	await s.shot("preview")
	if s.review.is_empty():
		g.action("lane3")
	else:
		for lane in 4:
			s.check(g.hud.targets.has("lane"+str(lane)),"Can choose placement lane "+str(lane))
		await s.click("lane3")
	s.check(f.data.result.get("lane")==3 and f.data.result.pick==wrong,"Placement preserves the choice independently of lane")
	s.check(f.data.result.player_gain==2 and f.data.result.shield==2 and f.data.copy_slot==-1 and f.data.archive.is_empty(),"Temporary backup absorbs two, never awards evidence")
	s.reload_exact()
	await s.shot("breach")
	await s.choose("next")
	s.check(f.data.number==2 and not f.use_copy(0),"Same interview cannot copy twice")
	# Check that advice disables the unsafe slot after the next deal.
	await s.choose("assist")
	s.check(f.data.blocked==f.data.order.find(2) and not f.ask_overseer(),"Intercom identifies the unsafe card once")
	s.check(g.speech.available and g.speech.bus==g.RADIO and not g.room.actors[1].visible,"Dystenvia responds over the speaker")
	await s.shot("assist")
	s.reload_exact()
	g.action("pick"+str(f.data.blocked))
	s.check(g.chosen==-1,"No blocked card can be played")
	for n in 5:
		if g.mode!="desk": break
		s.actions(["pick"+str(f.data.order.find(2 if f.data.blocked<0 else 1)),"confirm","next"])
	s.check(g.cue=="loss","Unsafe decisions can lose")
	s.actions(["skip","new"])
	s.check(g.mode=="desk" and f.data.copy_used and f.data.copy_slot==-1 and f.data.number==1,"No fresh Copy when retrying a failed interview")
	g.new_case()
	s.actions(["continue","skip"])
	# Progress through the witnesses and collect evidence for the final decision.
	for id in f.CASES:
		if id!="iona":
			s.actions(["advance","skip"])
			s.check(not g.room.actors[1].visible and not f.data.copy_used,"New suspect and fresh charge")
		s.check(g.mode=="desk" and f.who()==id and not g.room.prologue,"Solo interview "+id)
		if not s.review.is_empty(): await g.get_tree().create_timer(0.47).timeout
		await s.shot(id)
		for n in 3:
			var key="pick"+str(f.data.order.find(0))
			s.actions([key,"confirm"])
			s.check(f.data.phase=="result" and f.data.result.rank==0 and f.data.result.witness_gain==4,"Strong defense damages malware")
			if n==0:
				await s.shot(id+"-result")
				s.reload_exact()
			g.action("next")
		s.check(g.cue=="victory" and g.mode=="dialogue","Get signature "+id)
		s.actions(["skip","walk"])
		s.check(g.mode=="walk" and not g.free_walk,"Room buttons by default")
		if id=="iona":
			await s.shot("room")
			s.actions(["free","back"])
			s.check(not g.free_walk and g.mode=="walk","Exit first person")
		s.actions(["go_tape_deck","continue"])
		s.reload_exact()
		s.check(g.room.nearby()=="tape_deck" and not g.room.actors[1].visible,"Resume next to evidence alone")
		s.actions(["skip","go_manifest","skip","go_dystenvia"])
		s.check(g.mode=="compare" and not g.room.actors[1].visible,"Intercom compares records")
		if id=="iona" and not s.review.is_empty():
			await RenderingServer.frame_post_draw
			var rows=g.hud.targets
			s.check(rows.challenge.end.y < rows.chat.position.y and rows.chat.end.y < rows["return"].position.y,"Intercom responses stack without overlap")
			g.hud.point(rows.challenge.get_center())
			s.check(g.hud.hover=="challenge","First response receives pointer focus")
			await s.shot("intercom")
		s.actions(["challenge","skip","go_chair","continue"])
		s.check(g.mode=="report" and f.data.signed[id].challenged,"Save evidence and signature")
		s.reload_exact()
	await s.shot("report")
	s.actions(["advance","continue"])
	s.reload_exact()
	s.check(g.cue=="final" and g.remote and f.can_amend(),"Overseer remains offscreen in final")
	s.actions(["skip","records"])
	await s.shot("records")
	s.actions(["visit_mim","go_chair","continue","advance","skip"])
	s.check(g.mode=="choice" and f.data.signed.size()==4,"Revisit preserves choices")
	await s.shot("choice")
	# Exercise every available ending from the completed campaign.
	for ending in ["certify","erase","amend"]:
		s.actions([ending,"continue"])
		s.reload_exact()
		s.check(g.index==1 and g.dialogue==g.Story.ending(ending),"Continue "+ending)
		s.actions(["skip"])
		s.check(g.mode=="credits" and ending in f.data.endings,"Ending "+ending)
		if ending!="amend": g.action("return")
	await s.shot("credits")
