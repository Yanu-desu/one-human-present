extends SceneTree
const Story=preload("res://story/story.gd")
var entries=[]
# Match speech.gd's recording IDs and list each spoken line only once.
func collect(lines):
	for line in lines:
		if line[0] not in ["You","Dystenvia","Iona","Mim","Sable","Vesper"]: continue
		var id=(line[0]+"|"+line[1]).md5_text().left(16)
		var entry={"id":id,"speaker":line[0],"text":line[1]}
		if entry not in entries: entries.append(entry)
# Collect all branches, including radio advice, then export the VoiceLab script.
func _initialize():
	for cue in Story.SCENES:
		for who in Story.CASES: collect(Story.case_lines(who,cue))
	collect(Story.final_lines())
	collect(Story.RADIO_WARNINGS)
	for id in Story.ENDINGS: collect(Story.ending(id))
	var output=ProjectSettings.globalize_path("res://../VoiceLab/")
	DirAccess.make_dir_recursive_absolute(output)
	var file=FileAccess.open(output.path_join("lines.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify(entries,"  "))
	file.close()
	print("Spoken lines ",entries.size())
	quit()

