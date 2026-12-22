extends RefCounted
const Duel=preload("res://rules/duel.gd")
const Rules=preload("res://rules/defense.gd")
const Case=preload("res://session/case.gd")

func run(g,s):
	g.open_home()
	await s.choose("duel")
	await s.choose("new")
	await s.choose("continue")
	await s.choose("skip")
	var f=g.file
	s.check(f.data.has("duel") and f.data.phase=="deal","Duel menu route")
	if not f.data.has("duel"): return
	f.data.duel.hand=["Firewall","Dystenvia's Voice","Last Known Human"]
	f.data.enemy=9
	f.data.player=6
	f.checkpoint()
	await s.shot("duel")
	g.hud.hover="pick1"
	await s.shot("ink_hover")
	g.hud.hover=""
	if not s.review.is_empty():
		s.check(g.hand.prints[1].duel_id=="Dystenvia's Voice" and g.hand.prints[1].label=="I can hear her in both rooms.","Mystery print and clue")
	await s.choose("pick0")
	await s.shot("duel_board")
	await s.choose("copy")
	await s.choose("use_copy")
	await s.choose("assist")
	await s.choose("lane0")
	s.check(f.data.result.get("outcome")=="replica" and not f.data.won,"Replica cannot sign")
	await s.shot("replica")
	await s.reload_exact()
	await s.choose("next")
	if g.reconnect>0: await g.get_tree().create_timer(0.8).timeout
	s.check(g.room.actors[0].visible,"Original returns to chair")
	s.check(f.data.duel.original and f.data.player==6 and f.data.enemy==0,"Original inherits player damage")
	s.check(f.data.copy_used and f.data.advice_used,"Replica cannot refill abilities")
	await s.reload_exact()
	f.data.duel.hand[0]="Firewall"
	f.data.enemy=9
	s.check(f.resolve(0,0) and f.data.won,"Only one replica")
	f.advance()
	f.sign()
	s.check(f.launch() and f.data.has("duel") and f.who()=="mim","Duel persists across signatures")
	await s.reload_exact()
	var test=Case.new()
	test.path=""
	test.rng.seed=173
	for pool in Duel.POOLS+[Duel.TEXT]:
		for id in pool:
			for lane in 4:
				test.fresh(true)
				test.data.phase="deal"
				test.data.duel.hand[0]=id
				s.check(test.resolve(0,lane) and Rules.valid(test.data),"Resolve "+id+" in "+str(lane))
				test.advance()
				s.check(Rules.valid(test.data),"Advance "+id)
	test.fresh(true)
	test.data.phase="deal"
	test.data.enemy=10
	test.data.duel.hand[0]="Network Isolation"
	s.check(test.resolve(0,0) and test.data.won,"Isolation prevents replica")
	for who in ["mim","sable","vesper"]:
		f._begin(who,{},[],true)
		var d=f.data
		d.phase="deal"
		d.number=3 if who=="mim" else 2
		d.enemy=8
		Rules.draw(d,f.rng)
		var b=d.duel
		match who:
			"mim":
				s.check(b.reads.size()==2,"Desperate Mim predicts two")
				b.hand[b.reads[0]]="Firewall"
				s.check(f.resolve(b.reads[0],0) and d.result.witness_gain==0 and d.result.player_gain>=2,"Prediction cancels")
			"sable":
				s.check(b.hand[b.fake]=="Deleted Interview","Story forgery")
				s.check(f.resolve(b.fake,0) and not b.signals and d.result.witness_gain==0,"Fake never grants evidence")
			"vesper":
				g.resume_case()
				f.checkpoint()
				await s.shot("duel_locks")
				var j=Duel.open_slots(b)[0]
				s.check(not f.resolve(b.locks[0],0) and not f.resolve(j,b.sealed),"Lock card and lane")
				b.hand[j]="Offline Backup"
				s.check(f.resolve(j,(b.sealed+1)%4) and b.locks.is_empty(),"Restore encrypted cards")
		s.check(not f.save_failed,"Checkpoint "+who)
	f._begin("iona",{},[],true)
	f.data.phase="deal"
	f.data.duel.isolated=true
	for id in ["Root Access","Deleted Interview","Emergency Exit"]:
		f.data.duel.hand[0]=id
		f.data.duel.attacks[0]=1
		f.data.enemy=9 if id=="Emergency Exit" else 0
		s.check(f.resolve(0,0),"Play "+id)
		f.advance()
	g.resume_case()
	g.speak(true)
	g.action("walk")
	g.action("passage")
	s.check(g.cue=="passage","Emergency Exit opens passage")
	await s.reload_exact()
	g.speak(true)
	s.check("passage" in f.data.visited and f.GATE in f.data.archive,"Passage evidence")
	f.sign()
	s.check(f.hidden_record(),"Signed memories persist")
	for who in ["mim","sable","vesper"]:
		f.launch()
		f.data.phase="deal"
		f.data.enemy=11
		f.data.duel.fake=-1
		f.data.duel.hand[0]="Firewall"
		s.check(f.resolve(0,0) and f.data.won,"Win "+who)
		f.advance()
		f.sign()
	s.check(f.can_amend() and not f.save_failed,"Hidden interview unlocks amendment")
	f.phase("choice")
	s.check(f.decide("amend"),"Duel ending")
	g.resume_case()
	s.check(g.dialogue[-1][1].begins_with("That was my signature"),"Secret epilogue")
	await s.reload_exact()
	f._begin("vesper",{},[],true)
	f.data.phase="deal"
	f.data.duel.locks=[0]
	f.data.duel.demand="Take 3"
	f.data.duel.honest=false
	s.check(f.ransom() and not f.ransom() and f.data.player==3 and f.data.duel.locks==[0],"Dishonest payment charges once")
	await s.reload_exact()
	s.check(not f.ransom(),"Reload cannot repeat payment")
