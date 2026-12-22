extends SceneTree

const Rules=preload("res://rules/defense.gd")
const CaseFile=preload("res://session/case.gd")
var count=0
var failures=0

func check(condition,why):
	count+=1
	if not condition:
		failures+=1
		push_error(why)

# Seed the draws and disable disk saves so scoring tests are repeatable.
func _initialize():
	var f=CaseFile.new()
	f.path=""
	f.rng.seed=3008
	for id in f.CASES:
		var deck=Rules.Incidents.CASES[id]
		check(deck.size()>=6 and Rules.Incidents.TYPES.has(id),"Six incidents and an explicit threat type")
		f._begin(id,{},[])
		var seen=[]
		# Walk a full deck to check incident coverage and card text.
		for n in deck.size():
			var event=f.incident()
			check(f.data.incident not in seen,"Incident cannot repeat before deck runs out")
			seen.append(f.data.incident)
			check(event.scene.length()<=120 and event.title.length()<=33 and event.cards.size()==3,"Compact choice layout")
			var labels=[]
			for card in event.cards:
				check(card.size()==2 and card[0].length()<=62 and card[1].length()<=140 and card[0] not in labels,"Distinct response with explanation")
				labels.append(card[0])
			f.data.number+=1
			Rules.draw(f.data,f.rng)
		check(f.data.incident!=seen[-1],"No immediate repeat across reshuffle")
		# Try every selection against every Copy placement, including no shield.
		for slot in 3:
			for used in [-1,0,1,2]:
				f._begin(id,{},[])
				f.phase("deal")
				var d=f.data
				var rank=d.order[slot]
				check(f.use_copy(used)==(used>=0),"Only a real selection can use Copy")
				if used>=0: check(not f.use_copy(slot),"One use per interview")
				var before=d.duplicate(true)
				var r=Rules.play(d,slot)
				check(before==d,"Previews do not mutate the case")
				check(r.player_gain==maxi(0,Rules.PLAYER[rank]-(2 if slot==used else 0)),"Copy has exactly one target and capped effect")
				check(r.witness_gain==Rules.MALWARE[rank],"Copy cannot raise malware damage")
				check(f.resolve(slot) and not f.resolve(slot),"Resolve a single time")
				check(d.copy_slot==-1 and d.archive.size()==int(rank==0),"Copy expires with no extra evidence")
				f.advance()
				check(d.number==2 and d.copy_slot==-1 and d.copy_used==(used>=0),"No carried effect")
				check(f.use_copy(1)==(used<0),"Spent flag persists independently of active effect")
				check(f.ask_overseer() and not f.ask_overseer(),"One intervention")
				check(not f.resolve(d.blocked) and d.order[d.blocked]==2,"Unsafe option blocked")
		# Exercise every pair of starting totals and check the tie-break path.
		for us in 12:
			for enemy in 12:
				for rank in 3:
					for copied in [false,true]:
						f._begin(id,{},[])
						var d=f.data
						d.phase="deal"
						d.player=us
						d.enemy=enemy
						var pick=d.order.find(rank)
						if copied: f.use_copy(pick)
						f.resolve(pick)
						var r=d.result
						var expected="continue"
						if r.player>=12 or r.enemy>=12:
							expected="win" if r.player<r.enemy else ("loss" if r.player>r.enemy else "tie")
						check(r.outcome==expected,"Wrong threshold outcome")
						f.advance()
						check(Rules.valid(d) and d.copy_slot==-1,"Round ended with valid state")
						if expected=="tie":
							check(d.player==us and d.enemy==enemy and d.copy_used==copied and d.tie_break,"Tie restores scores only")
							if us==enemy and rank==1:
								f.resolve(d.order.find(1))
								check(d.result.outcome=="loss","No infinite chain of partial defenses")
	print("Defense rules: %d checks, %d failures"%[count,failures])
	quit(1 if failures else 0)
