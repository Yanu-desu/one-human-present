# One Human Present · Blackout

[Download the Windows game](https://github.com/Yanu-desu/one-human-present/releases/latest). Extract the ZIP and run **One Human Present.exe**. The Godot 4.8 build runs offline. In the local build, choose **New Virus Duel** for randomized battles or **Classic Interview** for the original incidents. **Continue** resumes either mode. They share a checkpoint. Starting over replaces the saved campaign and endings after confirmation.

## Your shift

You opened the shelter during the evacuation. Four malicious programs now hold the records that determine who gets air. Your friend Dystenvia leaves the interrogation room during the prologue. She monitors the remaining interviews from the observation booth.

| Suspect | Threat | Decisions |
| --- | --- | --- |
| Iona | Network worm | Contain the spread, patch equipment, separate networks |
| Mim | Spyware | Limit permissions and protect accounts and personal records |
| Sable | Trojan | Check software sources, suspicious documents and impersonation |
| Vesper | Ransomware | Protect backups, rehearse recovery and report extortion |

Each suspect has six incidents. Responses are shuffled. See the [24 incidents and supporting references](../Planning/defensive-sources.md) and [malware glossary sources](story/tools/briefing_sources.md). The consequences and scores simulate decisions in a fictional shelter. The game never operates on a real network or the player's files outside the game data and test outputs.

## Virus Duel

Keep your Corruption below 12. Get the virus to 12 to force a signature. When both reach 12, the lower total wins. An exact tie restores the previous totals once. Your cards and spent charges stay spent.

Each print has a permanent number and a cryptic clue. The ink colors carry no category information. Slots 1 to 3 run left to right. Hover to read a card. Click it and choose a lane. Right-click to cancel before committing. Keyboard players can select with 1–3, navigate with arrows and confirm the highlighted control with Enter. With no highlighted control, Enter uses Strike or falls back to Guard if Strike is sealed.

| Lane | What happens |
| --- | --- |
| A · Strike | Add 1 to your base hit. |
| B · Guard | Reduce the incoming attack by 1. |
| C · Bluff | Play face down for 3 extra damage. A successful challenge cancels the play and deals 2 to you. Good cards can beat a challenge unless forged, exposed or used after two earlier bluffs. Repeated bluffs attract challenges. |
| D · Give | Pass the card. Bad, Worst and forged gifts hit for 4. Other gifts hit for 1, and genuine Good gifts also heal her by 2. Some cards still swap or reset the meters. Sable can return a gift. |

You keep unplayed cards unless an effect changes them. Each ordinary draw has a 30% chance of Good (including a 5% chance of that opponent's counter), 40% Mid, 10% Story, 15% Bad and 5% Worst. Pulse comes from Exchange. Some viruses also replace cards. A stronger net hit than hers secures the gate recording.

**Copy** shields the selected play against up to 2 attack damage. Direct costs and delayed debt bypass it. **Call Dystenvia** gives a tip on predictions, forgeries, ransom or a bluff. Each ability works once per interview, including retries. Use the decision log to review actual effects.

### Opponent spoilers

* Iona has one duplicate. Beat it and the original starts at 0 with a fresh hand. You keep your damage and spent abilities. She remembers repeated lanes. Play Network Isolation to sever the link. At 8 she starts copying cards into your hand.
* Mim predicts a card every third turn, or two at 8. She tracks previous plays. Incognito hides you. She can intercept the call for advice.
* Sable prints seal 41 on forgeries. Look for 14. Verify Signature clears the forgery and protects the next hand. At 8 she forges a story card.
* Vesper locks cards every other turn and seals a lane at 8. Unpaid locks add 1 attack damage. Payment can fail. Offline Backup restores locked cards.

Story cards leave memories with signed testimony. Emergency Exit opens a service passage in guided room search after victory. Recover Root Access and Deleted Interview across signed cases to unlock an alternate route to Amend and extra ending dialogue.

## Classic Interview

1. Read the incident. [Hover over a card](../docs/hover.png) to raise it and read the action. Click to select, click another card to switch, or right-click to return to your hand.
2. You can use **Copy** once in each interview. Select a card and confirm Copy. Only that card gets up to two points of protection. Playing a different card wastes the backup. Either way the copy expires at the end of the round. Saving, reloading, roaming and retrying the same interview cannot create another charge.
3. **Call Dystenvia** once per interview to hear her rule out the most dangerous response. The rejected card becomes unavailable for that round.
4. Point at a lit slot **A–D** to preview your card there. Click the slot to play. Only the card affects the outcome. The twelve lights on the far side track the witness’s Corruption. Open **Menu → Decision log** to review earlier decisions.

![The selected defense appears over slot B before the player commits.](../docs/placement.png)

| Outcome | Your Corruption | Suspect’s Corruption |
| --- | --- | --- |
| Contained | +1 | +4 |
| Partial defense | +2 | +2 |
| Breach | +4 | +1 |

Reach 12 first and you lose. Get the suspect to 12 first to force a signed statement. When both reach 12 the lower score wins. A tie rolls the scores back for a new incident. A second tie loses the interview. Copy and the intercom are game abilities. The Corruption values are fictional.

**Search room** lets you visit the recorder, paper record and intercom by clicking destinations. A successful containment saves the tape. Compare evidence through the intercom before filing a statement. You can revisit completed interviews. The signed evidence affects the last decision.

## Controls and accessibility

Everything needed to finish the story is clickable. Use **Menu** for instructions, evidence, the decision log, options, optional feedback or a return to the title. **Large text** increases the size of incident, card and dialogue text.

| Optional key | Action |
| --- | --- |
| 1, 2, 3 | Select a defense |
| Enter or Space | Play selected card or continue |
| C or H | Copy or call the overseer |
| Arrow keys | Focus available buttons |
| V or A in dialogue | Repeat the line or toggle automatic advance |
| L or Tab | Decision log or evidence |
| Esc or right click | Cancel, return or pause |
| R | Walk freely from the desk or the room |
| WASD, mouse, E or click | Move, look and interact in free walk |
| F11 | Toggle full screen |

## Saves and audio

Checkpoints and preferences use `blackout.case` and `blackout.cfg` in `%APPDATA%/Godot/app_userdata/One Human Present/`. With no Blackout profile, Continue can import signed statements, completed evidence and endings from earlier campaigns. An unfinished interview restarts because the previous hand cannot be played in this ruleset. Earlier saves and builds remain separate. Optional feedback writes only after **Save locally** to `playtest.jsonl`.

The 104 English speech clips use local synthetic voices. Dystenvia’s intercom is filtered during playback. [Production notes and credits](../VoiceLab/README.md). Visual reference for the overhead lighting, steel table and observation mirror came from [ATL Film Studios’ interrogation set](https://www.atlfilmstudios.com/sets/interrogation/). The room geometry and character designs are original.

## Development

Run with the Godot 4.8 console executable as `godot` in this directory.

```powershell
godot --headless --import
godot --headless --script res://rules/test_rules.gd
godot --headless --script res://tests/profile_check.gd
godot --headless --script res://tests/card_faces.gd
godot --headless --script res://tests/test_feedback.gd
godot --headless --script res://story/tools/check_story.gd
godot --headless --script res://tests/balance.gd
godot --headless --script res://tests/duel_balance.gd
godot --script res://room/room_check.gd
godot --headless -- --verify
godot -- --verify --mouse-only
New-Item -ItemType Directory -Force ../Blackout
godot --headless --export-release Windows "../Blackout/One Human Present.exe"
```

Install matching Godot 4.8 stable export templates from **Editor → Manage Export Templates** before exporting. The Windows preset embeds the game data in the executable.

Run the executable with `-- --verify --mouse-only` for the isolated muted campaign checks. Review frames go in `../Review/Blackout/`. The extra mouse pass knows the preferred response for each scenario. It checks that a complete route exists using the visible controls. Only first-time players can assess the game's clarity and difficulty.
