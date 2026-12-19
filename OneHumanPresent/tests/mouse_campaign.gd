extends RefCounted
## Use only buttons in the running game. The test knows the authors' preferred
## answer for each incident so it can deterministically reach every witness.
func run(g,s):
	var before=s.failures
	for id in ["home","new","new"]: await s.click(id)
	for i in 260:
		if s.failures!=before: return
		var d=g.file.data
		var pick=""
		match g.mode:
			"dialogue","briefing": pick="continue"
			"desk":
				if d.phase=="result": pick="next"
				elif g.chosen<0: pick="pick"+str(d.order.find(0))
				else: pick="confirm"
			"break": pick="walk" if not d.challenged else "continue"
			"walk": pick="go_"+g.hud.goal_id()
			"compare": pick="challenge"
			"report": pick="advance"
			"choice": pick="amend"
			"credits":
				s.check(d.signed.size()==4 and d.ending=="amend","Complete campaign using rendered buttons only")
				print("Mouse playthrough: ",i+3," clicks")
				return
		if pick=="":
			s.check(false,"No button route from "+g.mode)
			return
		await s.click(pick)
	s.check(false,"Mouse run stalled")

