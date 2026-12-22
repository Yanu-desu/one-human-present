extends SceneTree

const Feedback = preload("res://ui/feedback.gd")
var checks := 0
var failures := 0


func check(condition: bool, context: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error(context)


# Use a temporary response log to exercise the form without touching player ratings.
func _initialize() -> void:
	var form := Feedback.new()
	form.open_for("iona", true)
	check(form._path == "user://verification-feedback.jsonl", "Dedicated verification path")
	var path := "user://feedback-check-%d-%d.jsonl" % [OS.get_process_id(), Time.get_ticks_usec()]
	form._path = path
	form.action("fb_save")
	check(not form.saved and form.message != "", "Validation for empty response")
	form.action("fb_d4")
	form.action("fb_d-1")
	form.action("fb_c1st")
	check(form.answers.is_empty(), "Unknown actions ignored")
	form.action("fb_d1")
	form.action("fb_d1")
	check(form.answers.is_empty(), "Repeated selection clears one answer")
	form.action("fb_d2")
	form.action("fb_reset")
	check(form.answers.is_empty() and form.message == "", "Reset clears draft")
	form.action("fb_focus2")
	form.action("back")
	check(not FileAccess.file_exists(path), "Closing or editing never saves")
	form.action("fb_save")
	check(form.saved and FileAccess.file_exists(path), "Optional fields may be skipped")
	# Keep the first response for comparison after another submission.
	var first := FileAccess.get_file_as_string(path)
	check(JSON.parse_string(first) == {"case": "iona", "confusion": "Using cards"}, "Readable local choices only")
	form.action("fb_save")
	form.action("fb_c0")
	check(FileAccess.get_file_as_string(path) == first and form.answers.size() == 1, "Ignore double submit")
	form.open_for("sable", true)
	form._path = path
	check(not form.saved and form.answers.is_empty(), "New case clears the form")
	form.action("fb_c0")
	form.action("fb_c2")
	form.action("fb_d1")
	form.action("fb_focus5")
	form.action("fb_save")
	var data := FileAccess.get_file_as_string(path)
	# Read back the individual JSON records and check the saved answers.
	var lines := data.split("\n", false)
	check(form.saved and lines.size() == 2 and data.begins_with(first), "Append without rewriting prior answers")
	var expected := {"case": "sable", "clarity": "Very clear", "difficulty": "About right", "confusion": "Nothing"}
	check(JSON.parse_string(lines[-1]) == expected, "Only latest selection stored")
	form.open_for("unlisted case", true)
	form._path = path
	form.action("fb_d0")
	form.action("fb_save")
	check(not form.saved and FileAccess.get_file_as_string(path) == data, "Unknown cases cannot write data")
	form.open_for("vesper", true)
	form._path = path + "/unavailable.jsonl"
	form.action("fb_focus3")
	form.action("fb_save")
	check(not form.saved and form.message != "" and form.answers.size() == 1, "Write failure retains answers")
	form._path = path
	form.action("fb_save")
	check(form.saved and FileAccess.get_file_as_string(path).split("\n", false).size() == 3, "Retry records exactly one response")
	check(not FileAccess.file_exists(path + ".tmp"), "No staging file remains")
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	print("Playtest feedback: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
