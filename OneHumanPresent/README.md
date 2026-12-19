# One Human Present · Blackout

[Download the Windows game](https://github.com/Yanu-desu/one-human-present/releases/latest). Extract the ZIP and run **One Human Present.exe**. The Godot 4.8 build runs offline. The title has four commands. **New Game** opens the prologue. **Continue** loads a checkpoint when available. **Options** controls sound, captions, motion and display. **Exit** closes the game.

## Your shift

You opened the shelter during the evacuation. Four malicious programs now hold the records that determine who gets air. Your friend Dystenvia leaves the interrogation room during the prologue. She monitors the remaining interviews from the observation booth.

| Suspect | Threat | Decisions |
| --- | --- | --- |
| Iona | Network worm | Contain the spread, patch equipment, separate networks |
| Mim | Spyware | Limit permissions and protect accounts and personal records |
| Sable | Trojan | Check software sources, suspicious documents and impersonation |
| Vesper | Ransomware | Protect backups, rehearse recovery and report extortion |

Each suspect has six incidents. Responses are shuffled. See the [24 incidents and supporting references](../Planning/defensive-sources.md) and [malware glossary sources](story/tools/briefing_sources.md). The consequences and scores simulate decisions in a fictional shelter. The game never operates on a real network or the player's files outside the game data and test outputs.

## Playing a round

1. Read the incident. Click one of the three defense cards. Click another to change your selection.
2. You can use **Copy** once in each interview. Select a card and confirm Copy. Only that card gets up to two points of protection. Playing a different card wastes the backup. Either way the copy expires at the end of the round. Saving, reloading, roaming and retrying the same interview cannot create another charge.
3. **Call Dystenvia** once per interview to hear her rule out the most dangerous response. The rejected card becomes unavailable for that round.
4. Click **Play card**. Read the consequence and the recommended response. **History** preserves earlier decisions in this case.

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
godot --headless --script res://tests/test_feedback.gd
godot --headless --script res://story/tools/check_story.gd
godot --headless --script res://tests/balance.gd
godot --script res://room/room_check.gd
godot --headless -- --verify
godot -- --verify --mouse-only
New-Item -ItemType Directory -Force ../Blackout
godot --headless --export-release Windows "../Blackout/One Human Present.exe"
```

Install matching Godot 4.8 stable export templates from **Editor → Manage Export Templates** before exporting. The Windows preset embeds the game data in the executable.

Run the executable with `-- --verify --mouse-only` for the isolated muted campaign checks. Review frames go in `../Review/Blackout/`. The extra mouse pass knows the preferred response for each scenario. It checks that a complete route exists using the visible controls. Only first-time players can assess the game's clarity and difficulty.
