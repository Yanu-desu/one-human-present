extends RefCounted
## Each choice pairs the action with its consequence. Defense.draw shuffles
## indices for display. Preserve the source order and existing incident IDs.
## See Planning/defensive-sources.md for the guidance behind each decision.

# Threat names used to introduce each witness.
const TYPES = {
	"iona": "Network worm",
	"mim": "Spyware",
	"sable": "Trojan",
	"vesper": "Ransomware",
}

# Plain-language descriptions for the player before choosing a defense.
const TRAITS = {
	"iona": "She copies herself between connected machines without waiting for a click.",
	"mim": "She quietly watches what you type and steals private information.",
	"sable": "She hides harmful software inside something that looks useful.",
	"vesper": "She locks your files and demands payment to give them back.",
}

# Card order is contained, partial defense, breach. Append new incidents
# within each case so that existing checkpoint and review indices stay valid.
const CASES = {
	# Iona tests whether the player can contain a spreading worm.
	"iona": [
		{
			"title": "The last ten names",
			"scene": "A worm alarm sounds on the gate PC. Ten people still need bunks. The duty team has a paper register.",
			"cards": [
				["Take the PC off the network and call the duty team.", "A clerk inks ten names by hand. Cutting the network link limits where a worm can copy itself while help arrives."],
				["Use the register and leave a note for the next shift.", "Ten people get bunks, but the worm can spread while the PC sits idle. Cut the network link and report the alarm."],
				["Finish the list on screen before calling for help.", "A second gate rings before you finish. Disconnect the affected PC as soon as the worm alarm sounds."],
			],
		},
		{
			"title": "Seven minutes of light",
			"scene": "Six ticket machines need the same urgent security update. You have enough generator time to restart them in pairs.",
			"cards": [
				["Update each pair before the generator goes dark.", "Lines wind down the stairs, but every machine gets the fix. Updating in stages keeps some counters open."],
				["Update the two machines nearest the gate tonight.", "The busiest pair is covered. The four quieter machines still have the flaw, so schedule their updates promptly."],
				["Keep all six selling tickets until the winter refit.", "Every desk still has a known weakness. Install urgent security fixes as soon as possible."],
			],
		},
		{
			"title": "A call through the ash",
			"scene": "A convoy needs Wi-Fi to call home. Its phones came from an infected camp. The router has an isolated guest network.",
			"cards": [
				["Put the convoy on the separate guest network.", "One family gets through. A separate guest network lets visitors call without giving infected phones a route to the staff PCs."],
				["Offer the staff connection to one convoy phone.", "Fewer devices join, but even one infected phone could reach staff machines. Keep visitors on the guest network."],
				["Open the staff network to the convoy until curfew.", "Even a short visit gives infected devices time to reach staff machines. Use an isolated guest network."],
			],
		},
		{
			"title": "The names under the ice",
			"scene": "A stranger finds a USB drive marked MISSING at the old station. Families press against the glass for news.",
			"cards": [
				["Log it for the tech team and take names on paper.", "Families wait for answers. Keeping a found drive out of working PCs protects them from worms on removable storage."],
				["Lock the drive in a drawer until the next shift.", "No machine is exposed yet. Label and report unknown drives so the next clerk knows the risk and can arrange a safe review."],
				["Let the public desk check the names before curfew.", "The public desk shares the shelter network. A found drive can carry a worm, so hand it to trained staff for review."],
			],
		},
		{
			"title": "One machine too old",
			"scene": "The maker no longer fixes the canteen PC. A supported spare can replace it, but moving the menu takes a whole shift.",
			"cards": [
				["Spend the shift moving menus to the updated spare.", "Supper is chalked on a wall. A supported machine can receive security fixes when new weaknesses turn up."],
				["Keep the old PC offline for menu work this month.", "Isolation limits network spread while you plan a replacement. The old software still has flaws the maker will never fix."],
				["Keep the old PC online and check it every morning.", "Daily checks cannot repair a flaw in abandoned software. Replace the PC or keep it off the network."],
			],
		},
		{
			"title": "The unlit concourse",
			"scene": "The ticket booth has closed for good. Its old file sharing still connects all the bunkhouse PCs. Nobody uses it.",
			"cards": [
				["Have maintenance retire the unused sharing service.", "The empty folder vanishes. Turning off unused file sharing closes one route a worm might take."],
				["Limit the old share to the night clerks for now.", "Fewer people have access, but the service is still running. Turn off sharing when nobody needs it."],
				["Leave it available in case the booth opens again.", "The booth stays dark, yet its service remains reachable. Retire unused services and reassess them if the job returns."],
			],
		},
	],
	# Mim tests how the player responds to spyware.
	"mim": [
		{
			"title": "A light that listens",
			"scene": "A torch app asks for the microphone outside the witness room. The handset has a built-in light.",
			"cards": [
				["Use the built-in light and deny microphone access.", "The stairs are lit. An app needs a clear reason to use the microphone, especially where people speak in confidence."],
				["Allow the microphone once, just for this trip.", "The permission expires later, but it covers this interview. Deny access when the feature has no need for sound."],
				["Allow sound during every night patrol with the torch.", "Each trip past the witness room gives the app another chance to listen. Grant only permissions the task needs."],
			],
		},
		{
			"title": "The dictionary in the ward",
			"scene": "An approved translation add-on needs the public notice site. The same browser holds private burial records.",
			"cards": [
				["Limit the add-on to the public notice site.", "Volunteers translate the notices. Restricting site access keeps the add-on from reading unrelated private pages."],
				["Let each clerk choose when the add-on can run.", "A click is needed each time, but a tired clerk could still allow access to a burial page. Limit it to the notice site."],
				["Let it work on every page to save the clerks time.", "Burial records fall within its reach. Even useful browser tools should see only the sites required for their job."],
			],
		},
		{
			"title": "The second signature",
			"scene": "A new toolbar appears and the relief portal opens strange pages. The clerk is about to sign a shipment release.",
			"cards": [
				["Pause sign-ins and have trusted staff check the PC.", "The truck waits while staff check the strange redirects for malware. Keep passwords off a suspect PC."],
				["Hold the shipment and close the browser for now.", "No password is entered, but closing a window may leave spyware in place. Report the symptoms and get a security scan."],
				["Use a private window to sign before the truck leaves.", "Private browsing limits local history but cannot protect you from spyware on this PC. Use a clean device."],
			],
		},
		{
			"title": "A borrowed password",
			"scene": "Mim captured the clerk’s password. It also opens the food ledger. The infected PC is sealed and a clean spare is ready.",
			"cards": [
				["Give each exposed account a new, unique password.", "The line grows while two passwords change. Replacing every reused password stops the stolen one working at another door."],
				["Change the food password first and leave mail for dawn.", "The ledger gets a new lock, but the stolen password still opens mail. Change it everywhere it was reused from a clean device."],
				["Post a guard at the sealed PC and keep both passwords.", "A guard cannot stop someone signing in elsewhere. Replace exposed passwords promptly."],
			],
		},
		{
			"title": "Mail for a dead man",
			"scene": "The mail password is new. A rule still sends copies of every message to a clerk who died before the thaw.",
			"cards": [
				["Remove the rule and report the leak for review.", "The copies stop. Check forwarding rules after an account takeover, since changing a password can leave automatic delivery intact."],
				["Move the witness reports to paper for the night.", "The reports stay private, but other mail still reaches the old address. Check for unauthorized forwarding."],
				["Mark the next reports private before sending them.", "The empty office receives another copy. Check forwarding rules, since a private label may leave them active."],
			],
		},
		{
			"title": "Someone still signed in",
			"scene": "After a spyware cleanup and password reset, the account still lists an unknown device with a live session.",
			"cards": [
				["Sign out all devices and check recovery contacts.", "Everyone must sign in again, including the intruder. Also check who can reset the account."],
				["Turn on a second sign-in check for future logins.", "The extra check protects future logins. End existing sessions too, since a stranger may already be signed in."],
				["Trust the password reset and keep the shift running.", "The unknown device stays on the list. Sign out everywhere to end any sessions that survived the reset."],
			],
		},
	],
	# Sable tests whether the player can spot a disguised threat.
	"sable": [
		{
			"title": "The grain invoice",
			"scene": "A grain invoice arrives hours early. It says the sacks stay on the truck until you install the attached viewer.",
			"cards": [
				["Call the depot on the number in your paper ledger.", "The depot knows nothing about a viewer. Verify unexpected requests through a contact you already trust."],
				["Hold the invoice and ask the sender for a plain copy.", "The viewer stays closed. The same sender could be an impostor, so verify the request through a separate trusted contact."],
				["Accept the viewer under the depot’s familiar seal.", "The seal matches yesterday’s invoice, but logos are easy to copy. Verify the request before trusting unfamiliar software."],
			],
		},
		{
			"title": "An extra line of names",
			"scene": "A relief workbook from a familiar address says it needs permission to run code to show twelve more names.",
			"cards": [
				["Keep code blocked and confirm by the field radio.", "A clerk reads twelve names aloud. Documents can contain harmful code even when the sender looks familiar."],
				["Set the workbook aside and use yesterday’s list.", "The code stays blocked, but new arrivals are missing. Verify with dispatch to get the current list in a safe format."],
				["Accept the workbook’s request for this delivery.", "One exception is enough for hidden code to run. Check why a document needs extra permissions before you trust it."],
			],
		},
		{
			"title": "A map before dusk",
			"scene": "An ad offers new rescue maps. Your paper map misses a bridge collapse. The radio case lists the maker’s web address.",
			"cards": [
				["Use the address inside the case to get the program.", "The radio crew loses a minute. Going straight to the known maker avoids ads that imitate trusted download pages."],
				["Use the paper map and send the ad for review later.", "No one downloads the suspect copy, but you still lack a safe route. Use the maker’s known site to get current maps."],
				["Take the sponsored download with the familiar badge.", "A paid listing can lead to a fake copy. Use a verified address for software, even when the badge looks right."],
			],
		},
		{
			"title": "The man on line three",
			"scene": "An unexpected caller claims a terminal fault. He wants remote access before the next air convoy checks in.",
			"cards": [
				["Hang up and call the shelter’s listed repair desk.", "The real desk has no open ticket. Verify unsolicited support calls independently before letting anyone control a machine."],
				["Refuse access and leave a note for the next operator.", "This call ends safely, but the fault is still unverified. Ask the repair desk before the next crew arrives."],
				["Give him the empty check-in desk for a quick repair.", "An empty desk is still a working computer. An unverified caller with remote access could install harmful software."],
			],
		},
		{
			"title": "One more box to tick",
			"scene": "The approved label printer setup includes an optional tool from an unknown publisher. It promises shorter queues.",
			"cards": [
				["Install just the printer and decline the extra tool.", "The queue stays long, but labels print. Read each setup choice so unrelated software cannot ride in with a needed tool."],
				["Postpone setup and stamp the ration slips by hand.", "The extra program stays out. A whole shift goes to stamping when declining the optional software would let the printer run."],
				["Take the complete package to speed up the queue.", "A trusted installer can offer unrelated software. Review optional extras separately before letting them onto a work computer."],
			],
		},
		{
			"title": "A key for every clerk",
			"scene": "A weekend rush is coming. Clerks only print passes, but the supervisor wants every desk able to install programs.",
			"cards": [
				["Keep normal logins and call a technician for installs.", "One repair waits for a technician. Everyday accounts with limited rights reduce what a disguised program can change."],
				["Give one shift lead extra rights on her everyday login.", "Fewer desks carry extra power, but the lead still reads mail with those rights. Keep them for maintenance only."],
				["Let each clerk manage software from their usual login.", "A fake pass tool could inherit broad control on any desk. Keep daily work separate from accounts that manage the machine."],
			],
		},
	],
	# Vesper tests how the player handles files locked for ransom.
	"vesper": [
		{
			"title": "A winter of records",
			"scene": "You have one spare drive and a nightly copy of the ration ledger. Vesper can lock files on connected drives.",
			"cards": [
				["Store the verified backup offline after each shift.", "Someone walks the drive to the vault every night. An offline copy stays beyond the reach of a compromised network."],
				["Leave the spare connected and keep a paper daily total.", "The total survives, but you lose the names behind it if both drives lock. Keep a full backup disconnected."],
				["Keep a live mirror on the same desk for instant access.", "Changes can reach both copies, including damage from ransomware. Keep a separate offline backup you can restore."],
			],
		},
		{
			"title": "The green lamp",
			"scene": "The backup lamp has shone green all winter. Nobody has tried to recover a single record. A clean spare PC is free.",
			"cards": [
				["Restore a test copy on the spare and check the names.", "A whole page is missing. A recovery drill catches a broken backup while the original records still exist."],
				["Check dates and file counts against the shift log.", "The counts look right but cannot show whether the records open. Test a restore against the originals."],
				["Lend the spare to dispatch and trust the green lamp.", "The lamp confirms a job ran. Until you test recovery, you may discover a bad backup only after the originals are gone."],
			],
		},
		{
			"title": "A price on the dead",
			"scene": "Three archive PCs show ransom notes. Responders are cutting their network links. Someone may be reading staff chat.",
			"cards": [
				["Use the independent duty phone to alert every archive.", "The line is slow, but all teams get the warning. A separate trusted channel keeps the response off a compromised system."],
				["Tell the nearest archivists face to face for now.", "Only the nearest team gets the warning. Use a separate channel that reaches everyone who needs to respond."],
				["Post the entire recovery plan in the shared staff chat.", "Anyone watching the affected chat may see your next move. Coordinate sensitive recovery work on a separate trusted channel."],
			],
		},
		{
			"title": "The last clean drive",
			"scene": "The archive is isolated but still infected. Tonight’s clerk needs the census. You have a checked offline backup.",
			"cards": [
				["Have responders restore it on a clean, separate PC.", "The clerk crosses two locked doors to read the census. Restore only to a clean system so the backup stays safe."],
				["Leave the backup sealed and use an older paper count.", "The backup stays safe, but new arrivals are absent from the paper count. A clean recovery system can bring their names back."],
				["Use the isolated archive PC to read the backup now.", "Isolation protects other machines, but this PC could still lock a connected drive. Keep backups away until cleanup."],
			],
		},
		{
			"title": "Two hours to pay",
			"scene": "Vesper demands the convoy fund for the payroll files. A tested backup is safe. The response team is standing by.",
			"cards": [
				["Report the demand and start the clean recovery plan.", "The next shift gets paid late. A tested backup gives the team a recovery route without relying on the extortionist."],
				["Save the note as evidence and wait for a second offer.", "The note helps investigators, but bargaining costs recovery time. Report the demand and use the tested plan."],
				["Spend the convoy fund on the promised unlock key.", "The convoy loses its fuel money. Payment cannot guarantee working files or prevent a leak."],
			],
		},
		{
			"title": "Practice in the dark",
			"scene": "The mess hall must issue rations even if the ledger locks. The cook can spare one quiet hour to prepare.",
			"cards": [
				["Rehearse paper ration slips and check them against stock.", "A duplicate claim turns up in the drill. Practicing an offline fallback exposes mistakes before a real outage."],
				["Write a paper fallback plan and leave it in the kitchen.", "The instructions survive an outage. A rehearsal would show whether the night crew can use them under pressure."],
				["Put the emergency checklist beside the digital ledger.", "One locked folder could take both the records and the instructions. Keep a copy available offline and practice using it."],
			],
		},
	],
}
