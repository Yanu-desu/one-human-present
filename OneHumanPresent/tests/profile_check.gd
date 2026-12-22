extends SceneTree
const CaseFile=preload("res://session/case.gd")
func _initialize():
	# Use a unique test profile to exercise Copy across a save and reload.
	var f=CaseFile.new()
	f.path="user://blackout-qa-"+str(Time.get_ticks_usec())+".case"
	f.fresh()
	f.phase("deal")
	f.use_copy(1)
	var armed=f.data.duplicate(true)
	f.resolve(1)
	var ok=f.restore() and f.data.copy_slot==-1 and f.data.copy_used
	# Write an incomplete primary save so restore must recover the previous backup.
	var bad=FileAccess.open(f.path,FileAccess.WRITE)
	bad.store_var({"version":3,"phase":"result"})
	bad.close()
	ok=ok and f.restore() and f.data==armed
	for suffix in ["",".bak"]:
		DirAccess.remove_absolute(f.path+suffix)
	f.path=""
	# Verify migration preserves signed evidence without modifying the source profile.
	var old={"version":2,"signed":{"iona":{"heard":true,"manifest":true,"challenged":true,"archive":[]}},"endings":[]}
	var original=old.duplicate(true)
	ok=ok and f.import_ashfall(old) and old==original and f.who()=="mim" and f.data.signed.iona.challenged
	ok=ok and f.data.phase=="opening" and not f.data.copy_used and f.data.copy_slot==-1
	# Compare file hashes before and after reading any installed legacy profiles.
	for profile in ["user://ashfall.case","user://edition.case"]:
		if not FileAccess.file_exists(profile): continue
		var before=FileAccess.get_sha256(profile)
		var source=FileAccess.open(profile,FileAccess.READ)
		ok=ok and f.import_ashfall(source.get_var(false))
		source.close()
		ok=ok and FileAccess.get_sha256(profile)==before
	print("Copy checkpoint, backup and read-only migration: ",ok)
	quit(0 if ok else 1)

