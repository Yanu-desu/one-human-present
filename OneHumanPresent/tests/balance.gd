extends SceneTree
# Fixed policy simulations are for scoring QA, never predictions of human difficulty.
const CaseFile=preload("res://session/case.gd")
func _initialize():
	var f=CaseFile.new()
	f.path=""
	f.rng.seed=2411
	# Compare fixed strategies over the same number of cases.
	for policy in ["best","unsafe","first","first_copy","partial"]:
		var wins=0
		var drawn=0
		var total=0
		for sample in 100:
			f._begin(f.CASES[sample%4],{},[])
			f.phase("deal")
			# Limit each simulation so a stalled interview is counted as unresolved.
			for n in 24:
				var pick=0
				if policy=="best": pick=f.data.order.find(0)
				if policy=="unsafe": pick=f.data.order.find(2)
				if policy=="partial": pick=f.data.order.find(1)
				if policy=="first_copy" and n==0: f.use_copy(pick)
				f.resolve(pick)
				total+=1
				f.advance()
				if f.data.phase!="deal": break
			if f.data.phase=="victory": wins+=1
			if f.data.phase=="deal": drawn+=1
		print(policy," wins=",wins," unresolved=",drawn," mean rounds=",total/100.0)
	quit()
