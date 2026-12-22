extends RefCounted
## Optional local ratings. Only the explicit save action writes to disk.

const CASES := ["iona", "mim", "sable", "vesper"]
const LABELS := {
	"difficulty": ["Too easy", "About right", "Too hard"],
	"clarity": ["Unclear", "Partly clear", "Very clear"],
	"confusion": ["Incident details", "Defense choices", "Using cards", "Finding evidence", "Moving around", "Nothing"],
}
const PREFIX := {"difficulty": "fb_d", "clarity": "fb_c", "confusion": "fb_focus"}

var _case := ""
var _path := ""
var answers := {}
var saved := false
var message := ""


#region Rating form and button actions
# Prepare a local feedback form for the current witness.
func open_for(case_id: String, test: bool) -> void:
	_case = case_id if case_id in CASES else ""
	_path = "user://verification-feedback.jsonl" if test else "user://playtest.jsonl"
	_reset()


func _reset() -> void:
	answers.clear()
	saved = false
	message = "" if _case != "" else "Open feedback from an active case."


# Handle edits, reset and explicit submission from the overlay buttons.
func action(id: String) -> void:
	if id == "fb_reset":
		_reset()
		return
	if saved or _case == "":
		return
	if id == "fb_save":
		if answers.is_empty():
			message = "Choose at least one answer to save."
			return
		var record := {"case": _case}
		for field in LABELS:
			if answers.has(field) and answers[field] in LABELS[field]:
				record[field] = answers[field]
		if record.size() != answers.size() + 1:
			message = "Reset the form and select the answers again."
			return
		saved = _append(record)
		message = "Saved in the game’s local data folder." if saved else "Couldn’t save. Check available disk space and try again."
		return
	for field in LABELS:
		for i in LABELS[field].size():
			if id != PREFIX[field] + str(i):
				continue
			var value: String = LABELS[field][i]
			if answers.get(field) == value:
				answers.erase(field)
			else:
				answers[field] = value
			message = ""
			return


#endregion

#region Local response storage
# Stage the old responses and the new JSON line together before replacing the file.
func _append(record: Dictionary) -> bool:
	# Complete a staged copy before replacing the local log. A failed retry
	# leaves the last successful version untouched.
	var staging := _path + ".tmp"
	var exists := FileAccess.file_exists(_path)
	if exists and DirAccess.copy_absolute(_path, staging) != OK:
		return false
	var f := FileAccess.open(staging, FileAccess.READ_WRITE if exists else FileAccess.WRITE)
	if f == null:
		return false
	if f.get_length() > 0:
		f.seek_end(-1)
		if f.get_8() != 10:
			f.store_8(10)
	f.store_line(JSON.stringify(record))
	f.flush()
	var ok := f.get_error() == OK
	f.close()
	if ok and DirAccess.rename_absolute(staging, _path) == OK:
		return true
	DirAccess.remove_absolute(staging)
	return false


#endregion

#region Feedback layout and prompts
# Show the current selections and the status of the last save attempt.
func draw(h) -> void:
	h.plate(200, 40, 880, 640)
	h.txt("PLAYTEST     /     " + _case.to_upper(), 240, 65, 16, h.MINT, h.mono)
	h.txt("How did the interview feel?", 240, 91, 31, h.PAPER, h.headline)
	h.txt("All questions are optional. Only this case and your answers are saved on this device.", 240, 135, 18, h.MUTED, h.body, 800)
	_question(h, "difficulty", "How difficult was the interview?", 181)
	_question(h, "clarity", "How clear were the explanations after each decision?", 279)
	_question(h, "confusion", "What was most confusing?", 377)
	h.line(240, 529, 1040, 529)
	var hint := "Choose an answer again to clear it. Nothing is sent online."
	h.txt(hint if message == "" else message, 240, 547, 18, h.MUTED if message == "" else (h.MINT if saved else h.ALERT), h.body, 800)
	h.button("back", "Back", 240, 599, 150, 48)
	h.button("fb_reset", "New response" if saved else "Reset", 404, 599, 170, 48)
	if saved:
		h.txt("Saved   /   " + _path.get_file(), 614, 611, 17, h.MINT, h.mono, 426, HORIZONTAL_ALIGNMENT_RIGHT)
	elif _case != "":
		h.button("fb_save", "Save locally", 810, 599, 230, 48, true)


# Build one row of choices using the field name to route clicks.
func _question(h, field: String, prompt: String, y: int) -> void:
	h.txt(prompt, 240, y, 19, h.PAPER, h.heavy)
	for i in LABELS[field].size():
		var label: String = LABELS[field][i]
		var selected: bool = answers.get(field) == label
		var x: int = 240 + (i % 3) * 270
		var top: int = y + 32 + (i / 3) * 53
		if saved:
			if selected or (i == 0 and not answers.has(field)):
				h.txt(label if selected else "Skipped", 240, y + 34, 19, h.MINT if selected else h.MUTED)
		else:
			h.button(PREFIX[field] + str(i), ("✓  " if selected else "") + label, x, top, 260, 44, selected)
#endregion
