extends RefCounted

#region Radio advice and opening interview
# Advice lines are indexed by the blocked slot the player sees.
const RADIO_WARNINGS = [
	["Dystenvia", "Cross out card one. That's the worst risk."],
	["Dystenvia", "Leave card two alone. It's too dangerous."],
	["Dystenvia", "Drop card three. We can't afford that risk."],
]

## Each cue is [speaker, subtitle]. Tape sequences start with a sound caption.
# Iona introduces the shelter, the rules and the first set of evidence.
const SCENES = {
	"intro": [
		["Dystenvia", "The fans in the sealed wing just slowed again. A woman’s sharing her mask with her boy. He’s turning blue."],
		["Printer", "OCCUPANCY CHECK     /     BODIES DETECTED   2     /     HUMANS PRESENT   1"],
		["You", "One human? Dystenvia, it’s just you and me in here. Which one of us did it leave out?"],
		["Dystenvia", "You’ve been my best friend since we were six. I know you’re human. I need you to believe I am too."],
		["You", "I was the evacuation clerk. I got them in before the ash buried the city. Why can’t I let them out?"],
		["Dystenvia", "The head count controls the doors and the air supply. You need four signed statements to change it."],
		["You", "You said malware took over the records. Why is there a woman chained to my desk?"],
		["Dystenvia", "She’s a projection. All four programs stole faces from the women in our old safety films."],
		["Dystenvia", "I’ll oversee the interviews from behind the one-way glass. You’ll hear me on the intercom."],
		["Iona", "I’m Iona. A network worm. I spread from computer to computer on my own. I know every name at every gate."],
	],
	"tutorial": [
		["Dystenvia", "Can you hear me? To slow a worm down, cut infected computers off from the rest of the network."],
		["Dystenvia", "Pick one of three defense cards. The best defense saves a recording and hurts her the most."],
		["Dystenvia", "Corruption measures the damage. At twelve, she has to sign. If you hit twelve first, we start over."],
		["Dystenvia", "Once per interview, Copy makes a backup. It blocks up to two points of damage for this round only."],
	],
	"tape_saved": [
		["Gate 6", "[Click. Gate buzzer. Dystenvia calls your name. A second click and buzz cut across the last syllable.]"],
		["You", "Play the last second again."],
		["Dystenvia", "I thought that was an echo. Hear the little click before each one?"],
		["Iona", "A girl handed me ticket fourteen. A minute later her father handed me the same ticket."],
	],
	"tape_missing": [
		["Dystenvia", "No gate recording yet. Pick the strongest defense to save it."],
		["Iona", "If you get my signature, they’ll let you search the archives."],
	],
	"recovery": [
		["Iona", "Three places to look for the gate recording. I’ve been in two of them."],
		["Dystenvia", "Restore the verified offline archive. It was disconnected. She couldn’t reach it."],
	],
	"replay": [
		["Gate 6", "[Click. Gate buzzer. Dystenvia calls your name. A second click and buzz cut across the last syllable.]"],
		["Dystenvia", "That second sound has its own click. The gate relay fired twice."],
		["You", "You sound scared."],
		["Dystenvia", "You’d gone through already. I remember trying to see you through the wire."],
	],
	"loss": [
		["Dystenvia", "You forgot my name for a minute. Look at the glass. I’m still here. We can try again."],
	],
	"victory": [
		["Iona", "Seat 14 appears twice on the evacuation list."],
		["Dystenvia", "One signature. Three to go. Check the tape against the paper list before we move on."],
	],
	"challenge": [
		["You", "One entry on the paper manifest. Why did the gate sound twice?"],
		["Dystenvia", "I used to count those buzzers on the night shift. One per person."],
		["Iona", "I had two people for one seat. Which one was I supposed to leave in the ash?"],
	],
	"dystenvia": [
		["Dystenvia", "You used to tap the desk twice when you needed me to cover your shift."],
		["You", "I still do that?"],
		["Dystenvia", "I can see you doing it through the glass right now."],
	],
	"manifest": [
		["Paper manifest", "Gate 6. One admission. Seat 14. The ink has bled through to the sheet below."],
		["You", "I remember pressing down hard enough to snap the point."],
	],
}

# Short labels for evidence collected during the opening case.
const FRAGMENTS = {
	"platform_list": "Platform list",
	"gate_recording": "Gate 6 · A voice",
	"dispatch_note": "Dispatch note",
}

static func lines(id: String) -> Array:
	return SCENES.get(id, []).duplicate(true)

static func fragment(id: String) -> String:
	return FRAGMENTS.get(id, "")


#endregion

#region Witness reports and evidence labels
# Case summaries and evidence text for the records screen.
## Fragment keys are stable across interviews. Their labels and testimony belong to a case.
const CASES = {
	"iona": {
		"title": "The second bell",
		"fact": SCENES["victory"][0][1],
		"tape": "Two gate buzzers",
		"paper": "One admission",
		"fragments": FRAGMENTS,
	},
	"mim": {
		"title": "A borrowed face",
		"fact": "Two people passed on badge 06.",
		"tape": "Two overlapping pulses",
		"paper": "One badge issued",
		"fragments": {
			"platform_list": "Visitor badges",
			"gate_recording": "Two pulses",
			"dispatch_note": "Intake photograph",
		},
	},
	"sable": {
		"title": "The price of ink",
		"fact": "You signed the order allowing shared badges.",
		"tape": "Clerk’s seal after closing",
		"paper": "No late approvals",
		"fragments": {
			"platform_list": "Locker inventory",
			"gate_recording": "Closing bell",
			"dispatch_note": "Seal receipt",
		},
	},
	"vesper": {
		"title": "The air we owed",
		"fact": "The census fell to 420. Ventilation fell with it.",
		"tape": "Air for 420",
		"paper": "637 physical crossings",
		"fragments": {
			"platform_list": "Ward census",
			"gate_recording": "Ventilation log",
			"dispatch_note": "Night rounds",
		},
	},
}

#endregion

#region Recordings and later interviews
# Reuse the same recording captions whenever these clues are replayed.
const PULSES = ["Intake", "[Two heart monitors overlap. A quick pulse skips a beat. The slower one keeps going.]"]
const SEAL = ["Gate 6", "[The closing bell rings. A seal lever squeaks and comes down hard. Twice.]"]
const AIR = ["Ward fan", "[A relay drops. The fan slows. The recorded air allowance settles at 420 people.]"]

# Later witnesses share cue names so the session can use one dialogue flow.
const INTERVIEWS = {
	"mim": {
		"intro": [
			["Dystenvia", "Mim is spyware. She recorded patients at the gate clinic without their knowledge. She saw who got in."],
			["Mim", "The nurse wrote down every heartbeat. When she ran out of paper she used the backs of death certificates."],
			["You", "That lens in your eye just read my badge. Why does the screen say you’re me?"],
			["Mim", "I’ve worn your name so long I answer to it. Try calling me."],
		],
		"tutorial": [
			["Mim", "Hiding your hands under the desk again? You did that when the nurse asked who died on your shift."],
			["Dystenvia", "Keep private details off that computer. Use trusted security software to check for spyware."],
		],
		"tape_saved": [
			PULSES,
			["You", "The slow one. I used to hear it at every shift inspection."],
			["Dystenvia", "I’d hold my breath to slow mine down. The nurse always caught me."],
		],
		"replay": [
			PULSES,
			["Mim", "That borrowed heartbeat frightened me. Does that make the fear mine?"],
		],
		"tape_missing": [
			["Dystenvia", "The medical tape is missing. The best defense saves it. We can also recover it after she signs."],
		],
		"recovery": [
			["Mim", "There’s a verified offline archive at the clinic. I’ve always wondered what they kept from me."],
		],
		"loss": [
			["Dystenvia", "You called me by the nurse’s name. Let’s start again."],
		],
		"victory": [
			["Mim", CASES["mim"]["fact"]],
			["Mim", "I can sign that. I was there for both of them. In a way."],
		],
		"manifest": [
			["Badge register", "Badge 06. Issued once, to the evacuation clerk. No replacement issued."],
			["You", "There’s a pinhole through the zero. That was mine."],
		],
		"challenge": [
			["You", "Two pulses at once. They’re both filed under my badge."],
			["Dystenvia", "I remember you passing it back through the wire. You said the guard would understand."],
			["You", "Did he?"],
			["Dystenvia", "He asked if he could do the same for his wife."],
		],
		"dystenvia": [
			["Dystenvia", "Mim keeps practicing your laugh. She gets the hitch right. I wish she’d stop."],
		],
	},
	"sable": {
		"intro": [
			["Sable", "Two people walked in on one badge. I keep the gate orders. I can tell you who allowed it."],
			["You", "Then sign your statement, Sable. You can hear them choking through the wall."],
			["Sable", "Once I sign, they’ll cut my power to run a ventilator. You see why I’d like you to lose."],
		],
		"tutorial": [
			["Sable", "The guard who installed me thought I was an official update for the ticket printer."],
			["Dystenvia", "She’s a Trojan. She passes for software you trust. Check the source before you run a program."],
		],
		"tape_saved": [
			SEAL,
			["Dystenvia", "That squeak. We used to oil the hinge with the drippings from the soup pot."],
			["You", "I kept that seal under my desk. Nobody else had a key."],
		],
		"replay": [
			SEAL,
			["Sable", "One impression for the office. One for the families. I kept both."],
		],
		"tape_missing": [
			["Dystenvia", "No recording of the closing bell. A strong defense can still save it, or we can recover it later."],
		],
		"recovery": [
			["Sable", "My signature gives you access to the verified offline archive. The closing bell is on that tape."],
		],
		"loss": [
			["Sable", "We can carry that balance forward. Take a moment to find your own handwriting."],
		],
		"victory": [
			["Sable", CASES["sable"]["fact"]],
			["You", "I crossed the last letter twice. My hand always shook in the cold."],
		],
		"manifest": [
			["Closing ledger", "Gate office closed at the bell. No late approvals recorded."],
			["Dystenvia", "See that neat little oval? The day supervisor drew it before going home."],
		],
		"challenge": [
			["You", "No approvals after closing. But the seal comes down after the bell."],
			["Dystenvia", "You asked me to keep the queue quiet. I stood on a chair and sang until my voice went."],
		],
		"dystenvia": [
			["Dystenvia", "That mask is a copy of the face on the old access passes. I used to wave people through on sight."],
		],
	},
	"vesper": {
		"intro": [
			["Vesper", "Your signature got them inside. I keep the head count. I saw what happened when the doors shut."],
			["Dystenvia", "Vesper is ransomware. She locked the census files. She wants payment to unlock them."],
			["Vesper", "How much is that boy’s next breath worth to you, clerk?"],
		],
		"tutorial": [
			["Vesper", "Call it a rescue fee if the word ransom bothers you."],
			["Dystenvia", "Even if we pay, she might keep the files locked. Protect the clean backups. Keep them offline."],
		],
		"tape_saved": [
			AIR,
			["Dystenvia", "I can hear the fan through this wall. It’s still turning at that speed."],
		],
		"replay": [
			AIR,
			["You", "Nobody turned the dial. The relay did it when the census came in."],
		],
		"tape_missing": [
			["Dystenvia", "We still need the ventilation log. Choose the best defense or recover it once she signs."],
		],
		"recovery": [
			["Vesper", "One copy of the ventilation log escaped me. They put it in a verified offline archive."],
		],
		"loss": [
			["Dystenvia", "You went quiet when the fan slowed. Stay with me this time."],
		],
		"victory": [
			["Vesper", CASES["vesper"]["fact"]],
			["Vesper", "I locked the records after the fans slowed. Your signature was there long before mine."],
		],
		"manifest": [
			["Counter slip", "Residential wing. Mechanical tally at lockdown. 637 crossed in. No departures."],
			["You", "The brass wheel advanced every time somebody pushed through."],
		],
		"challenge": [
			["You", "637 people inside. Air for 420. The wheel counted 217 more than the fan did."],
			["Dystenvia", "Seal that slip with the ventilation log. Now we can prove how much air to ask for."],
		],
		"dystenvia": [
			["Dystenvia", "I put my hand over the vent. Someone on the other side knocked twice."],
		],
	},
}

#endregion

#region Final testimony and endings
# Play after all four reports are signed, before the final decision.
const REVELATION = [
	["You", "I remember the wire now. I handed you my badge after I crossed. I wanted you inside before the ash hit."],
	["Dystenvia", "You signed the same exception for hundreds of families. We thought we’d found them beds."],
	["You", "At midnight the shelter merged every repeated badge. It cut the air for everyone it stopped counting."],
	["Dystenvia", "It looked up our badge and found one name."],
	["Dystenvia", "How long did you spend trying to work out which of us was human?"],
	["You", "Long enough to be ashamed."],
	["You", "Two humans present. I’m ready to sign."],
	["Printer", "RESIDENTIAL WING   /   Awaiting clerk’s signature."],
]

# Each decision ID points to the closing exchange before the credits.
const ENDINGS = {
	"certify": [
		["Printer", "Census certified. Residential wing open. Ventilation set for 420."],
		["You", "The door opens. Two men carry the boy out on a blanket. His mother is still squeezing the breathing bag."],
		["Dystenvia", "When the door closes tonight, who gets counted tomorrow?"],
	],
	"erase": [
		["Printer", "Registry erased. Manual ventilation available."],
		["Dystenvia", "Hold that lever. I’ll open the doors from here."],
		["You", "The fans speed up. The boy gets a bed. His mother asks if his father made it through Gate Six."],
		["You", "I just erased the only list that could have told her."],
	],
	"amend": [
		["Printer", "Physical tally accepted. Ventilation set for 637. Rescue channel open."],
		["You", "This is the evacuation clerk. I signed the shared badge order. My count cut the air to the wing."],
		["You", "We have 637 crossings. We need medics at Gate Six. I’ll stay on this frequency."],
		["Dystenvia", "The boy’s breathing on his own. His mother just asked me where to return the mask."],
		["Printer", "INTERVIEW ROOM + OBSERVATION BOOTH    /    BODIES DETECTED   2    /    HUMANS PRESENT   2"],
	],
}

#endregion

#region Dialogue and evidence lookups
# Look up the cue in the opening script or the selected witness interview.
static func case_lines(who: String, id: String) -> Array:
	return lines(id) if who == "iona" else INTERVIEWS.get(who, {}).get(id, []).duplicate(true)

static func title(who: String) -> String:
	return CASES.get(who, {}).get("title", "")

static func fact(who: String) -> String:
	return CASES.get(who, {}).get("fact", "")

# Resolve a shared evidence ID to the wording for this particular witness.
static func case_fragment(who: String, id: String) -> String:
	return CASES.get(who, {}).get("fragments", {}).get(id, "")

static func tape_note(who: String) -> String:
	return CASES.get(who, {}).get("tape", "")

static func paper_note(who: String) -> String:
	return CASES.get(who, {}).get("paper", "")

static func ending(id: String) -> Array:
	return ENDINGS.get(id, []).duplicate(true)

static func final_lines() -> Array:
	return REVELATION.duplicate(true)
#endregion
