extends SceneTree
const Case=preload("res://session/case.gd")
const Duel=preload("res://rules/duel.gd")

func _init():
	var f=Case.new()
	f.path=""
	f.rng.seed=796
	for who in Case.CASES:
		var wins=0
		var rounds=0
		for game in 300:
			f._begin(who,{},[],true)
			var d=f.data
			d.phase="deal"
			while d.phase=="deal":
				var b=d.duel
				var choices=[]
				for i in 3:
					if Duel.available(d,i): choices.append(i)
				if choices.is_empty() or d.number>80:
					push_error("Stalled fight "+who)
					quit(1)
					return
				var i=Duel.best(b,choices)
				var lane=3 if Duel.tier(b.hand[i])>=3 or i==b.fake else 0
				if lane==b.sealed: lane=1
				if b.attacks[0]>=2 and b.hand[i] not in ["Firewall","Mirror"]: f.use_copy(i)
				if not f.resolve(i,lane) or not f.Rules.valid(d):
					push_error("Invalid result "+who)
					quit(1)
					return
				f.advance()
				rounds+=1
			if d.won: wins+=1
		print(who,"   wins ",wins,"/300   rounds ",rounds/300.0)
	quit()
