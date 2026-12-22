extends RefCounted
const Rules=preload("res://rules/defense.gd")
const GATE = "gate_recording"
const CASES = ["iona","mim","sable","vesper"]
# Map saved conversations back to the object the player was facing.
const WALK_TARGETS = {
	"passage":"manifest",
	"tape_saved":"tape_deck", "tape_missing":"tape_deck", "replay":"tape_deck",
	"recovery":"tape_deck", "manifest":"manifest", "dystenvia":"dystenvia", "challenge":"dystenvia"
}
# These fields travel with a signed case when the player revisits it.
const EVIDENCE = ["archive","visited","heard","manifest","challenged","history","copy_used","advice_used"]

var data:Dictionary={}
var rng=RandomNumberGenerator.new()
var path="user://blackout.case"
var imported=false
var save_failed=false

#region Case identity, setup and retries
func who():
	return data.get("who","iona")

func ordinal():
	return CASES.find(who())+1

func incident():
	return Rules.Incidents.CASES[who()][data.incident]

func fresh(dueling=false):
	_begin("iona",{},[],dueling)
	imported=false
	data.phase="briefing"
	checkpoint()

# Reset one interview while carrying the signed records and endings forward.
func _begin(id,records,endings,dueling=false):
	data={"version":3,"who":id,"signed":records,"endings":endings,"ending":"","phase":"opening",
		"number":1,"archive":[],"visited":[],"history":[],"deck":[],"incident":-1,
		"player":0,"enemy":0,"copy_used":false,"advice_used":false,"tie_break":false,
		"challenged":false,"won":false,"previous_room":"deal","heard":false,"manifest":false}
	if dueling: data.duel=Rules.Duel.fresh()
	Rules.draw(data,rng)

# A retry resets scores but keeps spent Copy and advice tokens spent.
func retry():
	var used=data.copy_used
	var asked=data.advice_used
	_begin(who(),data.signed,data.endings,data.has("duel"))
	data.copy_used=used
	data.advice_used=asked
	phase("deal")

#endregion

#region Signed reports and ending choices
func next_id():
	for id in CASES:
		if not data.signed.has(id): return id
	return ""


func launch():
	var target=next_id()
	if data.phase!="closed" or target=="": return false
	_begin(target,data.signed,data.endings,data.has("duel"))
	checkpoint()
	return true

# Snapshot the evidence so later rounds cannot edit this signed report.
func sign():
	if not data.won: return
	var entry={}
	if data.has("duel"): entry.signals=data.duel.signals
	for key in EVIDENCE: entry[key]=data[key]
	data.signed[who()]=entry.duplicate(true)
	phase("closed")

# Reopen a completed interview with its own clues and decision history.
func review(id):
	if not data.signed.has(id) or data.phase not in ["closed","choice","credits"]: return false
	_begin(id,data.signed,data.endings,data.has("duel"))
	for key in EVIDENCE: data[key]=data.signed[id][key]
	if data.has("duel"): data.duel.signals=data.signed[id].get("signals",[])
	data.won=true
	phase("closed")
	return true

# Amend requires all four reports and challenges in both the first and last cases.
func hidden_record():
	var names=[]
	for report in data.signed.values():
		names.append_array(report.get("signals",[]))
	return "Root Access" in names and "Deleted Interview" in names

func can_amend():
	return next_id()=="" and (hidden_record() or (data.signed.iona.challenged and data.signed.vesper.challenged))

func decide(id):
	if data.phase!="choice" or next_id()!="" or id not in ["certify","erase","amend"]: return false
	if id=="amend" and not can_amend(): return false
	data.ending=id
	phase("ending")
	return true

func finish_ending():
	if data.ending not in data.endings: data.endings.append(data.ending)
	phase("credits")


#endregion

#region Evidence and investigation progress
func archive(ids):
	for id in ids:
		if id not in data.archive: data.archive.append(id)

# Record what the player actually examined and unlock follow-up dialogue.
func visit(id):
	if id not in data.visited: data.visited.append(id)
	if id in ["tape_saved","replay"]: data.heard=true
	if id=="passage": archive([GATE])
	if id=="manifest": data.manifest=true
	if id=="challenge": data.challenged=true
	checkpoint()


#endregion

#region Card abilities, scoring and round transitions
# Arm the shield on a displayed slot. The player can still choose another card.
func use_copy(slot):
	if data.phase!="deal" or data.copy_used or slot not in [0,1,2] or slot==data.blocked: return false
	if data.has("duel") and (data.duel.jam or not Rules.Duel.available(data,slot)): return false
	data.copy_used=true
	data.copy_slot=slot
	checkpoint()
	return true

# Find the breach in the shuffled hand and disable that slot.
func ask_overseer():
	if data.phase!="deal" or data.advice_used: return false
	data.advice_used=true
	if not data.has("duel"): data.blocked=data.order.find(2)
	checkpoint()
	return true

func ransom():
	if not data.has("duel") or not Rules.Duel.pay(data): return false
	checkpoint()
	return true

# Resolve the selected card exactly once.
func resolve(index,lane=-1):
	var result=Rules.Duel.play(data,index,lane) if data.has("duel") else Rules.play(data,index)
	if result.is_empty(): return false
	if lane in [0,1,2,3]: result.lane=lane
	data.copy_slot=-1
	data.result=result
	data.history.push_front(result.duplicate(true))
	if data.history.size()>16: data.history.pop_back()
	if result.rank==0: archive([GATE])
	data.won=result.outcome=="win"
	phase("result")
	return true

# Commit the result after the player has read the receipt.
func advance():
	if data.phase!="result": return
	var r=data.result
	match r.outcome:
		"replica":
			var b=data.duel
			b.original=true
			b.hand.clear()
			b.attacks.clear()
			b.extra=false
			data.player=r.player
			data.enemy=0
			data.number+=1
			data.tie_break=false
			Rules.draw(data,rng)
			b.warning="Original online. She remembers your moves."
			data.phase="deal"
		"loss": data.phase="loss"
		"win": data.phase="victory"
		"continue","tie":
			# On a tie, deal again from the previous totals.
			data.tie_break=r.outcome=="tie"
			if r.outcome!="tie":
				data.player=r.player
				data.enemy=r.enemy
			data.number+=1
			Rules.draw(data,rng)
			data.phase="deal"
	checkpoint()

#endregion

#region Checkpoint writes, validation and recovery
func phase(name):
	data.phase=name
	checkpoint()

# Read back the temporary save before replacing the last working checkpoint.
func checkpoint():
	if path.is_empty(): return
	var temp=path+".tmp"
	var f=FileAccess.open(temp,FileAccess.WRITE)
	save_failed=true
	if f==null: return
	if data.has("duel"): data.duel.rng_state=rng.state
	f.store_var(data)
	f.flush()
	var error=f.get_error()
	f.close()
	if error!=OK or _read(temp).is_empty(): return
	if FileAccess.file_exists(path) and not _read(path).is_empty():
		if DirAccess.copy_absolute(path,path+".bak")!=OK: return
	if DirAccess.rename_absolute(temp,path)!=OK: return
	save_failed=false


# Reject malformed saves and bookmarks that cannot resume a valid line.
func _read(file):
	if not FileAccess.file_exists(file): return {}
	var f=FileAccess.open(file,FileAccess.READ)
	if not f or f.get_length()<8 or f.get_length()>200000: return {}
	var value=f.get_var(false)
	f.close()
	if not Rules.valid(value): return {}
	if value.has("bookmark"):
		var mark=value.bookmark
		if not mark is Dictionary or not mark.get("cue") is String or not mark.get("index") is int: return {}
		if mark.index<0: return {}
		match value.get("phase"):
			"opening":
				if mark.cue not in ["intro","tutorial"]: return {}
			"walk":
				if mark.cue not in WALK_TARGETS: return {}
			"victory","loss","final","ending":
				if mark.cue!=value.phase: return {}
			_: return {}

	if not value.get("signed") is Dictionary or value.signed.size()>4: return {}
	if value.get("ending") not in ["","certify","erase","amend"]: return {}
	if value.phase in ["final","choice","ending","credits"] and value.signed.size()!=4: return {}
	if value.phase in ["credits","ending"] and value.ending=="": return {}
	for i in value.signed.size():
		var id=CASES[i]
		var record=value.signed.get(id)
		if not record is Dictionary: return {}
		for key in ["history","archive","visited"]:
			if not record.get(key) is Array: return {}
		if not record.get("signals",[]) is Array: return {}
		for signal_id in record.get("signals",[]):
			if signal_id not in Rules.Duel.STORIES: return {}
		for item in record.history:
			if not Rules.valid_result(id,item): return {}
		for key in ["heard","manifest","challenged","copy_used","advice_used"]:
			if not record.get(key) is bool: return {}
	return value

# The old numbered hands cannot be replayed as defense decisions. Carry
# signed case evidence and endings forward, restarting the unfinished case.
func import_ashfall(old):
	if not old is Dictionary or old.get("version")!=2 or not old.get("signed") is Dictionary: return false
	if old.signed.size()>4 or not old.get("endings") is Array: return false
	var records={}
	for i in old.signed.size():
		var id=CASES[i]
		var rec=old.signed.get(id)
		if not rec is Dictionary: return false
		var kept={"history":[],"visited":[],"copy_used":false,"advice_used":false}
		for flag in ["heard","manifest","challenged"]:
			if not rec.get(flag) is bool: return false
			kept[flag]=rec[flag]
		kept.archive=[GATE] if rec.heard or (rec.get("archive") is Array and GATE in rec.archive) else []
		records[id]=kept
	_begin(CASES[mini(3,records.size())],records,old.endings.duplicate())
	if records.size()==4:
		for key in EVIDENCE: data[key]=records.vesper[key]
		data.won=true
		data.phase="final"
	elif records.is_empty(): data.phase="briefing"
	imported=true
	return true

# Try the primary save and backup before looking for older profiles.
func restore():
	if path.is_empty(): return false
	for file in [path,path+".bak"]:
		var saved=_read(file)
		if not saved.is_empty():
			data=saved
			if data.has("duel") and data.duel.get("rng_state") is int: rng.state=data.duel.rng_state
			imported=false
			return true
	if path=="user://blackout.case" and not FileAccess.file_exists(path) and not FileAccess.file_exists(path+".bak"):
		for old_path in ["user://ashfall.case","user://ashfall.case.bak","user://edition.case","user://release.case","user://campaign.case"]:
			if not FileAccess.file_exists(old_path): continue
			var f=FileAccess.open(old_path,FileAccess.READ)
			if f and f.get_length()<200000 and import_ashfall(f.get_var(false)): return true
	return false

#endregion
