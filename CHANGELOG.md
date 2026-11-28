# Changelog

All versions were built on game version 2.31. Version 1.5.0 was carried over unchanged to game version 2.5. Only the core of 1.0.0 has a written in-game test record.

## 1.5.0 - 2026-11-02
### Changed
- Drone and mech chassis Armor raised, sized on hit logs of 1.4.0: Bombus and Flathead 100, Wyvern 200, Griffin 300, Octant 400, mechs 600. Machines without a known model go by rank.
- Chassis Armor wear is no longer capped by the machine's health, so bullets barely wear it and explosives do.
### Added
- Drone Companion's chassis count as machines, including its Flathead, Chimera and Cerberus. Its androids do not.
- Quickhacks ignore armour on NPCs: their damage skips the whole Armor step, the game's own included.

Compiled with 0 errors on 2.31; estimated, tested in game, not extensively. Later carried over unchanged to 2.5, where it is in use in my game and working; tested, not extensively.

## 1.4.0 - 2026-11-02
### Added
- Drones and mechs get chassis Armor by model on their first hit (Bombus 35, Wyvern 70, Griffin 110, Octant 200, mechs 450), topped up over the game's own value. Weak spots stay uncut.
- Setting "Drone and mech Armor (%)".
- Hit fields for the share armour stopped and the Armor an NPC had before the mod added any, read by Combat Log.

Compiled with 0 errors; tested in game, not extensively.

## 1.3.0 - 2026-11-02
### Changed
- Armour counts against every attacker, so NPC fights follow the same rules. Before, plates, wear and the Armor hand-out only reacted to the player's hits.
- An NPC's hit without hit-shape data counts as a torso hit: the vest if the target wears one, else the soft layer.
- The Ped Damage Overhaul Shot Point soak stays limited to the player's hits.
### Added
- Setting "NPC fights too" (on).

Compiled with 0 errors; tested in game, not extensively.

## 1.2.0 - 2026-11-02
### Changed
- Rank scale and helmet-and-vest elite Armor raised by another 30 % (elite rank scale 2.015, elite Armor 162.5). Bosses and MaxTac unchanged.
- The scanner text caps its plate and soft values at 100 %.

Compiled with 0 errors; tested in game, not extensively.

## 1.1.0 - 2026-11-02
### Changed
- Rank scale raised by about 15 % for every non-boss human, helmet-and-vest elite Armor 125 (was 100). Bosses and MaxTac unchanged. Hit logs before the change showed normal, rare and elite NPCs going down in a median of 1 to 2 hits.

Compiled with 0 errors; tested in game, not extensively.

## 1.0.0 - 2026-10-31
- First version: plates on gear hit shapes and a soft layer on torso and arms, by faction gear class and rank; armour penetration counted at 65 %; plate and Armor wear; Shot Point soak for Ped Damage Overhaul; armour hit sound; scanner text function.
- Armor for named bosses, other bosses, MaxTac (400) and helmet-and-vest elites; Armor cuts and wears from blasts without a weapon.
- Review fixes on 2026-11-01: MaxTac recognised by record name (street squads carry the Elite rank), all Adam Smasher records included, the blast wear window is only used by a blast that deals damage, hits without hit shapes keep the Armor gap, the game's Overheat armour melt is respected.

Tested in game on 2026-10-31 against a hit log: plate cuts, plate wear, Armor wear and real armour penetration values matched the design. That test had no boss in it; the boss, MaxTac and blast additions and the review fixes were tested in game, not extensively.
