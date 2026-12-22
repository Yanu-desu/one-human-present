extends RefCounted
## Indexed by witness, incident, then choice in Incidents.CASES source order.
## Each witness uses all six motif permutations so the art never gives away a rank.

# Each pair gives the printed title and the artwork key used by card_face.gd.
const FACES = {
	# Worm cards in Iona's incident order.
	"iona": [
		[["DISCONNECT", "cable"], ["PAPER TRAIL", "ledger"], ["FINISH THE LIST", "monitor"]],
		[["PAIR BY PAIR", "monitor"], ["GATE PAIR", "cable"], ["WINTER REFIT", "ledger"]],
		[["GUEST ACCESS", "ledger"], ["ONE HANDSET", "monitor"], ["STAFF LINE", "cable"]],
		[["NAME REGISTER", "ledger"], ["LOCK AWAY", "cable"], ["PUBLIC DESK", "monitor"]],
		[["MOVE MENUS", "monitor"], ["OFFLINE MENU", "ledger"], ["MORNING CHECK", "cable"]],
		[["END SHARING", "cable"], ["NIGHT ACCESS", "monitor"], ["STANDBY", "ledger"]],
	],
	# Spyware cards in Mim's incident order.
	"mim": [
		[["LIGHT ONLY", "cable"], ["ONE TRIP", "monitor"], ["NIGHT PATROL", "ledger"]],
		[["NOTICES ONLY", "ledger"], ["CLERK CHOICE", "monitor"], ["ALL SITES", "cable"]],
		[["PAUSE LOGINS", "monitor"], ["HOLD CARGO", "ledger"], ["PRIVATE TAB", "cable"]],
		[["TWO NEW KEYS", "monitor"], ["FOOD FIRST", "cable"], ["STAND GUARD", "ledger"]],
		[["STOP COPIES", "cable"], ["NIGHT REPORTS", "ledger"], ["MARK PRIVATE", "monitor"]],
		[["SIGN ALL OUT", "ledger"], ["SECOND CHECK", "cable"], ["RESET ONLY", "monitor"]],
	],
	# Trojan cards in Sable's incident order.
	"sable": [
		[["DEPOT NUMBER", "ledger"], ["PLAIN COPY", "cable"], ["DEPOT SEAL", "monitor"]],
		[["FIELD RADIO", "cable"], ["PRIOR LIST", "ledger"], ["RUN ONCE", "monitor"]],
		[["MAKER SITE", "monitor"], ["PAPER MAP", "ledger"], ["SPONSORED", "cable"]],
		[["REPAIR DESK", "ledger"], ["SHIFT NOTE", "monitor"], ["REMOTE FIX", "cable"]],
		[["PRINTER ONLY", "monitor"], ["DEFER SETUP", "cable"], ["FULL PACKAGE", "ledger"]],
		[["CALL A TECH", "cable"], ["LEAD ACCESS", "monitor"], ["ALL CLERKS", "ledger"]],
	],
	# Ransomware cards in Vesper's incident order.
	"vesper": [
		[["COLD STORAGE", "cable"], ["DAILY TOTAL", "ledger"], ["LIVE MIRROR", "monitor"]],
		[["TEST RESTORE", "monitor"], ["SHIFT LOG", "ledger"], ["LOAN THE PC", "cable"]],
		[["CALL TREE", "ledger"], ["LOCAL ALERT", "cable"], ["STAFF CHAT", "monitor"]],
		[["CLEAN SPARE", "monitor"], ["KEEP SEALED", "cable"], ["READ LOCALLY", "ledger"]],
		[["REPORT DEMAND", "ledger"], ["SAVE THE NOTE", "monitor"], ["PAY FOR KEY", "cable"]],
		[["RATION DRILL", "cable"], ["KITCHEN PLAN", "monitor"], ["DESK COPY", "ledger"]],
	],
}
