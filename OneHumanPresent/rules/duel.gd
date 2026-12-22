extends RefCounted
const TYPES=["GOOD","MID","STORY","BAD","WORST"]
const COUNTERS={"iona":"Network Isolation","mim":"Incognito","sable":"Verify Signature","vesper":"Offline Backup"}
const LANES=["A   Strike  +1 hit","B   Guard  -1 harm","C   Bluff  +3 hit","D   Give away"]
const HINTS={"iona":"Two active terminals. Only one chair.","mim":"She studies the cards you keep choosing.","sable":"Check the seal. Genuine ink reads 14.","vesper":"Every second turn she locks a card."}
const STORIES={
	"One Human Present":"The counter drops to zero. Both of you are still breathing.",
	"Forgotten Photograph":"She turns the photo over. Your handwriting says, 'We both got out.'",
	"Dystenvia's Voice":"Two calls arrive. Both voices ask you to hang up on the other.",
	"Deleted Interview":"Yesterday's footage shows you asking her tomorrow's questions.",
	"Fifth Chair":"A fifth chair scrapes across the floor. She keeps her eyes on you.",
	"Root Access":"The shelter lists you as the account that deleted your own name.",
	"Do You Remember Me?":"She calls you Ellis. You answer before you can stop yourself.",
	"Emergency Exit":"An exit opens onto the service passage. Search it after the interview."}
const GOOD={"Firewall":"Block her attack.","Rollback":"Heal 3.","Mirror":"Reflect her attack.","Administrator":"Steal her attack.","Safe Mode":"Suppress powers now and next turn.","Second Chance":"Survive one fatal hit at 11."}
const MID={"Overclock":"Take 2. Act again before her attack.","Packet Loss":"Both discard a spare.","Exchange":"Trade a spare for her next attack.","Reboot":"Replace both hands.","Gamble":"Hit a random side for 5.","Borrowed Time":"Delay her hit one turn."}
const BAD={"Memory Leak":"Replace a spare each turn until you clear the leak.","Corrupted File":"No base hit. Give it away.","Backdoor":"Expose your hand for two turns.","False Positive":"Disable a defense next turn.","Latency":"Delay your next hit one round.","Broken Backup":"Disable Copy next turn."}
const WORST={"System32":"Ruin both spares.","Ransom":"Burn your best spare or take 5.","Human Error":"She picks your next card.","Zero Day":"Take 4 through shields.","Identity Theft":"Swap damage totals.","No Signal":"Lose radio for this fight.","Last Known Human":"Set both meters to 11 before hits.","DO NOT PLAY":"Unknown payload."}
const TEXT={"Network Isolation":"Prevent replication.","Incognito":"Hide from Mim for two turns.","Verify Signature":"Purge fakes and certify next hand.","Offline Backup":"Clear locks and prevent the next.","Pulse":"Stolen attack. Hit for 5."}
const POOLS=[GOOD,MID,STORIES,BAD,WORST]

static func known(id):
	return id in TEXT or id in GOOD or id in MID or id in STORIES or id in BAD or id in WORST

static func tier(id):
	for n in 5:
		if id in POOLS[n]: return n
	return 0

static func describe(id):
	if id in STORIES: return "Reveal a memory and save it to the case."
	return TEXT.get(id,POOLS[tier(id)].get(id,""))

static func power(id):
	return 0 if id=="Corrupted File" else (5 if id=="Pulse" else [3,2,2,1,1][tier(id)])

static func draw(who,rng):
	var roll=rng.randi_range(1,100)
	if roll<=5: return COUNTERS[who]
	var pool=POOLS[0 if roll<=30 else 1 if roll<=70 else 2 if roll<=80 else 3 if roll<=95 else 4]
	return pool.keys()[rng.randi_range(0,pool.size()-1)]

static func fresh():
	return {"hand":[],"attacks":[],"original":false,"isolated":false,"safe":0,"blind":0,
		"life":false,"leak":false,"exposed":0,"jam":0,"delay":false,"owed":0,"pending":0,
		"force":false,"disabled":-1,"fake":-1,"locks":[],"sealed":-1,"demand":"","paid":false,
		"reads":[],"seen":{},"lane_counts":[0,0,0,0],"signals":[],"extra":false,
		"challenge":false,"honest":true,"warning":"","returning":false,"seed":0}

static func fill(d,rng):
	var b=d.duel
	for i in 3:
		if b.hand.size()<=i: b.hand.append("")
		if b.hand[i]=="": b.hand[i]=draw(d.who,rng)
	while b.attacks.size()<3: b.attacks.append(rng.randi_range(1,3) if d.who=="iona" else rng.randi_range(2,4))

static func best(b,slots):
	var pick=slots[0]
	for i in slots:
		if tier(b.hand[i])<tier(b.hand[pick]): pick=i
	return pick

static func open_slots(b):
	var slots=[0,1,2]
	for i in b.locks: slots.erase(i)
	slots.erase(b.disabled)
	return slots

static func available(d,i):
	return i in open_slots(d.duel) and (not d.duel.force or i==d.order[0])

static func deal(d,rng):
	var b=d.duel
	fill(d,rng)
	b.paid=false
	b.warning=""
	b.reads=[]
	b.fake=-1
	b.sealed=-1
	b.jam=maxi(0,b.jam-1)
	if b.safe: b.locks.clear()
	var desperate=d.enemy>=8
	var slots=open_slots(b)
	if not b.safe and not b.extra:
		match d.who:
			"iona":
				if desperate and not b.isolated:
					b.hand[slots[-1]]=b.hand[slots[0]]
					b.warning="A duplicate overwrote your last slot."
			"mim":
				if not b.blind and d.number%3==0:
					slots.sort_custom(func(a,c): return b.seen.get(b.hand[a],0)>b.seen.get(b.hand[c],0))
					b.reads=slots.slice(0,2 if desperate else 1)
					b.warning="Prediction live. Change your pattern."
			"sable":
				b.fake=rng.randi_range(0,2)
				b.hand[b.fake]="Deleted Interview" if desperate else ["Firewall","Rollback","Administrator","Second Chance","Dystenvia's Voice"][rng.randi_range(0,4)]
			"vesper":
				if d.number%2==0 and slots.size()>1:
					var lock=best(b,slots)
					if b.hand[lock]=="Offline Backup":
						slots.erase(lock)
						lock=slots[0]
					b.locks.append(lock)
					var prices=["Take 3","Burn best"]
					if not d.copy_used: prices.append("Lose Copy")
					if not d.advice_used: prices.append("Lose radio")
					if "gate_recording" in d.archive and not d.heard: prices.append("Lose tape")
					b.demand=prices[rng.randi_range(0,prices.size()-1)]
				if desperate: b.sealed=rng.randi_range(0,3)
	if b.locks: b.warning="Unpaid locks add 1 to her attack."
	if b.force:
		var worst=open_slots(b)[0]
		for i in open_slots(b):
			if tier(b.hand[i])>tier(b.hand[worst]): worst=i
		d.order.erase(worst)
		d.order.push_front(worst)
		b.warning="She chose slot %d for you."%(worst+1)
	b.challenge=rng.randi_range(1,100)<=mini(85,30+15*b.lane_counts[2]+(35 if b.exposed else 0))
	b.returning=d.who=="sable" and not b.safe and not b.extra and rng.randf()<0.3
	b.honest=rng.randf()<0.8
	b.seed=rng.randi()

static func pay(d):
	var b=d.duel
	if d.phase!="deal" or b.locks.is_empty() or b.paid: return false
	match b.demand:
		"Take 3":
			if d.player>=9: return false
			d.player+=3
		"Burn best":
			var i=best(b,open_slots(b))
			b.hand[i]="Corrupted File"
			if i==d.copy_slot: d.copy_slot=-1
		"Lose Copy":
			if d.copy_used: return false
			d.copy_used=true
		"Lose radio":
			if d.advice_used: return false
			d.advice_used=true
		"Lose tape": d.archive.erase("gate_recording")
		_: return false
	b.paid=true
	if b.honest: b.locks.clear()
	b.warning="Locks released." if b.honest else "Payment taken. Still encrypted."
	return true

static func play(d,i,lane):
	var b=d.duel
	if d.phase!="deal" or not available(d,i): return {}
	if lane==-1: lane=1 if b.sealed==0 else 0
	if lane not in [0,1,2,3] or lane==b.sealed: return {}
	var rng=RandomNumberGenerator.new()
	rng.seed=b.seed
	var id=b.hand[i]
	var kind=tier(id)
	var notes=[]
	var suppressed=b.safe>0 or b.extra
	var attack=b.attacks.pop_front()
	if b.locks and not (id in ["Offline Backup","Safe Mode"] and lane!=3):
		attack+=1
		notes.append("Encryption added 1.")
	var hit=power(id)
	var direct=b.owed
	var stored=b.pending
	var us=d.player
	var them=d.enemy
	var spares=[0,1,2]
	spares.erase(i)
	var spare=spares[rng.randi_range(0,1)]
	var predicted=i in b.reads and id not in ["Incognito","Safe Mode"]
	var forged=i==b.fake
	var gift=lane==3 and not b.returning
	var caught=lane==2 and b.challenge and (kind!=0 or forged or b.exposed or b.lane_counts[2]>=2)
	b.disabled=-1
	b.force=false
	b.owed=0
	b.pending=0
	b.extra=false
	b.safe=maxi(0,b.safe-1)
	b.blind=maxi(0,b.blind-1)
	b.exposed=maxi(0,b.exposed-1)
	b.seen[id]=b.seen.get(id,0)+1
	b.lane_counts[lane]+=1
	b.hand[i]=""
	if b.fake>=0 and b.fake!=i: b.hand[b.fake]=draw(d.who,rng)
	if predicted:
		hit=0
		direct+=2
		notes.append("Mim predicted %s. Cancelled. +2 harm."%id)
	elif caught:
		hit=0
		direct+=2
		notes.append("Bluff called. +2 harm.")
	elif gift:
		hit=4 if kind>=3 or forged else 1
		if kind==0 and not forged: them=maxi(0,them-2)
		if id=="Last Known Human": us=11; them=11
		if id=="Identity Theft": us=d.enemy; them=d.player
		if id=="No Signal": b.safe=2
		if id=="Human Error": attack=0
		notes.append("She accepted the card.")
	else:
		if lane==3: notes.append("Sable slides it back. 'Where do you think you got that from?'")
		if lane==0: hit+=1
		if lane==1: attack=maxi(0,attack-1)
		if lane==2:
			hit+=3
			notes.append("Challenge failed. +3 hit." if b.challenge else "Face down. +3 hit.")
		if forged:
			hit=0
			notes.append("Counterfeit seal 41.")
			match id:
				"Firewall": attack*=2; notes.append("Double attack.")
				"Rollback": them=maxi(0,them-3); notes.append("She healed 3.")
				"Administrator": b.force=true; notes.append("She picks next.")
				"Second Chance": b.delay=true; notes.append("Next hit delayed.")
				_: b.exposed=2; notes.append("Hand exposed for two turns.")
		elif id in STORIES:
			if id not in b.signals: b.signals.append(id)
			notes.append(STORIES[id])
			if id=="Root Access": notes.append("A sealed census entry is now readable.")
		else:
			if kind==0: b.leak=false
			match id:
				"Firewall": attack=0
				"Rollback": us=maxi(0,us-3)
				"Mirror","Administrator": hit+=attack; attack=0
				"Safe Mode": b.safe=1; b.locks.clear(); b.exposed=0
				"Second Chance": b.life=true
				"Network Isolation": b.isolated=true
				"Incognito": b.blind=1
				"Verify Signature","Offline Backup": b.locks.clear(); b.safe=1
				"Overclock": direct+=2; attack=0; b.extra=true
				"Packet Loss": b.hand[spare]=""; b.attacks.pop_front()
				"Exchange": b.attacks[0]=maxi(1,power(b.hand[spare])); b.hand[spare]="Pulse"
				"Reboot": b.hand.clear(); b.attacks.clear()
				"Gamble":
					if rng.randf()<0.5: hit+=5
					else: direct+=5
				"Borrowed Time": b.owed=attack; attack=0
				"Memory Leak": b.leak=true
				"Backdoor": b.exposed=2
				"False Positive":
					for j in spares:
						if tier(b.hand[j])==0: b.disabled=j; break
				"Broken Backup": b.jam=2
				"System32":
					for j in spares: b.hand[j]="Corrupted File"
				"Ransom":
					var j=best(b,spares)
					if tier(b.hand[j])<3: b.hand[j]="Corrupted File"
					else: direct+=5
				"Human Error": b.force=true
				"Zero Day": direct+=4
				"Identity Theft": us=d.enemy; them=d.player
				"No Signal": d.advice_used=true
				"Last Known Human": us=11; them=11
				"DO NOT PLAY":
					if rng.randi_range(0,3)==0: hit+=6; notes.append("Payload reversed. +6 hit.")
					else: direct+=5; notes.append("Payload opened. +5 harm.")
	if b.delay: b.pending=hit; hit=0
	b.delay=(id=="Latency" or (forged and id=="Second Chance")) and not (predicted or caught or gift)
	if b.leak and b.hand.size()==3: b.hand[spare]=""; notes.append("Leak replaced a spare.")
	if open_slots(b).is_empty(): b.disabled=-1
	var shield=mini(2,attack) if d.copy_slot==i else 0
	us+=attack-shield+direct
	if b.original and b.lane_counts[lane]>=3 and not suppressed and not b.isolated and hit>0:
		hit-=1
		notes.append("Iona remembers this lane. She blocked 1.")
	them+=hit+stored
	if shield: notes.append("Copy blocked %d."%shield)
	if b.life and us>=12: us=11; b.life=false; notes.append("Second Chance held you at 11.")
	var outcome="continue"
	if maxi(us,them)>=12:
		outcome="win" if them>us else "loss"
		if us==them and not d.tie_break: outcome="tie"
	if outcome=="win" and d.who=="iona" and not b.original and not b.isolated:
		outcome="replica" if us<12 else "loss"
		notes.append("Iona laughs. 'You thought I was the original?'")
	if b.extra: notes.append("Extra play. Her powers pause.")
	fill(d,rng)
	return {"pick":i,"lane":lane,"rank":0 if them-d.enemy>us-d.player else 1,"incident":d.incident,
		"player_gain":us-d.player,"witness_gain":them-d.enemy,"player":us,"enemy":them,
		"shield":shield,"copied":d.copy_slot>=0,"outcome":outcome,"number":d.number,
		"forged":forged,"card":id,"detail":" ".join(notes),"action":LANES[lane]}

static func valid(b):
	if not b is Dictionary: return false
	var defaults=fresh()
	for key in defaults:
		if typeof(b.get(key))!=typeof(defaults[key]): return false
	if b.disabled not in [-1,0,1,2]: return false
	if b.hand.size()!=3 or b.attacks.size()!=3 or b.lane_counts.size()!=4: return false
	for id in b.hand:
		if not id is String or not known(id): return false
	for id in b.signals:
		if id not in STORIES: return false
	for v in b.attacks+b.lane_counts+b.seen.values():
		if not v is int or v<0: return false
	for v in b.locks+b.reads:
		if v not in [0,1,2]: return false
	return not open_slots(b).is_empty() and b.fake in [-1,0,1,2] and b.sealed in [-1,0,1,2,3]
