# Enemy Armor

Armour for enemies by what they visibly wear, their faction and their rank, plus chassis armour for drones and mechs, for Cyberpunk 2077. Single-player only.
Version 1.5.0 | For game version 2.5 | Status: in use in my game and working; no written test record for 1.5.0 (the 1.0.0 core was checked against a hit log on 2.31)

**Download:** [latest release](https://github.com/penicius-code/cp2077-enemy-armor/releases/latest) (zip; install steps below)

> This is an unofficial fan work and is not approved/endorsed by CD PROJEKT RED. No game files are included.

## The problem

Almost all human enemies in the base game have an Armor stat of 0, so a soldier in a helmet and a vest takes the same damage as a ganger in a T-shirt. The game already marks helmets, vests and guards on each character as separate hit zones, but with no armour behind them those zones change nothing. Drones and mechs only get a small armour value that grows with their level, so most drones go down in a few rounds.

## What I built

A single redscript file (899 lines) that cuts incoming damage when a hit lands on gear, by faction and rank, and gives machines a real chassis. It changes: damage of bullets and melee on human NPCs (helmets, vests, guards, chrome, and a thin layer on torso and arms), the Armor stat of bosses, MaxTac, helmet-and-vest elites, drones and mechs, how that armour wears down during a fight, the Shot Points that Ped Damage Overhaul counts on head and torso hits, and the hit sound on helmets and vests.

- **Plates.** A hit on a helmet, vest, arm or thigh guard is cut by the wearer's gear class: street (gangs, unaffiliated), professional (NCPD, Maelstrom, Aldecaldos, Afterlife mercs) or corporate and military (Arasaka, Militech, Barghest, Kang Tao, NetWatch and others). Rank scales the cut. A single hit loses at most 75 %.
- **Soft layer.** Torso and arm flesh get a thin cut. Bare heads and legs get nothing, so a headshot on a bare head works as before.
- **Weapon matters.** Each gun's armour penetration stat counts at 65 %. Blades, clubs, fists, Gorilla Arms and vehicle guns have fixed values. Monowire ignores armour. A critical hit halves the cut.
- **Wear.** Plates wear by how hard each hit lands, head and body apart, down to 35 % of their start value. Real Armor wears the same way, faster from explosives.
- **Bosses, MaxTac, elites.** Bosses keep their health pools and get only a small plate cut plus some Armor (Adam Smasher 838, Oda 419, Sasquatch 279, the `kurtz` and `q304_kurt_miniboss` records 300, Placide 200, other bosses 150). MaxTac gets heavy plates and 400 Armor. Elites in helmet and vest get 162.5 Armor.
- **Drones and mechs.** Chassis Armor by model: Bombus and Flathead 100, Wyvern 200, Griffin 300, Octant 400, mechs 600. Weak spots such as a mech's gun arms are never cut.
- **Quickhacks ignore armour.** Quickhack damage on an NPC skips the whole Armor step, the game's own included.
- **NPC fights too.** The same rules apply when NPCs shoot each other (a setting limits it to your hits).
- **Hit sound.** A bullet the plate slowed plays the game's armour tick instead of the flesh tick.

## How it works

- Four game functions are wrapped with `@wrapMethod`: `DamageSystem.ProcessLocalizedDamage` (Shot Point soak, armour hand-out), `DamageSystem.ProcessArmor` (the cut, wear and blasts), `NPCPuppet.SetHitEventData` (a killing blow keeps its full dismemberment) and `HitReactionComponent.GetHitSoundName` (armour tick). The source audit checked them against the 2.5 game scripts: they match.
- Plates follow the hit shapes the game already puts on gear, so the cut lands exactly where the visible helmet or vest is.
- Armor for bosses, elites and machines is added as a stat modifier on the first hit the NPC takes from anyone, and only tops up what the game already gave.
- Skipped on purpose: stealth hits, weak spots, damage over time, downed or dying NPCs, civilians and crowd NPCs, aim previews.
- Wear and the other per-NPC values live in fields the script adds to the NPC at runtime; they are not saved fields.
- Design notes with the tuning tables: [docs/design-notes.md](docs/design-notes.md).

```text
package/r6/scripts/zz_CyberslopEnemyArmor/CyberslopEnemyArmor.reds   the whole mod
tools/ea_compile.py                                                compile check against your installed scripts
```

The folder name starts with `zz_` so the wraps load after other mods' scripts.

## Requirements

| Requirement | Version | Link |
|---|---|---|
| Cyberpunk 2077 | 2.5 | |
| redscript | a build for 2.5 | [Nexus Mods, mod 1511](https://www.nexusmods.com/cyberpunk2077/mods/1511) |
| RED4ext | a build for 2.5 (needed by Mod Settings) | [Nexus Mods, mod 2380](https://www.nexusmods.com/cyberpunk2077/mods/2380) |
| Mod Settings | a build for 2.5 | [Nexus Mods, mod 4885](https://www.nexusmods.com/cyberpunk2077/mods/4885) |
| Ped Damage Overhaul 2077 | 1.27 was used | [Nexus Mods, mod 5066](https://www.nexusmods.com/cyberpunk2077/mods/5066) |
| Combat Log (optional) | 1.4.0 | [Cyberpunk 2077 mod collection](https://github.com/penicius-code/cyberpunk2077-mods/tree/main/research/combat-log) |
| Drone Companion (optional) | | [Nexus Mods, mod 32572](https://www.nexusmods.com/cyberpunk2077/mods/32572) |

- **Mod Settings and Ped Damage Overhaul are hard requirements.** The script calls Mod Settings and imports Ped Damage Overhaul's module without a guard, and it reads Ped Damage Overhaul's settings and the hit counters it adds to NPCs. Without either of them the script cache does not compile. A plain install of Ped Damage Overhaul is enough: the mod uses nothing from my own edits of that mod (see Compatibility).
- **Combat Log** is not needed. Enemy Armor has no reference to it. When both are installed, Combat Log writes the share each hit lost to armour into its log.
- **Drone Companion** is not needed. When installed, its companions count as machines and get chassis Armor.

Requirements are not bundled. Install them first.

## Install

1. Install the requirements above.
2. Download the zip from the [latest release](https://github.com/penicius-code/cp2077-enemy-armor/releases/latest) (the same files as `package/` in this repository) and extract it into the game folder, so that `r6\scripts\zz_CyberslopEnemyArmor\CyberslopEnemyArmor.reds` exists.
3. Start the game and load a save. Mod Settings shows an entry "Cyberslop Enemy Armor".

Optional compile check: install the file, set the environment variable `CP2077_GAME_DIR` to the game folder and run `python -I -X utf8 tools\ea_compile.py`. It copies the installed scripts to a temporary folder, runs redscript's compiler there and prints the error count. It never writes into the game folder.

## Uninstall / roll back

1. Close the game.
2. Delete `r6\scripts\zz_CyberslopEnemyArmor\`.
3. Saves do not depend on the mod, according to the script's own note: its per-NPC fields are not saved. A load after removal has no written test record.
4. Requirements are left alone. To lower the effect without removing the mod, use the settings below.

## Configuration

Mod Settings > Cyberslop Enemy Armor:

| Setting | Default | Range | What it does |
|---|---|---|---|
| Enabled | on | | Off: all cuts stop at the next hit. |
| Strength (%) | 100 | 0 to 200 | Scales plates and soft layer on everyone except bosses. |
| Boss strength (%) | 100 | 0 to 200 | Scales the small plate cut on bosses. |
| Boss, MaxTac and elite Armor (%) | 100 | 0 to 200 | Scales the Armor given to bosses, MaxTac and helmet-and-vest elites. The in-game description says "when first scanned or hit"; with this repository alone it is applied on the first hit (see Scanner mods under Compatibility). |
| Armor wears out | on | | Plates and Armor wear with hits, down to 35 %. |
| Armor counts against PDO | on | | Your gun hits on head and torso add fewer Ped Damage Overhaul Shot Points when armour stopped part of them. |
| NPC fights too | on | | Off: only your hits are cut. |
| Drone and mech Armor (%) | 100 | 0 to 200 | Scales the chassis Armor; 0 leaves the game's own values. |

## Status

| Version | Game | Result |
|---|---|---|
| 1.0.0 | 2.31 | The core was checked in game on 2026-10-31 against a hit log (101 hits on Barghest soldiers and Scavengers, no boss): plate cuts, plate wear, Armor wear and real armour penetration values matched the design. Not covered by that test: bosses, MaxTac, blasts, the hit sound. |
| 1.1.0 to 1.5.0 | 2.31 | Compiled against the full installed script set with 0 errors. No written in-game test record. |
| 1.5.0 | 2.5 | Carried over unchanged to game version 2.5. In use in my game and working (my statement, 2026-11-24). No written test record. |

The machine Armor values of 1.5.0 were estimated from hit logs of 1.4.0, not measured after the change.

## Compatibility

| Item | Status | Notes |
|---|---|---|
| Ped Damage Overhaul 2077 | required | In my game that mod also had local edits of mine, which are not published and not needed here. Without them: Ped Damage Overhaul's own dismemberment can still remove a plated part (my edit made it skip hits on armour), cyberpsychos and gig bosses do not join its system at 30 % health (another edit of mine), and its shotgun modifiers and limb thresholds stay at the values you set. The Shot Point soak reads its weapon settings live, so it follows whatever values you use. |
| Scanner mods | partly | The function `EnemyArmorSettings.ScanText` returns a plate and weak-spot line for a scanner readout, but nothing in this repository calls it. In my game that line came from a local edit of another author's scanner mod, which is not part of this repository. A scanner that shows the Armor stat shows the Armor this mod adds. |
| Combat Log | optional | Reads the cut and stop share of each hit. |
| Drone Companion | optional | Its Flathead, Chimera and Cerberus count as machines; its androids do not. |
| Much Better AI | works | Stealth hits skip armour, so a stealth shot does not fail more often and set off its stealth-hit response. |
| Other dismemberment mods | works | Mods that use damage dealt see less gore on non-killing plate hits; the killing blow keeps its full value. |
| Other mods that change NPC health | not tested | Tuned with HARDCORE22 ([Nexus Mods, mod 12569](https://www.nexusmods.com/cyberpunk2077/mods/12569)), which sets most NPC health to 100. With the game's own level-based health the same cut shares apply to larger pools. |

## Known issues

- No boss, MaxTac or drone fight was part of a written test. The boss and machine numbers are estimates from hit logs and game data.
- Mod Settings and Ped Damage Overhaul are hard requirements; there is no build without them.
- Corporate elites reach a plate cover above 100 % on paper; the 75 % per-hit cap keeps that safe.

## Engineering notes

There is no recorded bug story for this mod, so these notes describe design decisions the code and the notes record.

**Armour as gear, not as a stat.** With the human Armor stat at 0, raising the stat would armour bare faces too. The mod reads the hit shape the game already assigns to helmets and vests, so only visible gear stops bullets, and the stat is used only for bosses, MaxTac, elites and machines.

**Armour penetration at 65 %.** The weapon stat adds up from several sources and caps at 1, and the strongest rifles reach that cap. Taken at full value, plates would never stop them, so the stat counts at 65 %.

**Shot Points before armour.** Ped Damage Overhaul kills by counting hits, and it counts before the game's armour step. The mod takes a soak off its counter just before it adds the points. At least one point of each hit still counts.

**MaxTac by record name.** A review found that the street MaxTac squads carry the Elite rank in the game data; only a few units carry the MaxTac rank. The check also matches the record name.

**Blasts.** The game's armour step returns early for a hit without a weapon, and logged explosions carried none. The mod handles those blasts itself: Armor cuts them, capped at 75 %, and they wear Armor five times faster.

**NPC fights (1.3.0).** Earlier versions only acted on the player's hits, so a gang fight depended on whether the player had touched an elite first. Any attacker now counts.

**Rollback.** Each version was kept in its own release folder. For a user: delete one folder.

## Changelog

See [CHANGELOG.md](CHANGELOG.md). Latest: 1.5.0 (2026-11-02): tougher drone and mech Armor, Drone Companion chassis, quickhacks ignore armour.

## Credits and licence

The wear rule (harder hits wear more, a pool of 15 per Armor point) follows the idea of Armor Up ([Nexus Mods, mod 24801](https://www.nexusmods.com/cyberpunk2077/mods/24801)), which applies it to the player; none of its code is used. Runs on redscript and Mod Settings and builds on Ped Damage Overhaul 2077. None of them are included here.

MIT, see [LICENSE](LICENSE). The licence covers my code only. Game names and trademarks belong to their owners.

Built with AI assistance (Claude); designed, tested and maintained by me.
