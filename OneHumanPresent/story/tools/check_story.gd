extends SceneTree

const Story = preload("res://story/story.gd")
const CUES = {
	"card": 0.35, "print": 1.25, "gate": 2.40, "bunker": 36.0,
	"mim": 3.0, "sable": 3.0, "vesper": 3.0,
	"deal": 0.48, "success": 1.55, "failure": 1.65, "step": 0.32,
	"score_iona": 32.0, "score_mim": 32.0, "score_sable": 32.0, "score_vesper": 32.0,
}

# Validate the speaker and caption pairs consumed by the dialogue player.
func check_lines(cue: Array):
	assert(not cue.is_empty())
	for pair in cue:
		assert(pair.size() == 2)
		for s in pair:
			assert(s is String and not s.is_empty() and s.length() <= 110)

# Check that each introduction explains the threat the player is facing.
func check_briefings():
	# Dystenvia leaves the visible room after her final prologue line.
	var intro = Story.lines("intro")
	assert(intro[0][0] == "Dystenvia" and intro[1][0] == "Printer" and intro[2][0] == "You")
	assert(intro[-2][0] == "Dystenvia" and "intercom" in intro[-2][1] and intro[-1][0] == "Iona")
	var threats = {"iona": "network worm", "mim": "spyware", "sable": "trojan", "vesper": "ransomware"}
	for who in threats:
		var briefing = Story.case_lines(who, "intro") + Story.case_lines(who, "tutorial")
		assert(threats[who] in str(briefing).to_lower())
		assert("verified offline archive" in str(Story.case_lines(who, "recovery")).to_lower())

# Check the cues, evidence and endings referenced by the campaign.
func _initialize():
	check_briefings()
	check_lines(Story.RADIO_WARNINGS)
	for id in ["intro", "tutorial", "tape_saved", "tape_missing", "replay", "loss",
			"victory", "challenge", "recovery", "dystenvia"]:
		var script_lines = Story.lines(id)
		assert(not script_lines.is_empty())
		for line in script_lines:
			assert(line.size() == 2)
			assert(line[0] is String and not line[0].is_empty())
			assert(line[1] is String and line[1].length() <= 110)
	assert(Story.lines("tape_saved")[0] == Story.lines("replay")[0])
	for id in ["platform_list", "gate_recording", "dispatch_note"]:
		assert(Story.fragment(id).length() in range(1, 23))
	for who in ["iona", "mim", "sable", "vesper"]:
		for id in ["intro", "tutorial", "tape_saved", "tape_missing", "replay", "loss",
				"victory", "challenge", "recovery", "dystenvia", "manifest"]:
			check_lines(Story.case_lines(who, id))
		var saved = Story.case_lines(who, "tape_saved")[0]
		assert(saved == Story.case_lines(who, "replay")[0])
		assert(saved[1].begins_with("[") and saved[1].ends_with("]"))
		assert(Story.fact(who) == Story.case_lines(who, "victory")[0][1])
		for note in [Story.title(who), Story.tape_note(who), Story.paper_note(who)]:
			assert(not note.is_empty())
		for id in ["platform_list", "gate_recording", "dispatch_note"]:
			assert(Story.case_fragment(who, id).length() in range(1, 21))
	check_lines(Story.final_lines())
	for id in ["certify", "erase", "amend"]:
		check_lines(Story.ending(id))
	# Check the audio assets used during playback.
	var scores = []
	for id in CUES:
		var stream = AudioStreamWAV.load_from_file("res://story/%s.wav" % id)
		assert(stream and stream.mix_rate == 24000)
		assert(stream.stereo == (id == "bunker"))
		assert(is_equal_approx(stream.get_length(), CUES[id]))
		if id.begins_with("score_"):
			assert(stream.format == AudioStreamWAV.FORMAT_16_BITS)
			var samples = stream.data
			assert(samples.size() == 768000 * 2)
			assert(samples not in scores)
			scores.append(samples)
			# A wrapped tail should change no faster than its neighbouring samples.
			var last = samples.size() - 2
			var seam = absi(samples.decode_s16(0) - samples.decode_s16(last))
			var near = maxi(absi(samples.decode_s16(2) - samples.decode_s16(0)),
					absi(samples.decode_s16(last) - samples.decode_s16(last - 2)))
			assert(seam <= near + 40)
			# Inspect every 24th sample to catch silence or accidental clipping.
			var peak = 0
			for offset in range(0, samples.size(), 48):
				peak = maxi(peak, absi(samples.decode_s16(offset)))
			assert(peak > 1500 and peak < 30000)
	assert(scores.size() == 4)
	print("Story and sound checks passed.")
	quit()
