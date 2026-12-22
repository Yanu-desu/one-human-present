extends RefCounted
## Fictional scoring for the shelter drill. No instructions are executed.
const Incidents=preload("res://rules/incidents.gd")
const Duel=preload("res://rules/duel.gd")
const LIMIT=12
const LABELS=["Contained","Partial defense","Breach"]
# Both tables use source rank. More corruption hurts the side that receives it.
const PLAYER=[1,2,4]
const MALWARE=[4,2,1]

#region Deck order and dealing
# Shuffle a copy so the shared incident and card lists stay in source order.
static func shuffled(items,rng):
	var result=items.duplicate()
	for i in range(result.size()-1,0,-1):
		var j=rng.randi_range(0,i)
		var tmp=result[i]
		result[i]=result[j]
		result[j]=tmp
	return result

# Refill the deck only when exhausted, then randomize the three visible slots.
static func draw(d,rng):
	var count=Incidents.CASES[d.who].size()
	if d.deck.is_empty():
		d.deck=shuffled(range(count),rng)
		# Deal the tutorial incident first. Cards are drawn from the back.
		if d.who=="iona" and d.number==1:
			d.deck.erase(0)
			d.deck.append(0)
		if d.deck[-1]==d.incident: d.deck.push_front(d.deck.pop_back())
	d.incident=d.deck.pop_back()
	d.order=shuffled([0,1,2],rng)
	d.blocked=-1
	d.copy_slot=-1
	d.result={}
	if d.has("duel"): Duel.deal(d,rng)

#endregion

#region Scoring and tie breaks
# Preview the result without changing the case. CaseFile.resolve records it.
static func play(d,index):
	if d.phase!="deal" or index<0 or index>=3 or index==d.blocked: return {}
	var rank=d.order[index]
	# Copy absorbs up to two points only on the protected slot.
	var shield=mini(2,PLAYER[rank]) if d.copy_slot==index else 0
	var gain=PLAYER[rank]-shield
	var us=d.player+gain
	var them=d.enemy+MALWARE[rank]
	var state="continue"
	# At the limit, lower corruption wins. A second consecutive tie counts as a loss.
	if maxi(us,them)>=LIMIT:
		state="tie" if us==them else ("win" if them>us else "loss")
		if state=="tie" and d.tie_break: state="loss"
	return {"pick":index,"rank":rank,"incident":d.incident,"player_gain":gain,"witness_gain":MALWARE[rank],
		"player":us,"enemy":them,"shield":shield,"copied":d.copy_slot>=0,"outcome":state,"number":d.number}

#endregion

#region Saved round and profile validation
# Check the incident reference and numeric fields of a saved round.
static func valid_result(who,r):
	if not r is Dictionary: return false
	if r.has("card"):
		if not r.card is String or not r.get("detail") is String or not r.get("action") is String: return false
		if not Duel.known(r.card) or r.get("lane") not in [0,1,2,3]: return false
		r=r.duplicate()
		for key in ["player_gain","witness_gain"]:
			if not r.get(key) is int: return false
			r[key]=absi(r[key])
		if r.get("outcome")=="replica": r.outcome="continue"
	if not r.get("incident") is int or r.incident<0 or r.incident>=Incidents.CASES[who].size(): return false
	for key in ["pick","rank","player_gain","witness_gain","player","enemy","shield","number"]:
		if not r.get(key) is int or r[key]<0: return false
	return r.pick<3 and r.rank<3 and r.get("outcome") in ["continue","win","loss","tie"]

# Validate the checkpoint and its history before the session trusts either.
static func valid(d):
	if not d is Dictionary or d.get("version")!=3 or not Incidents.CASES.has(d.get("who")): return false
	if d.has("duel") and not Duel.valid(d.duel): return false
	if d.get("phase") not in ["briefing","opening","deal","result","victory","loss","walk","break","closed","final","choice","ending","credits"]: return false
	if not d.get("order") is Array or d.order.size()!=3 or not d.order.has(0) or not d.order.has(1) or not d.order.has(2): return false
	for key in ["number","incident","player","enemy","blocked","copy_slot"]:
		if not d.get(key) is int: return false
	for key in ["won","copy_used","advice_used","heard","manifest","challenged","tie_break"]:
		if not d.get(key) is bool: return false
	if d.has("duel") and d.duel.force and d.phase=="deal" and not Duel.available(d,d.order[0]): return false
	if d.copy_slot not in [-1,0,1,2]: return false
	if d.copy_slot>=0 and (not d.copy_used or d.phase not in ["deal","walk"]): return false
	if d.blocked not in [-1,0,1,2] or d.number<1: return false
	if d.blocked!=-1 and (d.order[d.blocked]!=2 or not d.advice_used): return false
	for key in ["visited","archive","deck","history","endings"]:
		if not d.get(key) is Array: return false
	for idx in d.deck+[d.incident]:
		if not idx is int or idx<0 or idx>=Incidents.CASES[d.who].size(): return false
	if d.player<0 or d.enemy<0 or maxi(d.player,d.enemy)>=LIMIT: return false
	if not d.get("result") is Dictionary: return false
	if d.phase=="result":
		if not valid_result(d.who,d.result): return false
		if d.has("duel")!=d.result.has("card"): return false
		if d.result.outcome=="replica" and (d.who!="iona" or d.result.player>=LIMIT): return false
	for item in d.history:
		if not valid_result(d.who,item): return false
	return true
#endregion
