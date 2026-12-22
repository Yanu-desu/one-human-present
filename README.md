# One Human Present · Blackout

The shelter still has power. Four malicious programs hold the records that decide who gets air. You opened the gate during the evacuation. Now you have one shift to find out whose names survived.

**[Download the Windows x64 game](https://github.com/Yanu-desu/one-human-present/releases/latest/download/One-Human-Present-Windows-x64.zip)** · [How to play](OneHumanPresent/README.md) · [Releases](https://github.com/Yanu-desu/one-human-present/releases)

Extract the ZIP, run **One Human Present.exe** and choose **New Game** for the prologue. The game runs offline. You can play the entire story with a mouse.

![Iona sits across the desk as you choose how to handle a worm alarm at the shelter gate.](docs/interview.png)

## Local Virus Duel build

Choose **New Virus Duel** for a randomized three-card hand. Strike, guard, bluff or give a card away. Each of the four witnesses has a unique ability and a stronger phase at 8 Corruption. [Read the duel rules](OneHumanPresent/README.md#virus-duel). **Classic Interview** keeps the original incident campaign. Both modes share a checkpoint.

## Classic Interview

Interview four witnesses, search the room for evidence and decide which statement to sign. Each round offers three responses to a security incident. Choose one and play the card to see what happens to the shelter. Keep your Corruption below 12.

**Copy** protects a selected card for the current round only. You can use it once per interview. **Call Dystenvia** to have your friend in the observation booth rule out one dangerous choice.

The [24 incidents](Planning/defensive-sources.md) illustrate defensive practices through fictional situations. The game simulates their consequences locally.

## Open the source

1. Clone this repository or extract the source ZIP from a release.
2. In **Godot 4.8 stable**, import [OneHumanPresent/project.godot](OneHumanPresent/project.godot). Let the initial asset import finish.
3. Press **F5** to play. The room, character code, shaders, sounds and all 104 spoken lines are included.

| Area | Start here |
| --- | --- |
| Game flow and saves | [Session](OneHumanPresent/session/) |
| Card effects, scoring and incidents | [Rules](OneHumanPresent/rules/) |
| Interviews and endings | [Story](OneHumanPresent/story/story.gd) |
| Interrogation room and characters | [3D scene](OneHumanPresent/room/room.gd) |
| Menus and cards | [Interface](OneHumanPresent/ui/) |
| Automated checks and Windows export | [Development guide](OneHumanPresent/README.md#development) |
| Optional speech tools and credits | [VoiceLab](VoiceLab/README.md) |

Built with [Godot Engine](https://godotengine.org/license/). English dialogue was synthesized locally with Kokoro-82M. The Windows ZIP includes engine and third-party notices.
